//
//  LoginView.swift
//  Linken
//
//  Login screen with Google Sign-In (Apple + phone shown as coming soon)
//

import SwiftUI

struct LoginView: View {
    @StateObject private var authService = AuthenticationService()
    @State private var isLoading = false
    @State private var errorMessage: String?
    @State private var comingSoonMessage: String?
    @State private var floatOffset: CGFloat = 0

    var body: some View {
        ZStack {
            Theme.Colors.background
                .ignoresSafeArea()

            PulsingRingsView()
                .allowsHitTesting(false)

            VStack(spacing: Theme.Spacing.xl) {
                Spacer()

                // Logo + Wordmark
                VStack(spacing: Theme.Spacing.md) {
                    RoundedRectangle(cornerRadius: Theme.Radius.default, style: .continuous)
                        .fill(Theme.Colors.primary)
                        .frame(width: 80, height: 80)
                        .overlay(
                            Image(systemName: "network")
                                .font(.system(size: 36, weight: .semibold))
                                .foregroundColor(.white)
                        )
                        .shadow(color: Theme.Colors.primary.opacity(0.3), radius: 12, y: 6)

                    Text("Linken")
                        .font(Theme.Fonts.displayLg())
                        .tracking(-0.8)
                        .foregroundColor(Theme.Colors.primary)
                }

                // Welcome Card
                VStack(spacing: Theme.Spacing.md) {
                    Text("Spark new connections")
                        .font(Theme.Fonts.headlineLgMobile())
                        .foregroundColor(Theme.Colors.onSurface)
                        .multilineTextAlignment(.center)

                    Text("Discover the professional spark in your immediate vicinity.")
                        .font(Theme.Fonts.bodyMd())
                        .foregroundColor(Theme.Colors.onSurfaceVariant.opacity(0.8))
                        .multilineTextAlignment(.center)

                    VStack(spacing: Theme.Spacing.md) {
                        appleButton
                        googleButton
                    }
                    .padding(.top, Theme.Spacing.sm)

                    dividerRow

                    Button {
                        comingSoonMessage = "Phone sign-in coming soon!"
                    } label: {
                        Text("Use Phone Number")
                            .font(Theme.Fonts.labelLg())
                            .foregroundColor(Theme.Colors.primary)
                    }
                }
                .padding(Theme.Spacing.xl)
                .glassCard()
                .padding(.horizontal, Theme.Spacing.marginMobile)

                // Inline messages
                if let error = errorMessage {
                    inlineMessage(text: error, background: Theme.Colors.errorContainer, foreground: Theme.Colors.onErrorContainer)
                } else if let message = comingSoonMessage {
                    inlineMessage(text: message, background: Theme.Colors.surfaceContainer, foreground: Theme.Colors.onSurfaceVariant)
                }

                bleIndicator

                Spacer()

                Text("Privacy Policy • Terms of Service • Help Center")
                    .font(Theme.Fonts.labelSm())
                    .foregroundColor(Theme.Colors.outline)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, Theme.Spacing.marginMobile)
                    .padding(.bottom, Theme.Spacing.marginMobile)
            }

            // Loading Overlay
            if isLoading {
                Color.black.opacity(0.3)
                    .ignoresSafeArea()
                ProgressView()
                    .scaleEffect(1.5)
                    .progressViewStyle(CircularProgressViewStyle(tint: Theme.Colors.primary))
            }
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 2).repeatForever(autoreverses: true)) {
                floatOffset = -4
            }
        }
        .fullScreenCover(item: $authService.currentUser) { user in
            if user.isProfileComplete {
                // Navigate to main tab bar (Radar / Matches / Chat)
                MainTabView(authService: authService)
            } else {
                // Navigate to profile setup
                ProfileSetupView(authService: authService)
            }
        }
    }

    // MARK: - Buttons

    private var appleButton: some View {
        Button {
            comingSoonMessage = "More sign-in options coming soon!"
        } label: {
            HStack(spacing: Theme.Spacing.sm) {
                Image(systemName: "apple.logo")
                Text("Continue with Apple")
                    .font(Theme.Fonts.labelLg())
            }
            .frame(maxWidth: .infinity)
            .frame(height: 50)
            .foregroundColor(.white)
            .background(Capsule().fill(Theme.Colors.onSurface))
            .shadow(color: Theme.Colors.onSurface.opacity(0.15), radius: 8, y: 4)
        }
    }

    private var googleButton: some View {
        Button(action: handleGoogleSignIn) {
            HStack(spacing: Theme.Spacing.sm) {
                Image(systemName: "g.circle.fill")
                Text("Continue with Google")
                    .font(Theme.Fonts.labelLg())
            }
            .frame(maxWidth: .infinity)
            .frame(height: 50)
            .foregroundColor(Theme.Colors.onSurface)
            .background(Capsule().fill(Theme.Colors.surfaceContainerHighest))
            .overlay(
                Capsule().stroke(Theme.Colors.outlineVariant.opacity(0.3), lineWidth: 1)
            )
        }
        .disabled(isLoading)
    }

    private var dividerRow: some View {
        HStack(spacing: Theme.Spacing.md) {
            Rectangle().fill(Theme.Colors.outlineVariant.opacity(0.3)).frame(height: 1)
            Text("or")
                .font(Theme.Fonts.labelSm())
                .textCase(.uppercase)
                .tracking(0.8)
                .foregroundColor(Theme.Colors.outline)
            Rectangle().fill(Theme.Colors.outlineVariant.opacity(0.3)).frame(height: 1)
        }
    }

    private var bleIndicator: some View {
        HStack(spacing: 6) {
            Image(systemName: "wave.3.right")
                .font(.system(size: 14))
                .foregroundColor(Theme.Colors.primary)
            Text("Kinetic discovery active • Privacy protected")
                .font(Theme.Fonts.labelSm())
                .foregroundColor(Theme.Colors.onSurfaceVariant)
        }
        .padding(.horizontal, Theme.Spacing.md)
        .padding(.vertical, Theme.Spacing.xs)
        .background(
            Capsule().fill(Theme.Colors.primary.opacity(0.05))
        )
        .overlay(
            Capsule().stroke(Theme.Colors.primary.opacity(0.1), lineWidth: 1)
        )
        .offset(y: floatOffset)
    }

    private func inlineMessage(text: String, background: Color, foreground: Color) -> some View {
        Text(text)
            .font(Theme.Fonts.labelSm())
            .foregroundColor(foreground)
            .padding()
            .background(background)
            .cornerRadius(8)
            .padding(.horizontal, Theme.Spacing.marginMobile)
    }

    // MARK: - Handle Google Sign-In
    private func handleGoogleSignIn() {
        isLoading = true
        errorMessage = nil
        comingSoonMessage = nil

        Task {
            do {
                try await authService.signInWithGoogle()
            } catch {
                await MainActor.run {
                    errorMessage = error.localizedDescription
                    isLoading = false
                }
            }
        }
    }
}

#Preview {
    LoginView()
}
