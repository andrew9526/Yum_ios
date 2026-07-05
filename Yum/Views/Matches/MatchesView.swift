//
//  MatchesView.swift
//  Linken
//
//  Matches tab - "New Matches" horizontal row + "Your Matches" grid
//

import SwiftUI

struct MatchesView: View {
    @ObservedObject var matchService: MatchService
    let currentUserId: String
    @Binding var selectedMatchForChat: Match?
    @Binding var showingProfile: Bool
    @ObservedObject var authService: AuthenticationService
    @State private var showSignOutConfirm = false

    private var matches: [Match] { matchService.matches }

    private var recentMatches: [Match] {
        Array(matches.sorted { $0.matchedAt > $1.matchedAt }.prefix(5))
    }

    var body: some View {
        NavigationView {
            Group {
                if matches.isEmpty {
                    ContentUnavailableView(
                        "No Matches Yet",
                        systemImage: "heart.slash",
                        description: Text("Start swiping to find matches!")
                    )
                    .tint(Theme.Colors.primary)
                } else {
                    ScrollView {
                        VStack(alignment: .leading, spacing: Theme.Spacing.lg) {
                            newMatchesSection
                            yourMatchesSection
                        }
                        .padding(Theme.Spacing.marginMobile)
                    }
                    .background(Theme.Colors.background)
                }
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
        }
    }

    private var newMatchesSection: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.md) {
            HStack {
                Text("New Matches")
                    .font(Theme.Fonts.headlineSm())
                    .foregroundColor(Theme.Colors.primary)
                Spacer()
                Text("\(recentMatches.count) New")
                    .font(Theme.Fonts.labelLg())
                    .foregroundColor(Theme.Colors.secondary)
                    .padding(.horizontal, Theme.Spacing.sm)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(Theme.Colors.secondary.opacity(0.1)))
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: Theme.Spacing.md) {
                    ForEach(Array(recentMatches.enumerated()), id: \.element.id) { index, match in
                        if let otherUser = match.getOtherUser(currentUserId: currentUserId) {
                            NewMatchAvatarView(user: otherUser, index: index)
                        }
                    }
                }
            }
        }
    }

    private var yourMatchesSection: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.md) {
            Text("Your Matches")
                .font(Theme.Fonts.headlineSm())
                .foregroundColor(Theme.Colors.primary)

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: Theme.Spacing.md) {
                ForEach(matches) { match in
                    if let otherUser = match.getOtherUser(currentUserId: currentUserId) {
                        matchCardView(match: match, user: otherUser)
                    }
                }
            }
        }
    }

    private func matchCardView(match: Match, user: User) -> some View {
        Button {
            selectedMatchForChat = match
        } label: {
            ZStack(alignment: .bottom) {
                Rectangle()
                    .fill(Theme.Colors.surfaceContainerHigh)

                if let imageURL = user.profileImageURL, let url = URL(string: imageURL) {
                    AsyncImage(url: url) { phase in
                        if case .success(let image) = phase {
                            image.resizable().scaledToFill()
                        }
                    }
                } else {
                    Text(String(user.nickname.prefix(1)))
                        .font(.system(size: 48, weight: .bold))
                        .foregroundColor(Theme.Colors.onSurfaceVariant)
                }

                LinearGradient(
                    colors: [.clear, .black.opacity(0.6), .black.opacity(0.8)],
                    startPoint: .center,
                    endPoint: .bottom
                )

                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("\(user.nickname), \(user.age)")
                            .font(Theme.Fonts.headlineSm())
                            .foregroundColor(.white)
                        Text("Matched \(match.matchedAt.formatted(date: .abbreviated, time: .omitted))")
                            .font(Theme.Fonts.labelSm())
                            .foregroundColor(.white.opacity(0.8))
                    }
                    Spacer()
                    Image(systemName: "message.fill")
                        .foregroundColor(.white)
                        .padding(10)
                        .background(Circle().fill(Theme.Colors.primary))
                }
                .padding(Theme.Spacing.md)
            }
            .frame(height: 320)
            .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.default, style: .continuous))
        }
        .buttonStyle(PlainButtonStyle())
    }
}
