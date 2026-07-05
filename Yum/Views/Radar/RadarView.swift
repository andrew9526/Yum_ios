//
//  RadarView.swift
//  Linken
//
//  Main radar screen showing nearby users with chat integration
//

import SwiftUI

struct RadarView: View {
    @StateObject private var viewModel: RadarViewModel
    @ObservedObject var matchService: MatchService
    @ObservedObject var authService: AuthenticationService
    @Binding var selectedMatchForChat: Match?
    @Binding var showMatchNotification: Bool
    @Binding var matchedUser: User?
    @Binding var showingProfile: Bool

    @State private var selectedUser: NearbyUser?
    @State private var userPositions: [String: CGPoint] = [:]
    @State private var showSignOutConfirm = false

    init(
        authService: AuthenticationService,
        matchService: MatchService,
        selectedMatchForChat: Binding<Match?>,
        showMatchNotification: Binding<Bool>,
        matchedUser: Binding<User?>,
        showingProfile: Binding<Bool>
    ) {
        self.authService = authService
        self.matchService = matchService
        self._selectedMatchForChat = selectedMatchForChat
        self._showMatchNotification = showMatchNotification
        self._matchedUser = matchedUser
        self._showingProfile = showingProfile
        _viewModel = StateObject(wrappedValue: RadarViewModel(authService: authService))
    }

    var body: some View {
        NavigationView {
            ZStack {
                Theme.Colors.surfaceBright
                    .ignoresSafeArea()

                VStack(spacing: Theme.Spacing.lg) {
                    // Radar canvas
                    ZStack {
                        RadialGradient(
                            colors: [Theme.Colors.primary.opacity(0.08), Theme.Colors.surfaceBright],
                            center: .center,
                            startRadius: 0,
                            endRadius: 150
                        )
                        .frame(width: 340, height: 340)

                        radarBackgroundView

                        if viewModel.isScanning {
                            radarPulseRingsView
                        }

                        centralUserAvatarView

                        ForEach(viewModel.displayUsers) { user in
                            userDotView(for: user)
                        }
                    }
                    .frame(width: 300, height: 300)
                    .onChange(of: viewModel.displayUsers) { _, _ in
                        updateUserPositions()
                    }

                    VStack(spacing: 4) {
                        Text("Nearby: \(viewModel.nearbyCount)")
                            .font(Theme.Fonts.headlineSm())
                            .foregroundColor(Theme.Colors.onSurface)

                        Text(viewModel.isScanning ? "Scanning for new connections..." : "Radar paused")
                            .font(Theme.Fonts.bodyMd())
                            .foregroundColor(Theme.Colors.onSurfaceVariant)
                    }

                    Spacer()

                    bottomControlsView
                }
                .padding()
            }
            .navigationTitle("")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                linkenToolbar(
                    currentUser: authService.currentUser,
                    onMenuTap: { showSignOutConfirm = true },
                    onAvatarTap: { showingProfile = true }
                )
            }
            .confirmationDialog("Account", isPresented: $showSignOutConfirm) {
                Button("Sign Out", role: .destructive) {
                    try? authService.signOut()
                }
                Button("Cancel", role: .cancel) {}
            }
            .onAppear {
                viewModel.startRadar()
                updateUserPositions()
            }
            .onDisappear {
                viewModel.stopRadar()
            }
            .sheet(item: $selectedUser) { user in
                UserDetailView(
                    user: user.user,
                    matchService: matchService,
                    currentUserId: authService.currentUser?.id ?? "",
                    onLike: {
                        handleLike(user: user.user)
                    },
                    onCancel: {
                        selectedUser = nil
                    }
                )
            }
        }
    }

    // MARK: - Handle Like

    private func handleLike(user: User) {
        guard let currentUserId = authService.currentUser?.id,
              let toUserId = user.id else {
            return
        }

        Task {
            do {
                let isMatch = try await matchService.likeUser(fromUserId: currentUserId, toUserId: toUserId)

                await MainActor.run {
                    selectedUser = nil

                    if isMatch {
                        // Match notification will show via MainTabView's onChange(of: matchService.newMatch)
                        print("🎉 It's a match!")
                    } else {
                        print("👍 Like sent")
                    }
                }
            } catch {
                print("❌ Error liking user: \(error.localizedDescription)")
            }
        }
    }

    // MARK: - Radar Canvas Components

    private var radarBackgroundView: some View {
        ZStack {
            Circle()
                .stroke(Theme.Colors.outlineVariant.opacity(0.4), lineWidth: 1)
                .frame(width: 300, height: 300)

            Circle()
                .stroke(Theme.Colors.outlineVariant.opacity(0.4), lineWidth: 1)
                .frame(width: 200, height: 200)

            Circle()
                .stroke(Theme.Colors.outlineVariant.opacity(0.4), lineWidth: 1)
                .frame(width: 100, height: 100)

            Path { path in
                path.move(to: CGPoint(x: 0, y: 150))
                path.addLine(to: CGPoint(x: 300, y: 150))
                path.move(to: CGPoint(x: 150, y: 0))
                path.addLine(to: CGPoint(x: 150, y: 300))
            }
            .stroke(Theme.Colors.outlineVariant.opacity(0.25), lineWidth: 1)
        }
    }

    private var radarPulseRingsView: some View {
        TimelineView(.animation) { context in
            let elapsed = context.date.timeIntervalSinceReferenceDate
            ZStack {
                ForEach(0..<3, id: \.self) { index in
                    let duration = 2.5
                    let delay = Double(index) * 0.8
                    let phase = ((elapsed - delay).truncatingRemainder(dividingBy: duration) + duration).truncatingRemainder(dividingBy: duration)
                    let progress = phase / duration
                    Circle()
                        .stroke(Theme.Colors.primary.opacity(0.25 * (1 - progress)), lineWidth: 2)
                        .frame(width: 40 + (260 * progress), height: 40 + (260 * progress))
                }
            }
        }
        .frame(width: 300, height: 300)
        .allowsHitTesting(false)
    }

    private var centralUserAvatarView: some View {
        ZStack {
            Circle()
                .fill(Theme.Colors.surfaceContainerHigh)
                .frame(width: 128, height: 128)

            if let imageURL = authService.currentUser?.profileImageURL,
               let url = URL(string: imageURL) {
                AsyncImage(url: url) { phase in
                    switch phase {
                    case .success(let image):
                        image
                            .resizable()
                            .scaledToFill()
                    default:
                        initialsView
                    }
                }
            } else {
                initialsView
            }
        }
        .frame(width: 128, height: 128)
        .clipShape(Circle())
        .overlay(
            Circle().stroke(Color.white, lineWidth: 4)
        )
        .overlay(
            Circle()
                .stroke(Theme.Colors.secondary.opacity(viewModel.isScanning ? 0.3 : 0), lineWidth: 6)
                .scaleEffect(1.15)
        )
        .shadow(color: Theme.Colors.primary.opacity(0.2), radius: 16, y: 6)
        .overlay(alignment: .bottomTrailing) {
            if viewModel.isScanning {
                Text("LIVE")
                    .font(Theme.Fonts.labelSm())
                    .foregroundColor(.white)
                    .padding(.horizontal, Theme.Spacing.sm)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(Theme.Colors.secondary))
                    .offset(x: 4, y: -4)
            }
        }
        .onTapGesture {
            viewModel.refresh()
        }
    }

    private var initialsView: some View {
        Text(String(authService.currentUser?.nickname.prefix(1) ?? "?"))
            .font(.system(size: 40, weight: .bold))
            .foregroundColor(Theme.Colors.onSurfaceVariant)
    }

    private func updateUserPositions() {
        userPositions = RadarPositioning.calculatePositions(
            for: viewModel.displayUsers,
            maxDisplayCount: 8
        )
    }

    private func userDotView(for nearbyUser: NearbyUser) -> some View {
        let position = userPositions[nearbyUser.id] ?? CGPoint(x: 150, y: 150)
        let phaseSeed = Double(abs(nearbyUser.id.hashValue % 1000)) / 1000.0 * .pi * 2

        return TimelineView(.animation) { context in
            let elapsed = context.date.timeIntervalSinceReferenceDate
            let bob = CGFloat(sin(elapsed * 1.5 + phaseSeed)) * 3

            Button(action: {
                selectedUser = nearbyUser
            }) {
                ZStack {
                    Circle()
                        .fill(Color.white)
                        .frame(width: 40, height: 40)
                        .overlay(
                            Circle()
                                .stroke(Theme.Colors.primary, lineWidth: 2)
                        )

                    if let imageURL = nearbyUser.user.profileImageURL,
                       let url = URL(string: imageURL) {
                        AsyncImage(url: url) { phase in
                            switch phase {
                            case .empty:
                                ProgressView()
                                    .scaleEffect(0.5)
                            case .success(let image):
                                image
                                    .resizable()
                                    .scaledToFill()
                                    .frame(width: 36, height: 36)
                                    .clipShape(Circle())
                            case .failure:
                                Text(String(nearbyUser.user.nickname.prefix(1)))
                                    .font(.caption)
                                    .fontWeight(.bold)
                                    .foregroundColor(Theme.Colors.primary)
                            @unknown default:
                                Text(String(nearbyUser.user.nickname.prefix(1)))
                                    .font(.caption)
                                    .fontWeight(.bold)
                                    .foregroundColor(Theme.Colors.primary)
                            }
                        }
                    } else {
                        Text(String(nearbyUser.user.nickname.prefix(1)))
                            .font(.caption)
                            .fontWeight(.bold)
                            .foregroundColor(Theme.Colors.primary)
                    }
                }
            }
            .position(x: position.x, y: position.y + bob)
        }
    }

    // MARK: - Bottom Controls

    private var bottomControlsView: some View {
        VStack(spacing: Theme.Spacing.md) {
            HStack(spacing: Theme.Spacing.md) {
                Image(systemName: "antenna.radiowaves.left.and.right")
                    .font(.system(size: 24))
                    .foregroundColor(Theme.Colors.primary)

                VStack(alignment: .leading, spacing: 2) {
                    Text(viewModel.isScanning ? "Radar Active" : "Radar Paused")
                        .font(Theme.Fonts.labelLg())
                        .foregroundColor(Theme.Colors.onSurface)
                    Text("Visible to users nearby")
                        .font(Theme.Fonts.labelSm())
                        .foregroundColor(Theme.Colors.onSurfaceVariant)
                }

                Spacer()

                Toggle("", isOn: radarToggleBinding)
                    .toggleStyle(SwitchToggleStyle(tint: Theme.Colors.primary))
                    .labelsHidden()
            }
            .padding(Theme.Spacing.md)
            .background(
                RoundedRectangle(cornerRadius: Theme.Radius.default, style: .continuous)
                    .fill(Theme.Colors.surfaceContainerLow.opacity(0.9))
            )

            Button {
                viewModel.refresh()
            } label: {
                Label("Refresh", systemImage: "arrow.clockwise")
                    .font(Theme.Fonts.labelLg())
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 56)
                    .background(Capsule().fill(Theme.Colors.primary))
                    .shadow(color: Theme.Colors.primary.opacity(0.2), radius: 10, y: 4)
            }
        }
    }

    private var radarToggleBinding: Binding<Bool> {
        Binding(
            get: { viewModel.isScanning },
            set: { newValue in
                if newValue {
                    viewModel.startRadar()
                } else {
                    viewModel.stopRadar()
                }
            }
        )
    }
}

// MARK: - User Detail View

struct UserDetailView: View {
    let user: User
    let matchService: MatchService
    let currentUserId: String
    let onLike: () -> Void
    let onCancel: () -> Void

    var body: some View {
        NavigationView {
            VStack(spacing: Theme.Spacing.lg) {
                // Profile Image
                ZStack {
                    Circle()
                        .fill(Theme.Colors.surfaceContainerHigh)
                        .frame(width: 180, height: 180)

                    if let imageURL = user.profileImageURL,
                       let url = URL(string: imageURL) {
                        AsyncImage(url: url) { phase in
                            switch phase {
                            case .empty:
                                ProgressView()
                            case .success(let image):
                                image
                                    .resizable()
                                    .scaledToFill()
                                    .frame(width: 180, height: 180)
                                    .clipShape(Circle())
                            case .failure:
                                Text(String(user.nickname.prefix(1)))
                                    .font(.system(size: 60))
                                    .fontWeight(.bold)
                                    .foregroundColor(Theme.Colors.onSurfaceVariant)
                            @unknown default:
                                Text(String(user.nickname.prefix(1)))
                                    .font(.system(size: 60))
                                    .fontWeight(.bold)
                                    .foregroundColor(Theme.Colors.onSurfaceVariant)
                            }
                        }
                    } else {
                        Text(String(user.nickname.prefix(1)))
                            .font(.system(size: 60))
                            .fontWeight(.bold)
                            .foregroundColor(Theme.Colors.onSurfaceVariant)
                    }
                }

                // User Info
                VStack(spacing: Theme.Spacing.sm) {
                    Text(user.nickname)
                        .font(Theme.Fonts.headlineMd())
                        .foregroundColor(Theme.Colors.onSurface)

                    Text("\(user.age) • \(user.sex)")
                        .font(Theme.Fonts.bodyLg())
                        .foregroundColor(Theme.Colors.onSurfaceVariant)

                    if let bio = user.bio, !bio.isEmpty {
                        Text(bio)
                            .font(Theme.Fonts.bodyMd())
                            .foregroundColor(Theme.Colors.onSurfaceVariant)
                            .multilineTextAlignment(.center)
                            .padding(.top, Theme.Spacing.xs)
                            .padding(.horizontal, Theme.Spacing.lg)
                    }
                }

                Spacer()

                // Action Buttons
                HStack(spacing: Theme.Spacing.lg) {
                    Button(action: onCancel) {
                        Image(systemName: "xmark")
                            .font(.title)
                            .foregroundColor(.white)
                            .frame(width: 70, height: 70)
                            .background(Theme.Colors.error)
                            .clipShape(Circle())
                    }

                    Button(action: onLike) {
                        Image(systemName: "heart.fill")
                            .font(.title)
                            .foregroundColor(.white)
                            .frame(width: 70, height: 70)
                            .background(Theme.Colors.secondary)
                            .clipShape(Circle())
                    }
                }
                .padding(.bottom, 40)
            }
            .padding()
            .navigationTitle("Profile")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}
