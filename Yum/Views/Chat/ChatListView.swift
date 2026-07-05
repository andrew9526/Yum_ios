//
//  ChatListView.swift
//  Linken
//
//  Chat tab - "New Matches" row + "Recent Chats" list with last-message
//  previews, unread badges, and read receipts.
//

import SwiftUI

struct ChatListView: View {
    @ObservedObject var matchService: MatchService
    let currentUserId: String
    @Binding var selectedMatchForChat: Match?
    @Binding var showingProfile: Bool
    @ObservedObject var authService: AuthenticationService
    @State private var showSignOutConfirm = false
    @State private var searchText = ""

    private var matches: [Match] { matchService.matches }

    private var recentMatches: [Match] {
        Array(matches.sorted { $0.matchedAt > $1.matchedAt }.prefix(5))
    }

    private var recentChats: [Match] {
        let sorted = matches.sorted {
            ($0.lastMessageAt ?? $0.matchedAt) > ($1.lastMessageAt ?? $1.matchedAt)
        }

        guard !searchText.isEmpty else { return sorted }

        return sorted.filter { match in
            let nickname = match.getOtherUser(currentUserId: currentUserId)?.nickname ?? ""
            return nickname.localizedCaseInsensitiveContains(searchText)
        }
    }

    var body: some View {
        NavigationView {
            Group {
                if matches.isEmpty {
                    ContentUnavailableView(
                        "No Conversations Yet",
                        systemImage: "message",
                        description: Text("Match with someone to start chatting!")
                    )
                    .tint(Theme.Colors.primary)
                } else {
                    ScrollView {
                        VStack(alignment: .leading, spacing: Theme.Spacing.lg) {
                            if !recentMatches.isEmpty {
                                newMatchesSection
                            }
                            recentChatsSection
                        }
                        .padding(.top, Theme.Spacing.marginMobile)
                        .padding(.horizontal, Theme.Spacing.marginMobile)
                    }
                    .background(Theme.Colors.background)
                }
            }
            .navigationTitle("")
            .navigationBarTitleDisplayMode(.inline)
            .searchable(text: $searchText, prompt: "Search conversations")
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

    private var recentChatsSection: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.md) {
            Text("Recent Chats")
                .font(Theme.Fonts.headlineSm())
                .foregroundColor(Theme.Colors.primary)

            VStack(spacing: Theme.Spacing.sm) {
                ForEach(recentChats) { match in
                    if let otherUser = match.getOtherUser(currentUserId: currentUserId) {
                        ChatRowView(
                            match: match,
                            otherUser: otherUser,
                            currentUserId: currentUserId
                        )
                        .onTapGesture {
                            selectedMatchForChat = match
                        }
                    }
                }
            }
        }
    }
}

// MARK: - Chat Row

private struct ChatRowView: View {
    let match: Match
    let otherUser: User
    let currentUserId: String

    @StateObject private var chatService = ChatService()
    @State private var lastMessage: Message?
    @State private var unreadCount: Int = 0

    private var isOnline: Bool {
        guard let lastSeen = otherUser.lastSeen else { return false }
        return Date().timeIntervalSince(lastSeen) < 120
    }

    var body: some View {
        HStack(spacing: Theme.Spacing.md) {
            ZStack {
                Circle()
                    .fill(Theme.Colors.surfaceContainerHigh)

                if let imageURL = otherUser.profileImageURL, let url = URL(string: imageURL) {
                    AsyncImage(url: url) { phase in
                        if case .success(let image) = phase {
                            image.resizable().scaledToFill()
                        }
                    }
                } else {
                    Text(String(otherUser.nickname.prefix(1)))
                        .font(Theme.Fonts.headlineSm())
                        .foregroundColor(Theme.Colors.onSurfaceVariant)
                }
            }
            .frame(width: 56, height: 56)
            .clipShape(Circle())
            .overlay(alignment: .bottomTrailing) {
                if isOnline {
                    Circle()
                        .fill(Color.green)
                        .frame(width: 14, height: 14)
                        .overlay(Circle().stroke(Color.white, lineWidth: 2))
                }
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(otherUser.nickname)
                    .font(Theme.Fonts.labelLg())
                    .foregroundColor(Theme.Colors.onSurface)

                HStack(spacing: 4) {
                    if let lastMessage, lastMessage.senderId == currentUserId {
                        Image(systemName: lastMessage.isRead ? "checkmark.circle.fill" : "checkmark")
                            .font(.system(size: 11))
                            .foregroundColor(Theme.Colors.outline)
                        Text("You: \(lastMessage.text)")
                            .font(Theme.Fonts.bodyMd())
                            .foregroundColor(Theme.Colors.onSurfaceVariant)
                            .lineLimit(1)
                    } else if let lastMessage {
                        Text(lastMessage.text)
                            .font(Theme.Fonts.bodyMd())
                            .foregroundColor(Theme.Colors.onSurfaceVariant)
                            .lineLimit(1)
                    } else {
                        Text("Say hi to \(otherUser.nickname)!")
                            .font(Theme.Fonts.bodyMd())
                            .foregroundColor(Theme.Colors.onSurfaceVariant)
                            .lineLimit(1)
                    }
                }
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 6) {
                if let lastMessage {
                    Text(lastMessage.formattedTime)
                        .font(Theme.Fonts.labelSm())
                        .foregroundColor(Theme.Colors.outline)
                }

                if unreadCount > 0 {
                    Text("\(unreadCount)")
                        .font(Theme.Fonts.labelSm())
                        .foregroundColor(.white)
                        .frame(minWidth: 20, minHeight: 20)
                        .background(Circle().fill(Theme.Colors.primary))
                }
            }
        }
        .padding(Theme.Spacing.md)
        .background(
            RoundedRectangle(cornerRadius: Theme.Radius.default, style: .continuous)
                .fill(Theme.Colors.surfaceContainerLow)
        )
        .task {
            lastMessage = await chatService.fetchLastMessage(chatRoomId: match.chatRoomId)
            unreadCount = await chatService.fetchUnreadCount(chatRoomId: match.chatRoomId, userId: currentUserId)
        }
    }
}
