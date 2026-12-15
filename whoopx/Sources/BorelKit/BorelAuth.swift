// Written by Borel. Do not edit: Borel rewrites this file on every build.
import Foundation
import SwiftUI

/// The signed-in person, if any. Use the shared instance from any view:
///     @StateObject private var auth = BorelAuth.shared
@MainActor
final class BorelAuth: ObservableObject {
    static let shared = BorelAuth()

    struct User: Codable, Equatable, Sendable {
        let id: String
        let email: String?
        let name: String?
    }

    @Published private(set) var user: User? {
        didSet { BorelAuthSnapshot.shared.user = user }
    }
    @Published private(set) var isLoading = true

    /// The signed-in person, readable from any code: a store, a model, a plain struct's method or a background
    /// task, where BorelAuth.shared.user (main actor) cannot be read. nil when signed out.
    nonisolated static var currentUser: User? { BorelAuthSnapshot.shared.user }
    nonisolated static var currentUserId: String? { BorelAuthSnapshot.shared.user?.id }

    private let cookieKey = "borel.auth.cookie"
    private var cookie: String? {
        get { UserDefaults.standard.string(forKey: cookieKey) }
        set { UserDefaults.standard.set(newValue, forKey: cookieKey) }
    }

    private init() {
        Task { await refresh() }
    }

    var isSignedIn: Bool { user != nil }

    /// Creates an account. Borel emails a confirmation code; finish with confirmEmail.
    func signUp(email: String, password: String, name: String? = nil) async throws {
        let address = try Self.checkEmail(email)
        try Self.checkFilled(password, "Choose a password.")
        var body: [String: Any] = ["email": address, "password": password]
        if let name { body["name"] = name }
        _ = try await call("/sign-up/email", body)
        await refresh()
    }

    func signIn(email: String, password: String) async throws {
        let address = try Self.checkEmail(email)
        try Self.checkFilled(password, "Enter your password.")
        _ = try await call("/sign-in/email", ["email": address, "password": password])
        await refresh()
        if user == nil { throw BorelError(message: "That email and password do not match.") }
    }

    func confirmEmail(email: String, code: String) async throws {
        let address = try Self.checkEmail(email)
        try Self.checkFilled(code, "Enter the code from your email.")
        _ = try await call("/email-otp/verify-email", ["email": address, "otp": code.trimmingCharacters(in: .whitespacesAndNewlines)])
        await refresh()
    }

    func sendPasswordReset(email: String) async throws {
        let address = try Self.checkEmail(email)
        _ = try await call("/forget-password/email-otp", ["email": address])
    }

    func resetPassword(email: String, code: String, newPassword: String) async throws {
        let address = try Self.checkEmail(email)
        try Self.checkFilled(code, "Enter the code from your email.")
        try Self.checkFilled(newPassword, "Choose a new password.")
        _ = try await call("/email-otp/reset-password", ["email": address, "otp": code.trimmingCharacters(in: .whitespacesAndNewlines), "password": newPassword])
    }

    /// Deletes the signed-in person's account on the server, with everything
    /// saved in it, then signs out. Apple requires this in every app where people
    /// make an account. Ask first: it cannot be undone. BorelLegalLinks() already
    /// offers it, with the question, while someone is signed in.
    func deleteAccount() async throws {
        guard let token = await accessToken() else {
            throw BorelError(message: "Sign in again to delete your account.")
        }
        var req = URLRequest(url: BorelConfig.accountURL.appendingPathComponent("delete"))
        req.httpMethod = "POST"
        req.httpShouldHandleCookies = false
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue("swift", forHTTPHeaderField: "X-Borel-Surface")
        req.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        req.httpBody = Data("{}".utf8)
        let result: (Data, URLResponse)
        do {
            result = try await URLSession.shared.data(for: req)
        } catch {
            throw BorelError(message: "Could not reach the server. Check your connection and try again.")
        }
        let (data, response) = result
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        guard (200..<300).contains(status) else {
            struct Failure: Decodable { let error: String? }
            let said = try? JSONDecoder().decode(Failure.self, from: data)
            throw BorelError(message: said?.error ?? "Your account couldn't be deleted. Please try again.")
        }
        await signOut()
    }

    func signOut() async {
        _ = try? await call("/sign-out", [:])
        cookie = nil
        user = nil
    }

    /// Reloads the session from the server; signed out when there is none.
    func refresh() async {
        defer { isLoading = false }
        guard cookie != nil else { user = nil; return }
        do {
            let data = try await request("/get-session", method: "GET", body: nil)
            struct Session: Decodable { let user: User? }
            user = (try? JSONDecoder().decode(Session.self, from: data))?.user
        } catch {
            user = nil
        }
    }

    /// The short-lived token BorelDB and BorelAI send, or nil when signed out.
    func accessToken() async -> String? {
        guard cookie != nil else { return nil }
        guard let data = try? await request("/token", method: "GET", body: nil) else { return nil }
        struct Token: Decodable { let token: String }
        return (try? JSONDecoder().decode(Token.self, from: data))?.token
    }

    @discardableResult
    private func call(_ path: String, _ body: [String: Any]) async throws -> Data {
        try await request(path, method: "POST", body: body)
    }

    private func request(_ path: String, method: String, body: [String: Any]?) async throws -> Data {
        var req = URLRequest(url: BorelConfig.authURL.appendingPathComponent(path))
        req.httpMethod = method
        req.httpShouldHandleCookies = false
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue("swift", forHTTPHeaderField: "X-Borel-Surface")
        if let cookie { req.setValue(cookie, forHTTPHeaderField: "Cookie") }
        if let body { req.httpBody = try JSONSerialization.data(withJSONObject: body) }
        let result: (Data, URLResponse)
        do {
            result = try await URLSession.shared.data(for: req)
        } catch {
            if error is CancellationError || (error as? URLError)?.code == .cancelled { throw error }
            throw BorelError(message: "Couldn't connect, so check your connection and try again.")
        }
        let (data, response) = result
        guard let http = response as? HTTPURLResponse else { throw BorelError(message: "No answer from the server.") }
        if let setCookie = http.value(forHTTPHeaderField: "Set-Cookie"), !setCookie.isEmpty {
            cookie = setCookie.components(separatedBy: ",")
                .compactMap { $0.components(separatedBy: ";").first?.trimmingCharacters(in: .whitespaces) }
                .filter { $0.contains("=") }
                .joined(separator: "; ")
        }
        guard (200..<300).contains(http.statusCode) else {
            throw BorelError(message: Self.plainFailure(status: http.statusCode, data: data))
        }
        return data
    }

    /// The trimmed email, or the plain sentence for one the sign-in service would refuse, before anything is sent.
    nonisolated static func checkEmail(_ email: String) throws -> String {
        let trimmed = email.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty { throw BorelError(message: "Enter your email address.") }
        let parts = trimmed.split(separator: "@", omittingEmptySubsequences: false)
        let domain = parts.count == 2 ? String(parts[1]) : ""
        if parts.count != 2 || parts[0].isEmpty || trimmed.contains(" ") || !domain.contains(".")
            || domain.hasPrefix(".") || domain.hasSuffix(".") {
            throw BorelError(message: "Enter a whole email address, like name@example.com.")
        }
        return trimmed
    }

    nonisolated static func checkFilled(_ value: String, _ sentence: String) throws {
        if value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { throw BorelError(message: sentence) }
    }

    /// One plain sentence for what the sign-in service refused, read from its code. Its own words are never shown.
    nonisolated static func plainFailure(status: Int, data: Data) -> String {
        struct Failure: Decodable { let code: String?; let message: String?; let error: String? }
        let said = try? JSONDecoder().decode(Failure.self, from: data)
        let code = (said?.code ?? "").uppercased()
        let words = "\(said?.message ?? "") \(said?.error ?? "")".lowercased()
        if code.contains("ALREADY_EXISTS") { return "An account with this email already exists. Sign in instead." }
        if code == "INVALID_EMAIL_OR_PASSWORD" || code.contains("CREDENTIAL") || code == "USER_NOT_FOUND" {
            return "That email and password do not match."
        }
        if code.contains("NOT_VERIFIED") { return "Confirm your email first with the code we sent you." }
        if code.contains("TOO_MANY_ATTEMPTS") { return "Too many wrong codes. Ask for a new one." }
        if code.contains("OTP_EXPIRED") || (code.contains("OTP") && words.contains("expired")) {
            return "That code has expired. Ask for a new one."
        }
        if code.contains("OTP") { return "That code isn't right. Check it and try again." }
        if code.contains("PASSWORD_TOO_SHORT") || (words.contains("password") && (words.contains("too small") || words.contains("too short"))) {
            return "That password is too short. Use at least 8 characters."
        }
        if code.contains("PASSWORD_TOO_LONG") { return "That password is too long. Try a shorter one." }
        if status == 429 { return "Too many tries. Wait a minute and try again." }
        if status >= 500 { return "Sign-in isn't working right now. Please try again in a moment." }
        if code.contains("EMAIL") || words.contains("email") { return "Enter a whole email address, like name@example.com." }
        if code.contains("PASSWORD") || words.contains("password") { return "That password can't be used. Try another one." }
        return "Something went wrong. Please try again."
    }
}

/// "Forgot password?" for a sign-in screen: put it under the sign-in button. It does the whole reset in its own
/// sheet (the email, a code sent to it, a new password), and shows nothing where this app cannot send that email.
///
///     BorelForgotPasswordButton(email: email)
@MainActor
struct BorelForgotPasswordButton: View {
    private let email: String
    private let label: String
    @State private var showing = false

    /// The label, in the app's own language. English by default.
    init(email: String = "", label: String = "Forgot password?") {
        self.email = email
        self.label = label
    }

    var body: some View {
        if BorelConfig.passwordReset {
            Button(label) { showing = true }
                .font(.footnote)
                .sheet(isPresented: $showing) { BorelPasswordResetSheet(email: email) }
        }
    }
}

@MainActor
struct BorelPasswordResetSheet: View {
    @Environment(\.dismiss) private var dismiss
    @State private var email: String
    @State private var code = ""
    @State private var newPassword = ""
    @State private var codeSent = false
    @State private var working = false
    @State private var failure: String?
    @State private var done = false

    init(email: String) {
        _email = State(initialValue: email)
    }

    var body: some View {
        NavigationStack {
            Form {
                if done {
                    Section {
                        Text("Your password is changed. Sign in with your new password.")
                    }
                } else {
                    Section {
                        TextField("Email", text: $email)
                            .textContentType(.emailAddress)
                            .keyboardType(.emailAddress)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                            .disabled(codeSent)
                    } footer: {
                        Text(codeSent ? "We sent a code to this email. It can take a minute to arrive." : "We'll email you a code to choose a new password.")
                    }
                    if codeSent {
                        Section {
                            TextField("Code from the email", text: $code)
                                .textContentType(.oneTimeCode)
                                .keyboardType(.numberPad)
                            SecureField("New password", text: $newPassword)
                                .textContentType(.newPassword)
                        }
                    }
                    if let failure {
                        Section {
                            Text(failure).foregroundStyle(.red)
                        }
                    }
                    Section {
                        Button {
                            Task { await next() }
                        } label: {
                            if working {
                                ProgressView()
                            } else {
                                Text(codeSent ? "Change password" : "Send code")
                            }
                        }
                        .disabled(working)
                        if codeSent {
                            Button("Send a new code") {
                                Task { await sendCode() }
                            }
                            .disabled(working)
                        }
                    }
                }
            }
            .navigationTitle("Reset password")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(done ? "Done" : "Cancel") { dismiss() }
                }
            }
        }
    }

    private func next() async {
        if codeSent {
            working = true
            failure = nil
            defer { working = false }
            do {
                try await BorelAuth.shared.resetPassword(email: email, code: code, newPassword: newPassword)
                done = true
            } catch {
                failure = error.localizedDescription
            }
        } else {
            await sendCode()
        }
    }

    private func sendCode() async {
        working = true
        failure = nil
        defer { working = false }
        do {
            try await BorelAuth.shared.sendPasswordReset(email: email)
            codeSent = true
        } catch {
            failure = error.localizedDescription
        }
    }
}

/// BorelAuth's user behind a lock, so BorelAuth.currentUser reads it from any thread. It starts from the last
/// session this device saw, so code that runs before BorelAuth.shared has loaded still knows who it was.
final class BorelAuthSnapshot: @unchecked Sendable {
    static let shared = BorelAuthSnapshot()
    private let lock = NSLock()
    private let key = "borel.auth.user"
    private var stored: BorelAuth.User?

    private init() {
        if let data = UserDefaults.standard.data(forKey: key) {
            stored = try? JSONDecoder().decode(BorelAuth.User.self, from: data)
        }
    }

    var user: BorelAuth.User? {
        get {
            lock.lock()
            defer { lock.unlock() }
            return stored
        }
        set {
            lock.lock()
            stored = newValue
            lock.unlock()
            if let newValue, let data = try? JSONEncoder().encode(newValue) {
                UserDefaults.standard.set(data, forKey: key)
            } else {
                UserDefaults.standard.removeObject(forKey: key)
            }
        }
    }
}
