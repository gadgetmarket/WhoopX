// Written by Borel. Do not edit: Borel rewrites this file on every build.
import SwiftUI

/// The two links every app has to show (App Store Review Guidelines 5.1.1 and
/// 3.1.2): this app's own Privacy Policy, hosted and kept current by Borel, and
/// its Terms of Use. Never type either address anywhere else.
enum BorelLegal {
    static let privacyURL = URL(string: "https://api.borel.one/app/42b7a936-80cd-4f48-86fe-3815a69d5dc4/privacy")!
    static let termsURL = URL(string: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/")!
}

/// Terms of Use and Privacy Policy rows, plus Delete Account while someone is
/// signed in. It is a Section: show it once, at the bottom of the settings,
/// profile or about screen's List or Form.
///
///     Form {
///         Section("Reminders") { ... }
///         BorelLegalLinks()
///     }
@MainActor
struct BorelLegalLinks: View {
    private let termsLabel: String
    private let privacyLabel: String
    private let deleteAccountLabel: String

    @ObservedObject private var auth = BorelAuth.shared
    @State private var confirmingDelete = false
    @State private var deleting = false
    @State private var failure: String?

    /// The labels, in the app's own language. English by default.
    init(termsLabel: String = "Terms of Use", privacyLabel: String = "Privacy Policy", deleteAccountLabel: String = "Delete Account") {
        self.termsLabel = termsLabel
        self.privacyLabel = privacyLabel
        self.deleteAccountLabel = deleteAccountLabel
    }

    var body: some View {
        Section {
            Link(destination: BorelLegal.termsURL) {
                Label(termsLabel, systemImage: "doc.text")
            }
            Link(destination: BorelLegal.privacyURL) {
                Label(privacyLabel, systemImage: "hand.raised")
            }
            if auth.isSignedIn {
                Button(role: .destructive) {
                    confirmingDelete = true
                } label: {
                    if deleting {
                        ProgressView()
                    } else {
                        Label(deleteAccountLabel, systemImage: "person.crop.circle.badge.xmark")
                    }
                }
                .disabled(deleting)
                .confirmationDialog("Delete your account?", isPresented: $confirmingDelete, titleVisibility: .visible) {
                    Button(deleteAccountLabel, role: .destructive) {
                        Task { await deleteAccount() }
                    }
                    Button("Cancel", role: .cancel) {}
                } message: {
                    Text("Your account and everything saved in it are deleted for good. This can't be undone.")
                }
                .alert("Couldn't delete your account", isPresented: failureShown) {
                    Button("OK", role: .cancel) {}
                } message: {
                    Text(failure ?? "")
                }
            }
        }
    }

    private var failureShown: Binding<Bool> {
        Binding(get: { failure != nil }, set: { if !$0 { failure = nil } })
    }

    private func deleteAccount() async {
        deleting = true
        defer { deleting = false }
        do {
            try await auth.deleteAccount()
        } catch {
            failure = error.localizedDescription
        }
    }
}
