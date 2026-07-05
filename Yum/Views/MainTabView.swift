//
//  MainTabView.swift
//  Linken
//
//  Root tab container: Radar, Matches, Chat. Owns shared match state
//  (match service, match-notification, chat sheet, profile sheet) so it can
//  be triggered from whichever tab is active.
//

import SwiftUI

struct MainTabView: View {
    @ObservedObject var authService: AuthenticationService
    @StateObject private var matchService = MatchService()

    @State private var selectedMatchForChat: Match?
    @State private var showMatchNotification = false
    @State private var matchedUser: User?
    @State private var showingProfile = false

    var body: some View {
        TabView {
            RadarView(
                authService: authService,
                matchService: matchService,
                selectedMatchForChat: $selectedMatchForChat,
                showMatchNotification: $showMatchNotification,
                matchedUser: $matchedUser,
                showingProfile: $showingProfile
            )
            .tabItem {
                Image(systemName: "dot.radiowaves.left.and.right")
                Text("Radar")
            }

            MatchesView(
                matchService: matchService,
                currentUserId: authService.currentUser?.id ?? "",
                selectedMatchForChat: $selectedMatchForChat,
                showingProfile: $showingProfile,
                authService: authService
            )
            .tabItem {
                Image(systemName: "heart.fill")
                Text("Matches")
            }

            ChatListView(
                matchService: matchService,
                currentUserId: authService.currentUser?.id ?? "",
                selectedMatchForChat: $selectedMatchForChat,
                showingProfile: $showingProfile,
                authService: authService
            )
            .tabItem {
                Image(systemName: "message.fill")
                Text("Chat")
            }
        }
        .tint(Theme.Colors.primary)
        .onAppear {
            if let userId = authService.currentUser?.id {
                matchService.listenToMatches(userId: userId)
            }
        }
        .onDisappear {
            matchService.stopListening()
        }
        .onChange(of: matchService.newMatch) { _, newMatch in
            if let match = newMatch,
               let currentUserId = authService.currentUser?.id {
                matchedUser = match.getOtherUser(currentUserId: currentUserId)
                showMatchNotification = true
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                    matchService.newMatch = nil
                }
            }
        }
        .fullScreenCover(isPresented: $showMatchNotification) {
            if let matchedUser,
               let match = matchService.matches.first(where: { m in
                   m.getOtherUserId(currentUserId: authService.currentUser?.id ?? "") == matchedUser.id
               }) {
                MatchNotificationView(
                    matchedUser: matchedUser,
                    onChatNow: {
                        showMatchNotification = false
                        self.matchedUser = nil
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                            selectedMatchForChat = match
                        }
                    },
                    onKeepSwiping: {
                        showMatchNotification = false
                        self.matchedUser = nil
                    }
                )
            }
        }
        .sheet(item: $selectedMatchForChat) { match in
            NavigationView {
                ChatView(match: match, currentUserId: authService.currentUser?.id ?? "")
            }
        }
        .sheet(isPresented: $showingProfile) {
            ProfileView(authService: authService)
        }
    }
}
