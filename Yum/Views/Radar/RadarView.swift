//
//  RadarView.swift
//  Linken
//
//  Main radar screen showing nearby users with chat integration
//

import SwiftUI

struct RadarView: View {
    @StateObject private var viewModel: RadarViewModel
    @StateObject private var matchService = MatchService()
    @ObservedObject var authService: AuthenticationService
    @State private var rotationAngle: Double = 0
    @State private var selectedUser: NearbyUser?
    @State private var showMatchNotification = false
    @State private var matchedUser: User?
    @State private var showingMatches = false
    @State private var selectedMatchForChat: Match?
    @State private var userPositions: [String: CGPoint] = [:]
    
    init(authService: AuthenticationService) {
        self.authService = authService
        _viewModel = StateObject(wrappedValue: RadarViewModel(authService: authService))
    }
    
    var body: some View {
        NavigationView {
            ZStack {
                // Background
                LinearGradient(
                    gradient: Gradient(colors: [
                        Color.pink.opacity(0.1),
                        Color.purple.opacity(0.1)
                    ]),
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .ignoresSafeArea()
                
                VStack(spacing: 20) {
                    // Header with user count
                    headerView
                    
                    // Radar display
                    ZStack {
                        // Radar background circles
                        radarBackgroundView
                        
                        // Scanning sweep animation
                        if viewModel.isScanning {
                            radarSweepView
                        }
                        
                        // Center dot (current user)
                        Circle()
                            .fill(Color.pink)
                            .frame(width: 20, height: 20)
                            .overlay(
                                Circle()
                                    .stroke(Color.white, lineWidth: 2)
                            )
                        
                        // Nearby users
                        ForEach(viewModel.displayUsers) { user in
                            userDotView(for: user)
                        }
                    }
                    .frame(width: 300, height: 300)
                    .onChange(of: viewModel.displayUsers) { _ in
                        updateUserPositions()
                    }
                    
                    // Stats
                    statsView
                    
                    Spacer()
                    
                    // Controls
                    controlsView
                }
                .padding()
            }
            .navigationTitle("Nearby")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button(action: {
                        showingMatches = true
                    }) {
                        HStack {
                            Image(systemName: "heart.fill")
                            Text("\(matchService.matches.count)")
                                .font(.caption)
                                .fontWeight(.bold)
                        }
                        .foregroundColor(.pink)
                    }
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: {
                        try? authService.signOut()
                    }) {
                        Image(systemName: "rectangle.portrait.and.arrow.right")
                    }
                }
            }
            .onAppear {
                viewModel.startRadar()
                // Start listening for matches
                if let userId = authService.currentUser?.id {
                    matchService.listenToMatches(userId: userId)
                }
                updateUserPositions()
            }
            .onDisappear {
                viewModel.stopRadar()
                matchService.stopListening()
            }
            .onChange(of: matchService.newMatch) { _, newMatch in
                if let match = newMatch,
                   let currentUserId = authService.currentUser?.id {
                    matchedUser = match.getOtherUser(currentUserId: currentUserId)
                    showMatchNotification = true
                    // Clear the newMatch after showing
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                        matchService.newMatch = nil
                    }
                }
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
            .fullScreenCover(isPresented: $showMatchNotification) {
                if let matchedUser = matchedUser,
                   let match = matchService.matches.first(where: { m in
                       m.getOtherUserId(currentUserId: authService.currentUser?.id ?? "") == matchedUser.id
                   }) {
                    MatchNotificationView(
                        matchedUser: matchedUser,
                        onChatNow: {
                            showMatchNotification = false
                            self.matchedUser = nil
                            // Small delay to let notification dismiss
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
            .sheet(isPresented: $showingMatches) {
                MatchesListView(
                    matches: matchService.matches,
                    currentUserId: authService.currentUser?.id ?? "",
                    onSelectMatch: { match in
                        selectedMatchForChat = match
                    }
                )
            }
            .sheet(item: $selectedMatchForChat) { match in
                NavigationView {
                    ChatView(match: match, currentUserId: authService.currentUser?.id ?? "")
                }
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
                        // Match notification will show via onChange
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
    
    // MARK: - View Components
    
    private var headerView: some View {
        VStack(spacing: 4) {
            Text("Linken")
                .font(.title)
                .fontWeight(.bold)
                .foregroundColor(.blue)
            
            Text("\(viewModel.nearbyCount) nearby")
                .font(.subheadline)
                .foregroundColor(.secondary)
        }
    }
    
    private var radarBackgroundView: some View {
        ZStack {
            // Outer circle
            Circle()
                .stroke(Color.gray.opacity(0.3), lineWidth: 1)
                .frame(width: 300, height: 300)
            
            // Middle circle
            Circle()
                .stroke(Color.gray.opacity(0.3), lineWidth: 1)
                .frame(width: 200, height: 200)
            
            // Inner circle
            Circle()
                .stroke(Color.gray.opacity(0.3), lineWidth: 1)
                .frame(width: 100, height: 100)
            
            // Cross lines
            Path { path in
                path.move(to: CGPoint(x: 0, y: 150))
                path.addLine(to: CGPoint(x: 300, y: 150))
                path.move(to: CGPoint(x: 150, y: 0))
                path.addLine(to: CGPoint(x: 150, y: 300))
            }
            .stroke(Color.gray.opacity(0.2), lineWidth: 1)
        }
    }
    
    private var radarSweepView: some View {
        ZStack {
            // Rotating sweep
            Path { path in
                path.move(to: CGPoint(x: 150, y: 150))
                path.addLine(to: CGPoint(x: 150, y: 0))
            }
            .stroke(
                LinearGradient(
                    gradient: Gradient(colors: [Color.blue.opacity(0.5), Color.clear]),
                    startPoint: .leading,
                    endPoint: .trailing
                ),
                style: StrokeStyle(lineWidth: 100, lineCap: .round)
            )
            .rotationEffect(.degrees(rotationAngle))
            .onAppear {
                withAnimation(.linear(duration: 2).repeatForever(autoreverses: false)) {
                    rotationAngle = 360
                }
            }
        }
        .frame(width: 300, height: 300)
        .clipShape(Circle())
        .opacity(0.3)
    }
    
    private func updateUserPositions() {
        userPositions = RadarPositioning.calculatePositions(
            for: viewModel.displayUsers,
            maxDisplayCount: 8
        )
    }
    
    private func userDotView(for nearbyUser: NearbyUser) -> some View {
        let position = userPositions[nearbyUser.id] ?? CGPoint(x: 150, y: 150)
        
        let x = position.x
        let y = position.y
        
        return Button(action: {
            selectedUser = nearbyUser
        }) {
            ZStack {
                Circle()
                    .fill(Color.white)
                    .frame(width: 36, height: 36)
                    .overlay(
                        Circle()
                            .stroke(Color.blue, lineWidth: 2)
                    )
                
                // Profile Photo or Initial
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
                                .frame(width: 32, height: 32)
                                .clipShape(Circle())
                        case .failure(_):
                            // Fallback to initial
                            Text(String(nearbyUser.user.nickname.prefix(1)))
                                .font(.caption)
                                .fontWeight(.bold)
                                .foregroundColor(.blue)
                        @unknown default:
                            Text(String(nearbyUser.user.nickname.prefix(1)))
                                .font(.caption)
                                .fontWeight(.bold)
                                .foregroundColor(.blue)
                        }
                    }
                } else {
                    // No photo URL - show initial
                    Text(String(nearbyUser.user.nickname.prefix(1)))
                        .font(.caption)
                        .fontWeight(.bold)
                        .foregroundColor(.blue)
                }
            }
        }
        .position(x: x, y: y)
    }
    
    private var statsView: some View {
        HStack(spacing: 20) {
            statItem(icon: "antenna.radiowaves.left.and.right", value: "\(viewModel.nearbyCount)", label: "Nearby")
            statItem(icon: "heart.fill", value: "\(matchService.matches.count)", label: "Matches")
            statItem(icon: "message.fill", value: "Chat", label: "Active")
        }
        .padding()
        .background(Color.white.opacity(0.8))
        .cornerRadius(15)
    }
    
    private func statItem(icon: String, value: String, label: String) -> some View {
        VStack(spacing: 4) {
            Image(systemName: icon)
                .foregroundColor(.pink)
            Text(value)
                .font(.title2)
                .fontWeight(.bold)
            Text(label)
                .font(.caption)
                .foregroundColor(.secondary)
        }
    }
    
    private var controlsView: some View {
        HStack(spacing: 20) {
            Button(action: viewModel.refresh) {
                Label("Refresh", systemImage: "arrow.clockwise")
                    .font(.headline)
                    .foregroundColor(.white)
                    .padding()
                    .frame(maxWidth: .infinity)
                    .background(Color.blue)
                    .cornerRadius(10)
            }
            
            Button(action: {
                if viewModel.isScanning {
                    viewModel.stopRadar()
                } else {
                    viewModel.startRadar()
                }
            }) {
                Label(
                    viewModel.isScanning ? "Stop" : "Start",
                    systemImage: viewModel.isScanning ? "stop.circle" : "play.circle"
                )
                .font(.headline)
                .foregroundColor(.white)
                .padding()
                .frame(maxWidth: .infinity)
                .background(viewModel.isScanning ? Color.red : Color.green)
                .cornerRadius(10)
            }
        }
        .padding(.horizontal)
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
            VStack(spacing: 20) {
                // Profile Image
                ZStack {
                    Circle()
                        .fill(Color.gray.opacity(0.3))
                        .frame(width: 150, height: 150)
                    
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
                                    .frame(width: 150, height: 150)
                                    .clipShape(Circle())
                            case .failure(_):
                                // Fallback to initial
                                Text(String(user.nickname.prefix(1)))
                                    .font(.system(size: 60))
                                    .fontWeight(.bold)
                                    .foregroundColor(.white)
                            @unknown default:
                                Text(String(user.nickname.prefix(1)))
                                    .font(.system(size: 60))
                                    .fontWeight(.bold)
                                    .foregroundColor(.white)
                            }
                        }
                    } else {
                        // No photo - show initial
                        Text(String(user.nickname.prefix(1)))
                            .font(.system(size: 60))
                            .fontWeight(.bold)
                            .foregroundColor(.white)
                    }
                }
                
                // User Info
                VStack(spacing: 8) {
                    Text(user.nickname)
                        .font(.title)
                        .fontWeight(.bold)
                    
                    Text("\(user.age) • \(user.sex)")
                        .font(.title3)
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                // Action Buttons
                HStack(spacing: 20) {
                    Button(action: onCancel) {
                        Image(systemName: "xmark")
                            .font(.title)
                            .foregroundColor(.white)
                            .frame(width: 70, height: 70)
                            .background(Color.red)
                            .clipShape(Circle())
                    }
                    
                    Button(action: onLike) {
                        Image(systemName: "heart.fill")
                            .font(.title)
                            .foregroundColor(.white)
                            .frame(width: 70, height: 70)
                            .background(Color.pink)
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

// MARK: - Matches List View

struct MatchesListView: View {
    let matches: [Match]
    let currentUserId: String
    let onSelectMatch: (Match) -> Void
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
        NavigationView {
            List {
                if matches.isEmpty {
                    ContentUnavailableView(
                        "No Matches Yet",
                        systemImage: "heart.slash",
                        description: Text("Start swiping to find matches!")
                    )
                } else {
                    ForEach(matches) { match in
                        if let otherUser = match.getOtherUser(currentUserId: currentUserId) {
                            Button(action: {
                                dismiss()
                                onSelectMatch(match)
                            }) {
                                HStack(spacing: 15) {
                                    // Profile Image
                                    ZStack {
                                        Circle()
                                            .fill(Color.gray.opacity(0.3))
                                            .frame(width: 60, height: 60)
                                        
                                        if let imageURL = otherUser.profileImageURL,
                                           let url = URL(string: imageURL) {
                                            AsyncImage(url: url) { phase in
                                                switch phase {
                                                case .success(let image):
                                                    image
                                                        .resizable()
                                                        .scaledToFill()
                                                        .frame(width: 60, height: 60)
                                                        .clipShape(Circle())
                                                default:
                                                    Text(String(otherUser.nickname.prefix(1)))
                                                        .font(.title2)
                                                        .fontWeight(.bold)
                                                        .foregroundColor(.white)
                                                }
                                            }
                                        } else {
                                            Text(String(otherUser.nickname.prefix(1)))
                                                .font(.title2)
                                                .fontWeight(.bold)
                                                .foregroundColor(.white)
                                        }
                                    }
                                    
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(otherUser.nickname)
                                            .font(.headline)
                                            .foregroundColor(.primary)
                                        Text("\(otherUser.age) • \(otherUser.sex)")
                                            .font(.subheadline)
                                            .foregroundColor(.secondary)
                                        Text("Matched \(match.matchedAt.formatted(date: .abbreviated, time: .omitted))")
                                            .font(.caption)
                                            .foregroundColor(.secondary)
                                    }
                                    
                                    Spacer()
                                    
                                    Image(systemName: "message.fill")
                                        .foregroundColor(.pink)
                                        .font(.title2)
                                }
                                .padding(.vertical, 8)
                            }
                            .buttonStyle(PlainButtonStyle())
                        }
                    }
                }
            }
            .navigationTitle("Matches")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
        }
    }
}

#Preview {
    RadarView(authService: AuthenticationService())
}
