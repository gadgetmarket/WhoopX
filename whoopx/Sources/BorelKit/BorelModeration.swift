// Written by Borel. Do not edit: Borel rewrites this file on every build.
import Foundation
import SwiftUI
import UIKit

/// Report and block, for every app where people see each other's posts,
/// comments, messages, reviews or profiles (App Store Review Guideline 1.2).
/// A report goes to the app's owner. What someone reported, and everyone they
/// blocked, is hidden for them at once and on every device they sign in on.
///
///     @ObservedObject private var moderation = BorelModeration.shared
///
///     List(moderation.visible(posts, author: { $0.userId })) { post in
///         PostRow(post: post)
///             .borelReportMenu(contentId: post.id, authorId: post.userId, authorName: post.authorName, table: "posts", excerpt: post.text)
///     }
///
///     Form {
///         BorelBlockedUsersList()
///         BorelLegalLinks()
///     }
@MainActor
final class BorelModeration: ObservableObject {
    static let shared = BorelModeration()

    /// Why something is reported: the reasons Borel's server takes.
    enum Reason: String, CaseIterable, Identifiable {
        case spam
        case abuse
        case sexual
        case violence
        case other

        var id: String { rawValue }

        var label: String {
            switch self {
            case .spam: return "Spam"
            case .abuse: return "Harassment or abuse"
            case .sexual: return "Sexual content"
            case .violence: return "Violence or threats"
            case .other: return "Something else"
            }
        }
    }

    /// Account ids the signed-in person blocked.
    @Published private(set) var blockedIds: Set<String> = []
    /// Ids of the posts, comments or messages the signed-in person reported.
    @Published private(set) var reportedIds: Set<String> = []

    private var loadedFor: String?
    private var loadingFor: String?
    // Bumped by every report, block, unblock and change of account, so a load still on its way cannot undo one.
    private var epoch = 0
    private let namesKey = "borel.moderation.names"

    private init() {}

    /// Sends a report to the app's owner and hides the item for this person.
    func report(contentId: String, authorId: String? = nil, table: String? = nil, kind: String? = nil, excerpt: String? = nil, reason: Reason = .other) async throws {
        var body: [String: Any] = ["contentId": contentId, "reason": reason.rawValue]
        if let authorId = Self.nonEmpty(authorId) { body["authorId"] = authorId }
        if let table = Self.nonEmpty(table) { body["table"] = table }
        if let kind = Self.nonEmpty(kind) { body["kind"] = kind }
        if let excerpt { body["excerpt"] = Self.clipped(excerpt, to: 500) }
        try await call("report", body: body, failure: "That report couldn't be sent. Please try again.")
        epoch += 1
        reportedIds.insert(contentId)
    }

    /// Hides everything this account posts or sends, for this person, everywhere they sign in.
    func block(userId: String, name: String? = nil) async throws {
        try await call("block", body: ["userId": userId], failure: "That person couldn't be blocked. Please try again.")
        epoch += 1
        blockedIds.insert(userId)
        if let name, !name.isEmpty { remember(name, for: userId) }
    }

    func unblock(userId: String) async throws {
        try await call("unblock", body: ["userId": userId], failure: "That person couldn't be unblocked. Please try again.")
        epoch += 1
        blockedIds.remove(userId)
    }

    /// nil for nil, an empty or a blank string: the server refuses an empty id.
    nonisolated static func nonEmpty(_ value: String?) -> String? {
        guard let value, !value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return nil }
        return value
    }

    /// At most this many UTF-16 units, the way the server counts a text's length.
    private static func clipped(_ text: String, to limit: Int) -> String {
        var out = String(text.prefix(limit))
        while out.utf16.count > limit { out.removeLast() }
        return out
    }

    /// Checks text before it is posted where others see it. Throws a plain
    /// sentence to show instead of posting when it may break the community rules.
    /// A check that can't be reached lets the text through.
    func check(_ text: String) async throws {
        var req = URLRequest(url: BorelConfig.moderationURL.appendingPathComponent("check"))
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue("swift", forHTTPHeaderField: "X-Borel-Surface")
        req.httpBody = try? JSONSerialization.data(withJSONObject: ["text": Self.clipped(text, to: 20000)])
        let result = try? await URLSession.shared.data(for: req)
        guard let result, let http = result.1 as? HTTPURLResponse, (200..<300).contains(http.statusCode) else { return }
        struct Answer: Decodable { let allowed: Bool? }
        if (try? JSONDecoder().decode(Answer.self, from: result.0))?.allowed == false {
            throw BorelError(message: "This can't be posted because it may break the community rules. Please change it and try again.")
        }
    }

    /// True when this person reported the item or blocked its author.
    func isHidden(contentId: String?, authorId: String?) -> Bool {
        if let contentId, reportedIds.contains(contentId) { return true }
        if let authorId, blockedIds.contains(authorId) { return true }
        return false
    }

    /// The items this person should see. Filter every list of posts, comments,
    /// messages or profiles through it, in a view that observes BorelModeration.shared.
    func visible<T>(_ items: [T], id: (T) -> String, author: (T) -> String?) -> [T] {
        items.filter { !isHidden(contentId: id($0), authorId: author($0)) }
    }

    /// The same for Identifiable items: the item's id is what a report names.
    func visible<T: Identifiable>(_ items: [T], author: (T) -> String?) -> [T] {
        items.filter { !isHidden(contentId: String(describing: $0.id), authorId: author($0)) }
    }

    /// Loads what the signed-in person reported and blocked, once per account.
    func loadIfNeeded() async {
        let me = BorelAuth.shared.user?.id
        if loadedFor != nil, loadedFor != me {
            // Someone else signed in: what the last person reported and blocked is theirs.
            epoch += 1
            loadedFor = nil
            blockedIds = []
            reportedIds = []
        }
        guard let me, loadedFor == nil else { return }
        await load(for: me)
    }

    /// Loads it again, for a list of blocked people that must be current.
    func refresh() async {
        guard let me = BorelAuth.shared.user?.id else { return }
        await load(for: me)
    }

    /// The name someone had when this person blocked them, kept on this device.
    func name(for userId: String) -> String? {
        (UserDefaults.standard.dictionary(forKey: namesKey) as? [String: String])?[userId]
    }

    /// Report or Block, asked the way core/db.ts's menu asks. True when something
    /// was reported or someone was blocked.
    @discardableResult
    func openMenu(_ target: BorelReportTarget) async -> Bool {
        var choices: [(String, UIAlertAction.Style)] = [("Report", .default)]
        if target.authorId != nil { choices.append(("Block \(target.displayName)", .destructive)) }
        guard let picked = await choose(title: target.kind.map { "This \($0)" } ?? "Options", message: nil, choices: choices) else { return false }
        if picked == 0 { return await askToReport(target) }
        return await askToBlock(target)
    }

    /// Asks why, sends the report and says what happens next.
    @discardableResult
    func askToReport(_ target: BorelReportTarget) async -> Bool {
        let reasons = Reason.allCases
        guard let picked = await choose(title: "Why are you reporting this?", message: nil, choices: reasons.map { ($0.label, UIAlertAction.Style.default) }) else { return false }
        do {
            try await report(contentId: target.contentId, authorId: target.authorId, table: target.table, kind: target.kind, excerpt: target.excerpt, reason: reasons[picked])
            await alert(title: "Thanks for reporting", message: "It's hidden for you now, and it will be reviewed within 24 hours.")
            return true
        } catch {
            await alert(title: "Couldn't report", message: error.localizedDescription)
            return false
        }
    }

    /// Asks first, then blocks the item's author.
    @discardableResult
    func askToBlock(_ target: BorelReportTarget) async -> Bool {
        guard let authorId = target.authorId else { return false }
        let sure = await choose(title: "Block \(target.displayName)?", message: "You won't see anything they post or send.", choices: [("Block", .destructive)])
        guard sure != nil else { return false }
        do {
            try await block(userId: authorId, name: target.authorName)
            await alert(title: "Blocked", message: "You won't see anything from them.")
            return true
        } catch {
            await alert(title: "Couldn't block", message: error.localizedDescription)
            return false
        }
    }

    /// A plain alert with OK, on whatever screen is showing.
    func alert(title: String, message: String) async {
        guard let presenter = await Self.freePresenter() else { return }
        let alert = UIAlertController(title: title, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        presenter.present(alert, animated: true)
    }

    private func load(for me: String) async {
        guard loadingFor != me else { return }
        loadingFor = me
        defer { if loadingFor == me { loadingFor = nil } }
        let started = epoch
        guard let data = try? await call("state", body: nil, failure: "Couldn't load the people you blocked.") else { return }
        struct Stored: Decodable { let blocked: [String]?; let reported: [String]? }
        // A report, block or unblock made while this was on its way is newer than what it brings.
        guard epoch == started, BorelAuth.shared.user?.id == me, let state = try? JSONDecoder().decode(Stored.self, from: data) else { return }
        blockedIds = Set(state.blocked ?? [])
        reportedIds = Set(state.reported ?? [])
        loadedFor = me
    }

    private func remember(_ name: String, for userId: String) {
        var names = (UserDefaults.standard.dictionary(forKey: namesKey) as? [String: String]) ?? [:]
        names[userId] = name
        UserDefaults.standard.set(names, forKey: namesKey)
    }

    @discardableResult
    private func call(_ path: String, body: [String: Any]?, failure: String) async throws -> Data {
        guard let token = await BorelAuth.shared.accessToken() else {
            throw BorelError(message: "Sign in to report or block.")
        }
        var req = URLRequest(url: BorelConfig.moderationURL.appendingPathComponent(path))
        req.httpMethod = body == nil ? "GET" : "POST"
        req.httpShouldHandleCookies = false
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue("swift", forHTTPHeaderField: "X-Borel-Surface")
        req.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        if let body { req.httpBody = try? JSONSerialization.data(withJSONObject: body) }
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
            throw BorelError(message: said?.error ?? failure)
        }
        return data
    }

    /// The button tapped, or nil for Cancel or when there is no screen to ask on.
    private func choose(title: String, message: String?, choices: [(String, UIAlertAction.Style)]) async -> Int? {
        guard let presenter = await Self.freePresenter() else { return nil }
        return await withCheckedContinuation { continuation in
            let alert = UIAlertController(title: title, message: message, preferredStyle: .alert)
            for (index, choice) in choices.enumerated() {
                alert.addAction(UIAlertAction(title: choice.0, style: choice.1) { _ in
                    continuation.resume(returning: index)
                })
            }
            alert.addAction(UIAlertAction(title: "Cancel", style: .cancel) { _ in
                continuation.resume(returning: nil)
            })
            presenter.present(alert, animated: true)
        }
    }

    /// The top screen once nothing is opening or closing over it (a context
    /// menu, the last alert), or nil after about two seconds. A present call
    /// made while one is still closing is dropped, and its question never shows.
    private static func freePresenter() async -> UIViewController? {
        for _ in 0..<20 {
            if let top = topViewController(), top.presentedViewController == nil, !top.isBeingPresented, !top.isBeingDismissed {
                return top
            }
            try? await Task.sleep(nanoseconds: 100_000_000)
        }
        return nil
    }

    private static func topViewController() -> UIViewController? {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        let windows = scenes.flatMap { $0.windows }
        var top = (windows.first { $0.isKeyWindow } ?? windows.first)?.rootViewController
        while let presented = top?.presentedViewController, !presented.isBeingDismissed {
            top = presented
        }
        return top
    }
}

/// One post, comment, message or profile, for a report or a block.
struct BorelReportTarget {
    /// The item's id: what the report names, so the owner can find and remove it.
    let contentId: String
    /// The account id of whoever wrote it. Without one there is nobody to block.
    let authorId: String?
    let authorName: String?
    /// The table the item is in.
    let table: String?
    /// "post", "comment", "message", "profile"...
    let kind: String?
    /// A short piece of the text, so the owner knows what was reported.
    let excerpt: String?

    init(contentId: String, authorId: String?, authorName: String? = nil, table: String? = nil, kind: String? = nil, excerpt: String? = nil) {
        self.contentId = contentId
        self.authorId = BorelModeration.nonEmpty(authorId)
        self.authorName = authorName
        self.table = table
        self.kind = kind
        self.excerpt = excerpt
    }

    var displayName: String {
        guard let authorName, !authorName.isEmpty else { return "this person" }
        return authorName
    }
}

extension View {
    /// Report and Block on one item someone else wrote: a long press offers
    /// Report (with a reason) and Block with the author's name. Put it on every
    /// post, comment, message or profile row; the person's own items get no menu.
    @MainActor
    func borelReportMenu(
        contentId: some CustomStringConvertible,
        authorId: String?,
        authorName: String? = nil,
        table: String? = nil,
        kind: String? = nil,
        excerpt: String? = nil
    ) -> some View {
        BorelReportMenuHost(
            content: self,
            target: BorelReportTarget(contentId: contentId.description, authorId: authorId, authorName: authorName, table: table, kind: kind, excerpt: excerpt)
        )
    }
}

@MainActor
struct BorelReportMenuHost<Wrapped: View>: View {
    let content: Wrapped
    let target: BorelReportTarget
    @ObservedObject private var auth = BorelAuth.shared

    init(content: Wrapped, target: BorelReportTarget) {
        self.content = content
        self.target = target
    }

    var body: some View {
        if let me = auth.user?.id, me == target.authorId {
            content
        } else {
            content
                .contextMenu {
                    Button {
                        afterMenuCloses { await BorelModeration.shared.askToReport(target) }
                    } label: {
                        Label("Report", systemImage: "flag")
                    }
                    if target.authorId != nil {
                        Button(role: .destructive) {
                            afterMenuCloses { await BorelModeration.shared.askToBlock(target) }
                        } label: {
                            Label("Block \(target.displayName)", systemImage: "hand.raised")
                        }
                    }
                }
                .task(id: auth.user?.id) { await BorelModeration.shared.loadIfNeeded() }
        }
    }

    /// The context menu is still closing when its button runs; an alert shown at once would close with it.
    private func afterMenuCloses(_ work: @escaping @MainActor () async -> Bool) {
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 450_000_000)
            _ = await work()
        }
    }
}

/// A visible "..." button with the same Report and Block, for a post's header
/// where a long press is not enough of a hint.
@MainActor
struct BorelReportButton: View {
    private let target: BorelReportTarget
    @ObservedObject private var auth = BorelAuth.shared

    init(contentId: some CustomStringConvertible, authorId: String?, authorName: String? = nil, table: String? = nil, kind: String? = nil, excerpt: String? = nil) {
        target = BorelReportTarget(contentId: contentId.description, authorId: authorId, authorName: authorName, table: table, kind: kind, excerpt: excerpt)
    }

    var body: some View {
        if let me = auth.user?.id, me == target.authorId {
            EmptyView()
        } else {
            Button {
                Task { await BorelModeration.shared.openMenu(target) }
            } label: {
                Image(systemName: "ellipsis")
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Report or block")
            .task(id: auth.user?.id) { await BorelModeration.shared.loadIfNeeded() }
        }
    }
}

/// The people this person blocked, each with Unblock. It is a Section: show it
/// in the settings or profile screen's List or Form.
@MainActor
struct BorelBlockedUsersList: View {
    private let title: String
    private let emptyText: String
    private let unblockLabel: String

    @ObservedObject private var auth = BorelAuth.shared
    @ObservedObject private var moderation = BorelModeration.shared
    @State private var working: String?

    /// The words, in the app's own language. English by default.
    init(title: String = "Blocked people", emptyText: String = "You haven't blocked anyone.", unblockLabel: String = "Unblock") {
        self.title = title
        self.emptyText = emptyText
        self.unblockLabel = unblockLabel
    }

    var body: some View {
        Section(title) {
            if !auth.isSignedIn {
                Text("Sign in to see the people you blocked.")
                    .foregroundStyle(.secondary)
            } else if moderation.blockedIds.isEmpty {
                Text(emptyText)
                    .foregroundStyle(.secondary)
            } else {
                ForEach(moderation.blockedIds.sorted(), id: \.self) { userId in
                    HStack {
                        Text(moderation.name(for: userId) ?? "Someone you blocked")
                        Spacer()
                        if working == userId {
                            ProgressView()
                        } else {
                            Button(unblockLabel) {
                                Task { await unblock(userId) }
                            }
                            .buttonStyle(.borderless)
                        }
                    }
                }
            }
        }
        .task(id: auth.user?.id) { await moderation.refresh() }
    }

    private func unblock(_ userId: String) async {
        working = userId
        defer { working = nil }
        do {
            try await moderation.unblock(userId: userId)
        } catch {
            await moderation.alert(title: "Couldn't unblock", message: error.localizedDescription)
        }
    }
}
