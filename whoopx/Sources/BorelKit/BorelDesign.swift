// Written by Borel. Do not edit: Borel rewrites this file on every build.
import SwiftUI
import UIKit

// Borel's design vocabulary. Set the app's one accent once, on the root view: RootView().tint(Color(borelHex: 0xF2643A)).
// Every piece below takes that accent unless it is handed a colour of its own.

/// Spacing steps: 4, 8, 12, 16, 20, 28, 40 points.
enum BorelSpacing {
    static let xxs: CGFloat = 4
    static let xs: CGFloat = 8
    static let s: CGFloat = 12
    static let m: CGFloat = 16
    static let l: CGFloat = 20
    static let xl: CGFloat = 28
    static let xxl: CGFloat = 40
}

/// Corner radii, always drawn with the continuous (squircle) curve.
enum BorelRadius {
    static let s: CGFloat = 10
    static let m: CGFloat = 14
    static let l: CGFloat = 20
}

extension Color {
    /// A colour from a 0xRRGGBB number, e.g. Color(borelHex: 0x2F7D5B).
    init(borelHex hex: UInt32, opacity: Double = 1) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: opacity
        )
    }

    /// The screen behind cards, and a card on it; both follow light and dark mode.
    static let borelBackground = Color(uiColor: .systemGroupedBackground)
    static let borelCard = Color(uiColor: .secondarySystemGroupedBackground)
    /// The empty part of a bar or a ring.
    static let borelTrack = Color(uiColor: .tertiarySystemFill)
    static let borelSuccess = Color.green
    static let borelWarning = Color.orange
    static let borelDanger = Color.red
}

extension Font {
    /// Big numbers on stat tiles and summaries: rounded and bold, scaling with Dynamic Type.
    static let borelNumber = Font.system(.title, design: .rounded).weight(.bold)
    static let borelNumberLarge = Font.system(.largeTitle, design: .rounded).weight(.bold)
}

private func borelStyle(_ color: Color?) -> AnyShapeStyle {
    if let color { return AnyShapeStyle(color) }
    return AnyShapeStyle(.tint)
}

extension View {
    /// The grouped background behind a ScrollView of cards, edge to edge.
    func borelScreenBackground() -> some View {
        background(Color.borelBackground.ignoresSafeArea())
    }

    /// A line under the large navigation title, e.g. "12 ideas" (iOS 26 and later; nothing earlier).
    func borelSubtitle(_ text: String) -> some View {
        modifier(BorelSubtitleModifier(text: text))
    }

    /// A round accent button floating at the bottom trailing corner, above the tab bar, that scrolling content
    /// never hides. Put it on the screen inside the NavigationStack.
    func borelFloatingButton(_ label: String = "Add", systemImage: String = "plus", action: @escaping () -> Void) -> some View {
        safeAreaInset(edge: .bottom, alignment: .trailing, spacing: 0) {
            BorelFloatingButton(label, systemImage: systemImage, action: action)
                .padding(.trailing, BorelSpacing.l)
                .padding(.bottom, BorelSpacing.s)
        }
    }
}

struct BorelSubtitleModifier: ViewModifier {
    let text: String

    func body(content: Content) -> some View {
        if #available(iOS 26.0, *) {
            content.navigationSubtitle(text)
        } else {
            content
        }
    }
}

/// A section's title in its colour with a count beside it, for a List Section header or above a group of cards.
///     Section { ... } header: { BorelSectionHeader("Filming", count: 3, systemImage: "video.fill", color: .pink) }
struct BorelSectionHeader: View {
    let title: String
    var count: Int?
    var systemImage: String?
    var color: Color?

    init(_ title: String, count: Int? = nil, systemImage: String? = nil, color: Color? = nil) {
        self.title = title
        self.count = count
        self.systemImage = systemImage
        self.color = color
    }

    var body: some View {
        HStack(spacing: BorelSpacing.xs) {
            if let systemImage {
                Image(systemName: systemImage)
                    .font(.subheadline.weight(.semibold))
            }
            Text(title)
                .font(.headline)
            if let count {
                Text("\(count)")
                    .font(.caption.weight(.bold))
                    .monospacedDigit()
                    .padding(.horizontal, 7)
                    .padding(.vertical, 2)
                    .background(Capsule().fill(borelStyle(color).opacity(0.16)))
            }
            Spacer(minLength: 0)
        }
        .foregroundStyle(borelStyle(color))
        .textCase(nil)
        .accessibilityElement(children: .combine)
    }
}

/// An SF Symbol on a rounded colour tile, the way Settings and the App Store mark an item.
struct BorelIconTile: View {
    let systemImage: String
    var color: Color?
    var size: CGFloat
    @ScaledMetric(relativeTo: .body) private var scale: CGFloat = 1

    init(systemImage: String, color: Color? = nil, size: CGFloat = 36) {
        self.systemImage = systemImage
        self.color = color
        self.size = size
    }

    var body: some View {
        let side = size * scale
        ZStack {
            if let color {
                RoundedRectangle(cornerRadius: side * 0.28, style: .continuous).fill(color.gradient)
            } else {
                RoundedRectangle(cornerRadius: side * 0.28, style: .continuous).fill(.tint)
            }
            Image(systemName: systemImage)
                .font(.system(size: side * 0.46, weight: .semibold))
                .foregroundStyle(.white)
        }
        .frame(width: side, height: side)
        .accessibilityHidden(true)
    }
}

/// One item: an icon tile, a title, a secondary line, and a date or short detail at the trailing edge.
///     BorelRow(idea.title, subtitle: idea.platform, systemImage: "play.rectangle.fill", color: .red, date: idea.createdAt)
struct BorelRow: View {
    let title: String
    var subtitle: String?
    var systemImage: String?
    var color: Color?
    var detail: String?
    var date: Date?

    init(_ title: String, subtitle: String? = nil, systemImage: String? = nil, color: Color? = nil, detail: String? = nil, date: Date? = nil) {
        self.title = title
        self.subtitle = subtitle
        self.systemImage = systemImage
        self.color = color
        self.detail = detail
        self.date = date
    }

    var body: some View {
        HStack(spacing: BorelSpacing.s) {
            if let systemImage {
                BorelIconTile(systemImage: systemImage, color: color)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.body.weight(.semibold))
                    .foregroundStyle(.primary)
                    .lineLimit(2)
                if let subtitle {
                    Text(subtitle)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }
            }
            Spacer(minLength: BorelSpacing.xs)
            if let detail {
                Text(detail)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
            } else if let date {
                Text(date, format: .dateTime.day().month(.abbreviated))
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 2)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }
}

/// Content on a rounded card that stands off the grouped background: the inset-grouped look outside a List, for
/// detail screens, summaries and forms in a ScrollView. A title is shown above the content when given.
struct BorelCard<Content: View>: View {
    var title: String?
    var padding: CGFloat
    let content: Content

    init(_ title: String? = nil, padding: CGFloat = BorelSpacing.m, @ViewBuilder content: () -> Content) {
        self.title = title
        self.padding = padding
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: BorelSpacing.s) {
            if let title {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.secondary)
            }
            content
        }
        .padding(padding)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.borelCard, in: RoundedRectangle(cornerRadius: BorelRadius.l, style: .continuous))
    }
}

/// A label and its value on one line inside a BorelCard: "Status  Filming", "Calories  420".
struct BorelInfoRow: View {
    let label: String
    let value: String
    var systemImage: String?

    init(_ label: String, value: String, systemImage: String? = nil) {
        self.label = label
        self.value = value
        self.systemImage = systemImage
    }

    var body: some View {
        HStack(spacing: BorelSpacing.s) {
            if let systemImage {
                Image(systemName: systemImage)
                    .foregroundStyle(.tint)
                    .frame(minWidth: 22)
            }
            Text(label)
                .foregroundStyle(.secondary)
            Spacer(minLength: BorelSpacing.s)
            Text(value)
                .fontWeight(.medium)
                .foregroundStyle(.primary)
                .multilineTextAlignment(.trailing)
        }
        .font(.body)
        .accessibilityElement(children: .combine)
    }
}

/// A number with its label on a card, for a row of two or three: "12  day streak".
struct BorelStatTile: View {
    let label: String
    let value: String
    var systemImage: String?
    var color: Color?

    init(_ label: String, value: String, systemImage: String? = nil, color: Color? = nil) {
        self.label = label
        self.value = value
        self.systemImage = systemImage
        self.color = color
    }

    var body: some View {
        VStack(alignment: .leading, spacing: BorelSpacing.xs) {
            if let systemImage {
                Image(systemName: systemImage)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(borelStyle(color))
            }
            Text(value)
                .font(.borelNumber)
                .monospacedDigit()
                .foregroundStyle(.primary)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            Text(label)
                .font(.footnote)
                .foregroundStyle(.secondary)
                .lineLimit(2)
        }
        .padding(BorelSpacing.m)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.borelCard, in: RoundedRectangle(cornerRadius: BorelRadius.l, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}

/// A rounded bar filled to value (0 to 1) in the accent or a colour of its own.
struct BorelProgressBar: View {
    let value: Double
    var color: Color?
    @ScaledMetric(relativeTo: .body) private var height: CGFloat = 8

    init(value: Double, color: Color? = nil) {
        self.value = value
        self.color = color
    }

    private var fraction: Double {
        value.isFinite ? min(max(value, 0), 1) : 0
    }

    var body: some View {
        Capsule()
            .fill(Color.borelTrack)
            .frame(height: height)
            .overlay(alignment: .leading) {
                GeometryReader { geo in
                    Capsule()
                        .fill(borelStyle(color))
                        .frame(width: geo.size.width * fraction)
                }
            }
            .clipShape(Capsule())
            .animation(.smooth, value: fraction)
            .accessibilityElement()
            .accessibilityValue(Text(fraction, format: .percent.precision(.fractionLength(0))))
    }
}

/// The round accent button behind borelFloatingButton(...), for placing it yourself.
struct BorelFloatingButton: View {
    let label: String
    let systemImage: String
    let action: () -> Void
    @ScaledMetric(relativeTo: .title2) private var side: CGFloat = 58

    init(_ label: String = "Add", systemImage: String = "plus", action: @escaping () -> Void) {
        self.label = label
        self.systemImage = systemImage
        self.action = action
    }

    var body: some View {
        if #available(iOS 26.0, *) {
            Button(action: action) {
                Image(systemName: systemImage)
                    .font(.title2.weight(.semibold))
                    .frame(width: side, height: side)
            }
            .buttonStyle(.glassProminent)
            .buttonBorderShape(.circle)
            .accessibilityLabel(label)
        } else {
            Button(action: action) {
                Image(systemName: systemImage)
                    .font(.title2.weight(.semibold))
                    .foregroundStyle(.white)
                    .frame(width: side, height: side)
                    .background(Circle().fill(.tint))
                    .shadow(color: .black.opacity(0.18), radius: 10, y: 4)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(label)
        }
    }
}

/// A full-width filled button in the accent, for the one main action of a sheet or screen:
///     Button("Save idea") { save() }.buttonStyle(.borelPrimary)
struct BorelPrimaryButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity, minHeight: 52)
            .padding(.horizontal, BorelSpacing.m)
            .background(.tint, in: RoundedRectangle(cornerRadius: BorelRadius.m, style: .continuous))
            .opacity(isEnabled ? (configuration.isPressed ? 0.85 : 1) : 0.45)
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .animation(.snappy(duration: 0.15), value: configuration.isPressed)
    }
}

extension ButtonStyle where Self == BorelPrimaryButtonStyle {
    static var borelPrimary: BorelPrimaryButtonStyle { BorelPrimaryButtonStyle() }
}

/// What a screen shows before it has anything: a tinted symbol, a title, one sentence and the action that fills it.
struct BorelEmptyState: View {
    let title: String
    let message: String
    let systemImage: String
    var actionTitle: String?
    var action: (() -> Void)?
    @ScaledMetric(relativeTo: .largeTitle) private var circle: CGFloat = 96

    init(_ title: String, message: String, systemImage: String, actionTitle: String? = nil, action: (() -> Void)? = nil) {
        self.title = title
        self.message = message
        self.systemImage = systemImage
        self.actionTitle = actionTitle
        self.action = action
    }

    var body: some View {
        VStack(spacing: BorelSpacing.m) {
            Image(systemName: systemImage)
                .font(.system(size: circle * 0.42, weight: .semibold))
                .foregroundStyle(.tint)
                .frame(width: circle, height: circle)
                .background(Circle().fill(.tint.opacity(0.12)))
                .accessibilityHidden(true)
            VStack(spacing: 6) {
                Text(title)
                    .font(.title3.weight(.bold))
                Text(message)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
            if let actionTitle, let action {
                Button(action: action) {
                    Label(actionTitle, systemImage: "plus")
                        .font(.headline)
                        .padding(.horizontal, BorelSpacing.xs)
                }
                .buttonStyle(.borderedProminent)
                .buttonBorderShape(.capsule)
                .controlSize(.large)
            }
        }
        .padding(BorelSpacing.xl)
        .frame(maxWidth: .infinity)
    }
}
