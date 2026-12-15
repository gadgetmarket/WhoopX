// Written by Borel. Do not edit: Borel rewrites this file on every build.
import Foundation
import SwiftUI
import UIKit

/// AI through Borel, with no key in the app. Borel meters it against the
/// app owner's balance and stops when it is empty.
///
/// Before the first request of each kind, BorelAI asks the person whether
/// what they send may go to the AI (App Store Review Guideline 5.1.2(i)) and
/// remembers the answer. After a "Don't Allow" every call throws a plain
/// BorelError; BorelAIConsentToggle() in settings turns AI on or off again.
///
///     let answer = try await BorelAI.chat("Suggest a name for a habit tracker")
///     let plan = try await BorelAI.chat("Plan my week", model: "anthropic/claude-sonnet-5")
///     let picture = try await BorelAI.image("A watercolour fox in the snow")  // AsyncImage(url: picture)
enum BorelAI {
    struct Message: Codable {
        let role: String
        let content: String
    }

    enum ImageSize: String {
        case square = "1024x1024"
        case portrait = "1024x1536"
        case landscape = "1536x1024"
    }

    /// model: an id from Borel's AI catalogue, such as "anthropic/claude-sonnet-5"; nil is Borel's default model.
    static func chat(_ prompt: String, system: String? = nil, model: String? = nil) async throws -> String {
        var messages: [Message] = []
        if let system { messages.append(Message(role: "system", content: system)) }
        messages.append(Message(role: "user", content: prompt))
        return try await chat(messages: messages, model: model)
    }

    static func chat(messages: [Message], model: String? = nil) async throws -> String {
        try await BorelAIConsent.shared.require(.chat, maker: maker(for: model))
        struct ChatBody: Encodable {
            let model: String?
            let messages: [Message]
        }
        var req = URLRequest(url: BorelConfig.aiURL.appendingPathComponent("chat/completions"))
        req.timeoutInterval = 90
        req.httpBody = try JSONEncoder().encode(ChatBody(model: model, messages: messages))
        let data = try await send(&req, failure: "The AI couldn't answer. Please try again.")
        struct Reply: Decodable {
            struct Choice: Decodable { struct Msg: Decodable { let content: String? }; let message: Msg }
            let choices: [Choice]
        }
        guard let text = (try? JSONDecoder().decode(Reply.self, from: data))?.choices.first?.message.content else {
            throw BorelError(message: "The AI couldn't answer. Please try again.")
        }
        return text
    }

    /// A picture made from words, saved in this app's files. Answers its address,
    /// ready for AsyncImage. The same words make the same picture, at no new cost.
    static func image(_ prompt: String, size: ImageSize = .square) async throws -> URL {
        try await BorelAIConsent.shared.require(.image, maker: BorelConfig.imageMaker)
        struct ImageBody: Encodable {
            let prompt: String
            let size: String
        }
        var req = URLRequest(url: BorelConfig.aiURL.appendingPathComponent("images/generations"))
        req.timeoutInterval = 150
        req.httpBody = try JSONEncoder().encode(ImageBody(prompt: prompt, size: size.rawValue))
        let data = try await send(&req, failure: "The picture couldn't be made. Please try again.")
        struct Reply: Decodable { let url: String? }
        guard let text = (try? JSONDecoder().decode(Reply.self, from: data))?.url, let url = URL(string: text) else {
            throw BorelError(message: "The picture couldn't be made. Please try again.")
        }
        return url
    }

    /// An answer's Markdown (**bold**, *italic*, links) as styled text, its line breaks kept:
    /// Text(BorelAI.styled(answer)). Text(answer) would print the asterisks.
    static func styled(_ text: String) -> AttributedString {
        (try? AttributedString(markdown: text, options: .init(interpretedSyntax: .inlineOnlyPreservingWhitespace)))
            ?? AttributedString(text)
    }

    /// Who answers for a model, named when BorelAI asks first: "Qwen by Alibaba", "claude-sonnet-5 by Anthropic".
    static func maker(for model: String?) -> String {
        guard let model, !model.isEmpty else { return BorelConfig.aiMaker }
        if let known = BorelConfig.aiMakers[model] { return known }
        guard let slash = model.firstIndex(of: "/") else { return BorelConfig.aiMaker }
        let provider = String(model[..<slash])
        let name = String(model[model.index(after: slash)...])
        // With Borel's AI Gateway off the proxy answers a catalogue id on its own model of that name, else its default.
        guard BorelConfig.aiGateway else {
            return BorelConfig.aiMakers[name.replacingOccurrences(of: ".", with: "-")] ?? BorelConfig.aiMaker
        }
        return name + " by " + (BorelConfig.aiCompanies[provider] ?? provider)
    }

    /// Forgets every answer the person gave, so the next AI request asks again.
    @MainActor
    static func resetConsent() {
        BorelAIConsent.shared.reset()
    }

    /// Sends the request with this app's session, and turns every failure into one plain sentence.
    private static func send(_ req: inout URLRequest, failure: String) async throws -> Data {
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue("swift", forHTTPHeaderField: "X-Borel-Surface")
        if let token = await BorelAuth.shared.accessToken() {
            req.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }
        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await URLSession.shared.data(for: req)
        } catch {
            throw BorelError(message: "Couldn't connect, so check your connection and try again.")
        }
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        guard (200..<300).contains(status) else {
            if status == 402 || status == 429 {
                throw BorelError(message: "AI isn't available right now, so please try again later.")
            }
            // Borel's own refusals are already a sentence a person can read.
            struct Refusal: Decodable { let error: String? }
            throw BorelError(message: (try? JSONDecoder().decode(Refusal.self, from: data))?.error ?? failure)
        }
        return data
    }
}

/// The person's answer to "Share with AI?", one per kind of AI request and
/// who answers it, remembered on this device for this app.
@MainActor
final class BorelAIConsent: ObservableObject {
    static let shared = BorelAIConsent()

    enum Kind: String, CaseIterable {
        case chat
        case image
    }

    static let turnedOff = "You turned off AI for this app. You can turn it on again in Settings."

    private var asking: [String: Task<Bool?, Never>] = [:]

    private init() {}

    /// Who a kind names when nothing more specific is known.
    static func defaultMaker(for kind: Kind) -> String {
        switch kind {
        case .chat: return BorelConfig.aiMaker
        case .image: return BorelConfig.imageMaker
        }
    }

    /// What is sent, to whom, and why: the sentence an Expo app asks with.
    static func message(for kind: Kind, maker: String? = nil) -> String {
        switch kind {
        case .chat:
            return "To answer, this app sends what you type through Vercel to \(maker ?? BorelConfig.aiMaker). They use it only to create the answer."
        case .image:
            return "To make the picture, this app sends your description through Vercel to OpenAI. OpenAI uses it only to create the picture."
        }
    }

    /// true when allowed, false when turned off, nil before the person was asked.
    func answer(for kind: Kind, maker: String? = nil) -> Bool? {
        UserDefaults.standard.object(forKey: key(for: kind, maker: maker ?? Self.defaultMaker(for: kind))) as? Bool
    }

    func set(_ allowed: Bool, for kind: Kind, maker: String? = nil) {
        objectWillChange.send()
        UserDefaults.standard.set(allowed, forKey: key(for: kind, maker: maker ?? Self.defaultMaker(for: kind)))
    }

    /// Turned off in settings: every kind, every maker, asked or not.
    var turnedOffEverywhere: Bool {
        UserDefaults.standard.bool(forKey: offKey)
    }

    /// On once AI was allowed and nothing has turned it off.
    var allowedEverywhere: Bool {
        let answers = rememberedKeys.compactMap { UserDefaults.standard.object(forKey: $0) as? Bool }
        return !turnedOffEverywhere && !answers.isEmpty && !answers.contains(false)
    }

    /// The settings toggle. On allows what the toggle names (chat with BorelConfig.aiMaker) and what the person was
    /// already asked about; another maker or a picture still asks first, naming who receives it. Off stops everything.
    func setEverywhere(_ allowed: Bool) {
        objectWillChange.send()
        if allowed {
            UserDefaults.standard.removeObject(forKey: offKey)
            for key in Set(rememberedKeys + [key(for: .chat, maker: BorelConfig.aiMaker)]) {
                UserDefaults.standard.set(true, forKey: key)
            }
        } else {
            UserDefaults.standard.set(true, forKey: offKey)
        }
    }

    func reset() {
        objectWillChange.send()
        UserDefaults.standard.removeObject(forKey: offKey)
        for key in rememberedKeys {
            UserDefaults.standard.removeObject(forKey: key)
        }
    }

    /// Returns once the person allows this kind; throws a plain sentence when they do not.
    func require(_ kind: Kind, maker: String? = nil) async throws {
        if turnedOffEverywhere { throw BorelError(message: Self.turnedOff) }
        let maker = maker ?? Self.defaultMaker(for: kind)
        if let given = answer(for: kind, maker: maker) {
            if given { return }
            throw BorelError(message: Self.turnedOff)
        }
        let id = key(for: kind, maker: maker)
        let task: Task<Bool?, Never>
        if let pending = asking[id] {
            task = pending
        } else {
            task = Task { await self.ask(kind, maker: maker) }
            asking[id] = task
        }
        let allowed = await task.value
        asking[id] = nil
        guard let allowed else {
            throw BorelError(message: "This feature shares what you send with AI, so it needs your permission. Please try again.")
        }
        if !allowed { throw BorelError(message: Self.turnedOff) }
    }

    private var prefix: String {
        "borel.aiConsent.v1:" + (Bundle.main.bundleIdentifier ?? "app") + ":"
    }

    /// Outside prefix, so it is never read as one maker's answer.
    private var offKey: String {
        "borel.aiConsent.v1.off:" + (Bundle.main.bundleIdentifier ?? "app")
    }

    private var rememberedKeys: [String] {
        UserDefaults.standard.dictionaryRepresentation().keys.filter { $0.hasPrefix(prefix) }
    }

    private func key(for kind: Kind, maker: String) -> String {
        prefix + kind.rawValue + ":" + maker
    }

    /// nil when there is no screen to ask on yet: nothing is remembered and nothing is sent.
    private func ask(_ kind: Kind, maker: String) async -> Bool? {
        guard let presenter = Self.topViewController() else { return nil }
        let allowed: Bool = await withCheckedContinuation { continuation in
            let alert = UIAlertController(
                title: "Share with AI?",
                message: Self.message(for: kind, maker: maker) + " Nothing is sent unless you allow it.",
                preferredStyle: .alert
            )
            alert.addAction(UIAlertAction(title: "Don't Allow", style: .cancel) { _ in
                continuation.resume(returning: false)
            })
            let allow = UIAlertAction(title: "Allow", style: .default) { _ in
                continuation.resume(returning: true)
            }
            alert.addAction(allow)
            alert.preferredAction = allow
            presenter.present(alert, animated: true)
        }
        set(allowed, for: kind, maker: maker)
        return allowed
    }

    private static func topViewController() -> UIViewController? {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        let windows = scenes.flatMap { $0.windows }
        var top = (windows.first { $0.isKeyWindow } ?? windows.first)?.rootViewController
        while let presented = top?.presentedViewController {
            top = presented
        }
        return top
    }
}

/// A settings row that turns this app's AI on or off, saying what is shared
/// and with whom. Every app that uses BorelAI shows it in its settings:
///
///     Form {
///         Section("AI") { BorelAIConsentToggle() }
///         BorelLegalLinks()
///     }
@MainActor
struct BorelAIConsentToggle: View {
    private let label: String
    @ObservedObject private var consent = BorelAIConsent.shared

    /// The label, in the app's own language. English by default.
    init(label: String = "Share with AI") {
        self.label = label
    }

    var body: some View {
        Toggle(isOn: allowed) {
            VStack(alignment: .leading, spacing: 2) {
                Text(label)
                Text(BorelAIConsent.message(for: .chat))
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var allowed: Binding<Bool> {
        Binding(
            get: { consent.allowedEverywhere },
            set: { on in consent.setEverywhere(on) }
        )
    }
}
