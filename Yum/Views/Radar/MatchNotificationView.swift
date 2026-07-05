//
//  MatchNotificationView.swift
//  Linken
//
//  Celebratory popup when users match
//

import SwiftUI

struct MatchNotificationView: View {
    let matchedUser: User
    let onChatNow: () -> Void
    let onKeepSwiping: () -> Void
    
    @State private var scale: CGFloat = 0.5
    @State private var opacity: Double = 0
    
    var body: some View {
        ZStack {
            // Background
            LinearGradient(
                gradient: Gradient(colors: [
                    Theme.Colors.secondary.opacity(0.9),
                    Theme.Colors.tertiary.opacity(0.9)
                ]),
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()
            
            VStack(spacing: 30) {
                Spacer()
                
                // "It's a Match!" text
                Text("It's a Match!")
                    .font(.system(size: 50, weight: .bold))
                    .foregroundColor(.white)
                    .scaleEffect(scale)
                    .opacity(opacity)
                
                // Hearts animation
                HStack(spacing: 20) {
                    Image(systemName: "heart.fill")
                        .font(.system(size: 40))
                        .foregroundColor(.white)
                        .scaleEffect(scale)
                    
                    Image(systemName: "heart.fill")
                        .font(.system(size: 50))
                        .foregroundColor(.white)
                        .scaleEffect(scale)
                    
                    Image(systemName: "heart.fill")
                        .font(.system(size: 40))
                        .foregroundColor(.white)
                        .scaleEffect(scale)
                }
                .opacity(opacity)
                
                // Matched user profile
                VStack(spacing: 15) {
                    // Profile photo
                    ZStack {
                        Circle()
                            .fill(Color.white)
                            .frame(width: 150, height: 150)
                        
                        if let imageURL = matchedUser.profileImageURL,
                           let url = URL(string: imageURL) {
                            AsyncImage(url: url) { phase in
                                switch phase {
                                case .success(let image):
                                    image
                                        .resizable()
                                        .scaledToFill()
                                        .frame(width: 140, height: 140)
                                        .clipShape(Circle())
                                case .empty:
                                    Text(String(matchedUser.nickname.prefix(1)))
                                        .font(.system(size: 60))
                                        .fontWeight(.bold)
                                        .foregroundColor(Theme.Colors.secondary)
                                case .failure:
                                    Text(String(matchedUser.nickname.prefix(1)))
                                        .font(.system(size: 60))
                                        .fontWeight(.bold)
                                        .foregroundColor(Theme.Colors.secondary)
                                @unknown default:
                                    Text(String(matchedUser.nickname.prefix(1)))
                                        .font(.system(size: 60))
                                        .fontWeight(.bold)
                                        .foregroundColor(Theme.Colors.secondary)
                                }
                            }
                        } else {
                            Text(String(matchedUser.nickname.prefix(1)))
                                .font(.system(size: 60))
                                .fontWeight(.bold)
                                .foregroundColor(Theme.Colors.secondary)
                        }
                    }
                    .scaleEffect(scale)
                    .opacity(opacity)
                    
                    // User info
                    VStack(spacing: 5) {
                        Text(matchedUser.nickname)
                            .font(.title)
                            .fontWeight(.bold)
                            .foregroundColor(.white)
                        
                        Text("\(matchedUser.age) • \(matchedUser.sex)")
                            .font(.title3)
                            .foregroundColor(.white.opacity(0.9))
                    }
                    .scaleEffect(scale)
                    .opacity(opacity)
                }
                
                Spacer()
                
                // Continue buttons
                Button(action: onChatNow) {
                    Text("Chat Now")
                        .font(.headline)
                        .foregroundColor(Theme.Colors.secondary)
                        .frame(maxWidth: .infinity)
                        .frame(height: 55)
                        .background(Color.white)
                        .cornerRadius(30)
                }
                .padding(.horizontal, 40)
                .scaleEffect(scale)
                .opacity(opacity)
                
                Button(action: onKeepSwiping) {
                    Text("Keep Swiping")
                        .font(.headline)
                        .foregroundColor(.white)
                }
                .opacity(opacity)
                .padding(.bottom, 40)
            }
        }
        .onAppear {
            withAnimation(.spring(response: 0.6, dampingFraction: 0.7)) {
                scale = 1.0
                opacity = 1.0
            }
        }
    }
}

#Preview {
    MatchNotificationView(
        matchedUser: User(
            id: "123",
            email: "test@example.com",
            firstName: "John",
            nickname: "Johnny",
            age: 28,
            sex: "Male"
        ),
        onChatNow: {},
        onKeepSwiping: {}
    )
}
