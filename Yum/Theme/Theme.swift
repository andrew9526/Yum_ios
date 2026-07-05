//
//  Theme.swift
//  Linken
//
//  Design system tokens (colors, typography, spacing, radius) derived from
//  the Linken Stitch design export, plus shared visual components used
//  across Login, Radar, and Matches.
//

import SwiftUI

extension Color {
    init(hex: String) {
        var hexString = hex.trimmingCharacters(in: .whitespacesAndNewlines)
        hexString = hexString.replacingOccurrences(of: "#", with: "")

        var rgb: UInt64 = 0
        Scanner(string: hexString).scanHexInt64(&rgb)

        let r = Double((rgb & 0xFF0000) >> 16) / 255.0
        let g = Double((rgb & 0x00FF00) >> 8) / 255.0
        let b = Double(rgb & 0x0000FF) / 255.0

        self.init(red: r, green: g, blue: b)
    }
}

enum Theme {

    // MARK: - Colors
    // Namespaced under Theme.Colors (rather than extending Color directly)
    // to avoid colliding with SwiftUI's own Color.primary / Color.secondary.
    enum Colors {
        static let primary = Color(hex: "0058BC")
        static let primaryContainer = Color(hex: "0070EB")
        static let primaryFixedDim = Color(hex: "ADC6FF") // reserved for future dark mode

        static let onPrimary = Color(hex: "FFFFFF")

        static let secondary = Color(hex: "BA0034")
        static let secondaryContainer = Color(hex: "E51245")
        static let onSecondary = Color(hex: "FFFFFF")

        static let tertiary = Color(hex: "4C4ACA")
        static let tertiaryContainer = Color(hex: "6664E4")

        static let background = Color(hex: "FAF9FE")
        static let surface = Color(hex: "FAF9FE")
        static let surfaceBright = Color(hex: "FAF9FE")
        static let surfaceDim = Color(hex: "DAD9DF")
        static let surfaceContainerLowest = Color(hex: "FFFFFF")
        static let surfaceContainerLow = Color(hex: "F4F3F8")
        static let surfaceContainer = Color(hex: "EEEDF3")
        static let surfaceContainerHigh = Color(hex: "E9E7ED")
        static let surfaceContainerHighest = Color(hex: "E3E2E7")

        static let onSurface = Color(hex: "1A1B1F")
        static let onSurfaceVariant = Color(hex: "414755")
        static let onBackground = Color(hex: "1A1B1F")

        static let outline = Color(hex: "717786")
        static let outlineVariant = Color(hex: "C1C6D7")

        static let error = Color(hex: "BA1A1A")
        static let onError = Color(hex: "FFFFFF")
        static let errorContainer = Color(hex: "FFDAD6")
        static let onErrorContainer = Color(hex: "93000A")
    }

    // MARK: - Typography
    // Plus Jakarta Sans isn't bundled in this project, so `.rounded` system
    // font design is used as a close geometric-sans stand-in. If real
    // Plus Jakarta Sans font files are added later (Yum/Resources/Fonts/ +
    // Info.plist UIAppFonts), swap these for Font.custom("PlusJakartaSans-...").
    enum Fonts {
        static func displayLg() -> Font { .system(size: 40, weight: .heavy, design: .rounded) }
        static func headlineLgMobile() -> Font { .system(size: 28, weight: .bold, design: .rounded) }
        static func headlineMd() -> Font { .system(size: 24, weight: .bold, design: .rounded) }
        static func headlineSm() -> Font { .system(size: 20, weight: .semibold, design: .rounded) }
        static func bodyLg() -> Font { .system(size: 18, weight: .medium, design: .rounded) }
        static func bodyMd() -> Font { .system(size: 16, weight: .regular, design: .rounded) }
        static func labelLg() -> Font { .system(size: 14, weight: .semibold, design: .rounded) }
        static func labelSm() -> Font { .system(size: 12, weight: .medium, design: .rounded) }
    }

    // MARK: - Spacing
    enum Spacing {
        static let xs: CGFloat = 4
        static let sm: CGFloat = 8
        static let md: CGFloat = 16
        static let lg: CGFloat = 24
        static let xl: CGFloat = 32
        static let gutter: CGFloat = 16
        static let marginMobile: CGFloat = 20
    }

    // MARK: - Radius
    enum Radius {
        static let `default`: CGFloat = 16
        static let lg: CGFloat = 32
        static let xl: CGFloat = 48
    }
}

// MARK: - Glass Card

private struct GlassCardModifier: ViewModifier {
    func body(content: Content) -> some View {
        content
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: Theme.Radius.lg, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: Theme.Radius.lg, style: .continuous)
                    .stroke(Color.white.opacity(0.4), lineWidth: 1)
            )
    }
}

extension View {
    func glassCard() -> some View {
        modifier(GlassCardModifier())
    }
}

// MARK: - Pulsing Rings

/// Decorative concentric rings that expand and fade, looping forever with a
/// stagger between each ring. Used as a background accent on Login (always
/// animating) and Radar (tied to the scanning state).
struct PulsingRingsView: View {
    var color: Color = Theme.Colors.primary
    var ringCount: Int = 3
    var baseDiameter: CGFloat = 40
    var maxDiameter: CGFloat = 420
    var duration: Double = 3.9
    var staggerDelay: Double = 1.3

    @State private var animate = false

    var body: some View {
        ZStack {
            ForEach(0..<ringCount, id: \.self) { index in
                Circle()
                    .stroke(color.opacity(0.1), lineWidth: 2)
                    .frame(
                        width: animate ? maxDiameter : baseDiameter,
                        height: animate ? maxDiameter : baseDiameter
                    )
                    .opacity(animate ? 0 : 1)
                    .animation(
                        .easeOut(duration: duration)
                        .repeatForever(autoreverses: false)
                        .delay(Double(index) * staggerDelay),
                        value: animate
                    )
            }
        }
        .onAppear { animate = true }
    }
}

// MARK: - Shared Top Bar

/// Small circular avatar for the current user, used in the trailing slot of
/// the shared Linken top bar across Radar, Matches, and Chat tabs.
struct CurrentUserAvatarView: View {
    var imageURL: String?

    var body: some View {
        ZStack {
            Circle()
                .fill(Theme.Colors.surfaceContainerHighest)

            if let imageURL, let url = URL(string: imageURL) {
                AsyncImage(url: url) { phase in
                    if case .success(let image) = phase {
                        image
                            .resizable()
                            .scaledToFill()
                    }
                }
            }
        }
        .frame(width: 36, height: 36)
        .clipShape(Circle())
        .overlay(
            Circle().stroke(Theme.Colors.primaryContainer.opacity(0.4), lineWidth: 2)
        )
    }
}

/// Shared top bar applied identically across Radar, Matches, and Chat tabs:
/// leading menu icon (sign-out), centered wordmark, trailing profile avatar.
@ToolbarContentBuilder
func linkenToolbar(
    currentUser: User?,
    onMenuTap: @escaping () -> Void,
    onAvatarTap: @escaping () -> Void
) -> some ToolbarContent {
    ToolbarItem(placement: .navigationBarLeading) {
        Button(action: onMenuTap) {
            Image(systemName: "line.3.horizontal")
                .foregroundColor(Theme.Colors.primary)
        }
    }

    ToolbarItem(placement: .principal) {
        Text("Linken")
            .font(Theme.Fonts.headlineSm())
            .foregroundColor(Theme.Colors.primary)
    }

    ToolbarItem(placement: .navigationBarTrailing) {
        Button(action: onAvatarTap) {
            CurrentUserAvatarView(imageURL: currentUser?.profileImageURL)
        }
    }
}
