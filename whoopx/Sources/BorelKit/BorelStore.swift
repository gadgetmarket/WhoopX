// Written by Borel. Do not edit: Borel rewrites this file on every build.
import Combine
import Foundation
import StoreKit
import SwiftUI
import UIKit

/// What a purchase came to. Unlock only on .success: .pending is Ask to Buy or
/// a bank's confirmation, where nothing has been granted yet.
enum BorelPurchaseResult: Equatable {
    case success
    case pending
    case cancelled
    case failure(String)
}

/// In-App Purchase through Apple's StoreKit, by the slug Borel set each product
/// up with. Borel creates the products in App Store Connect when the app is
/// published, so the app never holds a product id or a price.
///
///     @StateObject private var pro = BorelProduct("pro-plan")
///     Button(pro.pricePerPeriod ?? "Subscribe") { Task { _ = await pro.buy() } }
///     BorelPaywallFooter(slug: "pro-plan")
@MainActor
final class BorelStore: ObservableObject {
    static let shared = BorelStore()

    /// The App Store's products, by slug, once it has answered.
    @Published private(set) var products: [String: StoreKit.Product] = [:]
    /// Product ids this buyer holds now: a permanent unlock or an active subscription.
    @Published private(set) var ownedProductIDs: Set<String> = []
    @Published private(set) var purchasing: Set<String> = []
    @Published private(set) var restoring = false
    /// Slugs the App Store has nothing for: a build not on the App Store yet, or the simulator.
    @Published private(set) var unavailable: Set<String> = []

    private var loading: Set<String> = []
    private var updates: Task<Void, Never>?

    private init() {
        // A purchase approved later (Ask to Buy), a renewal or a refund arrives here.
        updates = Task { [weak self] in
            for await result in StoreKit.Transaction.updates {
                guard case .verified(let transaction) = result else { continue }
                await transaction.finish()
                await self?.refreshEntitlements()
            }
        }
        // A subscription can lapse while the app sits in the background: ask again on the way back.
        NotificationCenter.default.addObserver(forName: UIApplication.didBecomeActiveNotification, object: nil, queue: .main) { _ in
            Task { @MainActor in await BorelStore.shared.refreshEntitlements() }
        }
        Task { await refreshEntitlements() }
    }

    /// The App Store product id a slug is sold under: "<bundle id>.iap.<slug>", as
    /// Borel creates it ("pro-plan" in one.borel.tally is one.borel.tally.iap.pro_plan).
    static func productID(for slug: String) -> String {
        let bundle = idPart(Bundle.main.bundleIdentifier ?? "")
        let name = idPart(slug)
        let id = (bundle.isEmpty ? "app" : bundle) + ".iap." + (name.isEmpty ? "product" : name)
        return String(id.prefix(100)).replacingOccurrences(of: "[_.]+$", with: "", options: .regularExpression)
    }

    /// Apple refuses a hyphen in a product id, though its help page lists them.
    private static func idPart(_ text: String) -> String {
        text.replacingOccurrences(of: "[^A-Za-z0-9_.]+", with: "_", options: .regularExpression)
            .replacingOccurrences(of: "_{2,}", with: "_", options: .regularExpression)
            .replacingOccurrences(of: "[.]{2,}", with: ".", options: .regularExpression)
            .replacingOccurrences(of: "^[_.]+|[_.]+$", with: "", options: .regularExpression)
    }

    func owns(_ slug: String) -> Bool {
        ownedProductIDs.contains(Self.productID(for: slug))
    }

    var ownsAnything: Bool { !ownedProductIDs.isEmpty }

    /// Asks the App Store for these products once each; their prices follow.
    func load(_ slugs: [String]) async {
        let wanted = slugs.filter { products[$0] == nil && !loading.contains($0) }
        guard !wanted.isEmpty else { return }
        loading.formUnion(wanted)
        defer { loading.subtract(wanted) }
        let bySlug = Dictionary(wanted.map { (Self.productID(for: $0), $0) }, uniquingKeysWith: { first, _ in first })
        do {
            let found = try await StoreKit.Product.products(for: Array(bySlug.keys))
            for product in found {
                if let slug = bySlug[product.id] {
                    products[slug] = product
                    unavailable.remove(slug)
                }
            }
            for slug in wanted where products[slug] == nil { unavailable.insert(slug) }
        } catch {
            // Offline or the App Store is down: says nothing about the product, so the next call asks again.
        }
    }

    /// What this buyer holds now, from the App Store. A consumable is used up rather
    /// than held, and a non-renewing pass is the app's own calendar to keep.
    func refreshEntitlements() async {
        var held: Set<String> = []
        for await result in StoreKit.Transaction.currentEntitlements {
            guard case .verified(let transaction) = result, transaction.revocationDate == nil else { continue }
            if transaction.productType == .consumable || transaction.productType == .nonRenewable { continue }
            held.insert(transaction.productID)
        }
        ownedProductIDs = held
    }

    func purchase(_ slug: String) async -> BorelPurchaseResult {
        guard !purchasing.contains(slug) else { return .cancelled }
        purchasing.insert(slug)
        defer { purchasing.remove(slug) }
        await load([slug])
        guard let product = products[slug] else {
            if unavailable.contains(slug) { return .failure("This purchase opens once the app is on the App Store.") }
            return .failure("Couldn't reach the App Store, so check your connection and try again.")
        }
        do {
            switch try await product.purchase() {
            case .success(let verification):
                switch verification {
                case .verified(let transaction):
                    await transaction.finish()
                    await refreshEntitlements()
                    return .success
                case .unverified:
                    return .failure("The App Store couldn't confirm this purchase, so please try again.")
                }
            case .pending:
                return .pending
            case .userCancelled:
                return .cancelled
            @unknown default:
                return .cancelled
            }
        } catch {
            return .failure("The purchase couldn't be completed, so please try again.")
        }
    }

    /// Restore Purchases: asks the App Store for this Apple ID's purchases. false when it couldn't be reached.
    func restore() async -> Bool {
        restoring = true
        defer { restoring = false }
        do {
            try await StoreKit.AppStore.sync()
        } catch {
            return false
        }
        await refreshEntitlements()
        return true
    }
}

/// One product the app sells, by its slug, for a view to watch:
///
///     @StateObject private var pro = BorelProduct("pro-plan")
///
/// Gate paid features on owned. Show the price only as pricePerPeriod (Apple's
/// own, for this buyer's storefront); never write a price into the app.
@MainActor
final class BorelProduct: ObservableObject {
    let slug: String
    private var watching: AnyCancellable?

    init(_ slug: String) {
        self.slug = slug
        let store = BorelStore.shared
        watching = store.objectWillChange.sink { [weak self] _ in self?.objectWillChange.send() }
        Task { await store.load([slug]) }
    }

    var owned: Bool { BorelStore.shared.owns(slug) }
    var purchasing: Bool { BorelStore.shared.purchasing.contains(slug) }
    var restoring: Bool { BorelStore.shared.restoring }
    /// false once the App Store had nothing for it: the simulator, or before the app is on the App Store.
    var available: Bool { !BorelStore.shared.unavailable.contains(slug) }
    var product: StoreKit.Product? { BorelStore.shared.products[slug] }
    /// The product's name as App Store Connect has it.
    var name: String? { product?.displayName }
    /// Apple's own localized price, "$4.99" or "49 kr".
    var displayPrice: String? { product?.displayPrice }
    var isSubscription: Bool { product?.type == .autoRenewable }
    var isConsumable: Bool { product?.type == .consumable }

    /// "month", "year", "2 months"... for a subscription; nil for anything else.
    var period: String? {
        guard let period = product?.subscription?.subscriptionPeriod else { return nil }
        let unit: String
        switch period.unit {
        case .day: unit = "day"
        case .week: unit = "week"
        case .month: unit = "month"
        case .year: unit = "year"
        @unknown default: unit = "period"
        }
        return period.value == 1 ? unit : "\(period.value) \(unit)s"
    }

    /// The price with its period, ready to show: "$4.99 / month". nil until the App Store answers.
    var pricePerPeriod: String? {
        guard let price = displayPrice else { return nil }
        guard let period else { return price }
        return "\(price) / \(period)"
    }

    func buy() async -> BorelPurchaseResult {
        await BorelStore.shared.purchase(slug)
    }

    /// false when the App Store couldn't be reached.
    func restore() async -> Bool {
        await BorelStore.shared.restore()
    }
}

/// Everything Apple requires under a paywall's purchase button: a subscription's
/// terms (the price per period, and that it renews until cancelled), Restore
/// Purchases (Guideline 3.1.1) and the Terms of Use and Privacy Policy links
/// (3.1.2). Show it directly under the purchase button. Its words are English by
/// default; pass them in the app's own language when it is not English.
@MainActor
struct BorelPaywallFooter: View {
    @StateObject private var product: BorelProduct
    private let restoreLabel: String
    private let termsLabel: String
    private let privacyLabel: String
    @State private var alertTitle = ""
    @State private var alertText = ""
    @State private var alertShown = false

    init(slug: String, restoreLabel: String = "Restore Purchases", termsLabel: String = "Terms of Use", privacyLabel: String = "Privacy Policy") {
        _product = StateObject(wrappedValue: BorelProduct(slug))
        self.restoreLabel = restoreLabel
        self.termsLabel = termsLabel
        self.privacyLabel = privacyLabel
    }

    var body: some View {
        VStack(spacing: 4) {
            if let terms {
                Text(terms)
                    .multilineTextAlignment(.center)
            }
            // A consumable is used up rather than owned, so there is nothing to restore.
            if !product.isConsumable {
                Button {
                    Task { await restore() }
                } label: {
                    Text(product.restoring ? "Restoring…" : restoreLabel)
                        .fontWeight(.semibold)
                        .frame(minHeight: 44)
                }
                .disabled(product.restoring)
            }
            HStack(spacing: 6) {
                Link(termsLabel, destination: BorelLegal.termsURL)
                Text("·")
                Link(privacyLabel, destination: BorelLegal.privacyURL)
            }
            .frame(minHeight: 44)
        }
        .font(.footnote)
        .foregroundStyle(.secondary)
        .tint(Color.secondary)
        .frame(maxWidth: .infinity)
        .alert(alertTitle, isPresented: $alertShown) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(alertText)
        }
    }

    private var terms: String? {
        guard product.isSubscription else { return nil }
        let head = [product.name, product.pricePerPeriod].compactMap { $0 }.joined(separator: ", ")
        return (head.isEmpty ? "" : head + ". ") + "Renews automatically until you cancel it in your App Store settings, at least 24 hours before the period ends."
    }

    private func restore() async {
        let reached = await product.restore()
        if !reached {
            show("Couldn't restore", "The App Store couldn't be reached. Try again in a moment.")
        } else if BorelStore.shared.ownsAnything {
            show("Restored", "Your purchases are back.")
        } else {
            show("Nothing to restore", "No earlier purchases were found for this Apple ID.")
        }
    }

    private func show(_ title: String, _ text: String) {
        alertTitle = title
        alertText = text
        alertShown = true
    }
}

/// A ready-made paywall: an SF Symbol, the plan's title and what it includes,
/// the purchase button with Apple's price, and BorelPaywallFooter under it.
/// Present it as a sheet, or push it:
///
///     .sheet(isPresented: $showingPaywall) {
///         BorelPaywall(slug: "pro-plan", title: "Tally Pro", benefits: ["Unlimited tallies", "iCloud sync"])
///     }
@MainActor
struct BorelPaywall: View {
    @StateObject private var product: BorelProduct
    private let slug: String
    private let title: String
    private let benefits: [String]
    private let systemImage: String
    private let buyLabel: String
    private let ownedLabel: String
    private let onPurchased: (() -> Void)?
    @Environment(\.dismiss) private var dismiss
    @State private var failure: String?

    init(
        slug: String,
        title: String,
        benefits: [String] = [],
        systemImage: String = "sparkles",
        buyLabel: String = "Continue",
        ownedLabel: String = "You have it",
        onPurchased: (() -> Void)? = nil
    ) {
        _product = StateObject(wrappedValue: BorelProduct(slug))
        self.slug = slug
        self.title = title
        self.benefits = benefits
        self.systemImage = systemImage
        self.buyLabel = buyLabel
        self.ownedLabel = ownedLabel
        self.onPurchased = onPurchased
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                Image(systemName: systemImage)
                    .font(.system(size: 52, weight: .semibold))
                    .foregroundStyle(.tint)
                    .padding(.top, 40)
                Text(title)
                    .font(.largeTitle.bold())
                    .multilineTextAlignment(.center)
                if let price = product.pricePerPeriod {
                    Text(price)
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .contentTransition(.numericText())
                }
                if !benefits.isEmpty {
                    VStack(alignment: .leading, spacing: 14) {
                        ForEach(benefits, id: \.self) { benefit in
                            Label {
                                Text(benefit)
                            } icon: {
                                Image(systemName: "checkmark.circle.fill").foregroundStyle(.tint)
                            }
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.top, 8)
                }
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 24)
        }
        .safeAreaInset(edge: .bottom) {
            VStack(spacing: 4) {
                if product.owned {
                    Label(ownedLabel, systemImage: "checkmark.seal.fill")
                        .font(.headline)
                        .foregroundStyle(.tint)
                        .frame(maxWidth: .infinity, minHeight: 50)
                } else {
                    Button {
                        Task { await buy() }
                    } label: {
                        Group {
                            if product.purchasing {
                                ProgressView()
                            } else {
                                Text(buyLabel).font(.headline)
                            }
                        }
                        .frame(maxWidth: .infinity, minHeight: 34)
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
                    .disabled(product.purchasing)
                }
                BorelPaywallFooter(slug: slug)
            }
            .padding(.horizontal, 24)
            .padding(.top, 12)
            .background(.bar)
        }
        .sensoryFeedback(.success, trigger: product.owned)
        .alert("Couldn't complete the purchase", isPresented: failureShown) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(failure ?? "")
        }
    }

    private var failureShown: Binding<Bool> {
        Binding(get: { failure != nil }, set: { if !$0 { failure = nil } })
    }

    private func buy() async {
        switch await product.buy() {
        case .success:
            if let onPurchased { onPurchased() } else { dismiss() }
        case .failure(let message):
            failure = message
        case .pending, .cancelled:
            break
        }
    }
}
