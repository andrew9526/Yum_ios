//
//  LoginView.swift
//  Yum
//
//  Login screen with Google Sign-In only
//

import SwiftUI

struct LoginView: View {
    @StateObject private var authService = AuthenticationService()
    @State private var isLoading = false
    @State private var errorMessage: String?
    
    var body: some View {
        ZStack {
            // Background gradient
            LinearGradient(
                gradient: Gradient(colors: [Color.pink.opacity(0.3), Color.orange.opacity(0.3)]),
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()
            
            VStack(spacing: 30) {
                Spacer()
                
                // App Logo and Title
                VStack(spacing: 10) {
                    Image(systemName: "heart.circle.fill")
                        .resizable()
                        .frame(width: 100, height: 100)
                        .foregroundColor(.pink)
                    
                    Text("Yum!")
                        .font(.system(size: 48, weight: .bold))
                        .foregroundColor(.pink)
                    
                    Text("Find your match nearby")
                        .font(.headline)
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                // Google Sign-In Button
                VStack(spacing: 16) {
                    Button(action: handleGoogleSignIn) {
                        HStack {
                            Image(systemName: "g.circle.fill")
                                .resizable()
                                .frame(width: 24, height: 24)
                            Text("Continue with Google")
                                .font(.headline)
                        }
                        .frame(maxWidth: .infinity)
                        .frame(height: 50)
                        .background(Color.white)
                        .foregroundColor(.black)
                        .cornerRadius(10)
                        .shadow(radius: 2)
                    }
                    .disabled(isLoading)
                    
                    // Coming Soon: Apple Sign-In
                    Text("More sign-in options coming soon!")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                .padding(.horizontal, 32)
                
                // Error Message
                if let error = errorMessage {
                    Text(error)
                        .font(.caption)
                        .foregroundColor(.red)
                        .padding()
                        .background(Color.white.opacity(0.9))
                        .cornerRadius(8)
                        .padding(.horizontal, 32)
                }
                
                Spacer()
                
                // Terms and Privacy
                Text("By continuing, you agree to our Terms and Privacy Policy")
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)
                    .padding(.bottom, 20)
            }
            
            // Loading Overlay
            if isLoading {
                Color.black.opacity(0.3)
                    .ignoresSafeArea()
                ProgressView()
                    .scaleEffect(1.5)
                    .progressViewStyle(CircularProgressViewStyle(tint: .white))
            }
        }
        .sheet(item: $authService.currentUser) { user in
            if user.isProfileComplete {
                // Navigate to main app
                HomeScreenPlaceholder(authService: authService)
            } else {
                // Navigate to profile setup
                ProfileSetupView(authService: authService)
            }
        }
    }
    
    // MARK: - Handle Google Sign-In
    private func handleGoogleSignIn() {
        isLoading = true
        errorMessage = nil
        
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

// Temporary placeholder for home screen
struct HomeScreenPlaceholder: View {
    @ObservedObject var authService: AuthenticationService
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
        NavigationView {
            VStack(spacing: 20) {
                Text("🎉 Welcome to Yum!")
                    .font(.largeTitle)
                    .fontWeight(.bold)
                
                if let user = authService.currentUser {
                    VStack(spacing: 8) {
                        Text("Hello, \(user.nickname)!")
                            .font(.title2)
                        Text(user.email)
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    .padding()
                    .background(Color.gray.opacity(0.1))
                    .cornerRadius(12)
                }
                
                Text("Radar Screen Coming Soon!")
                    .font(.title3)
                    .foregroundColor(.secondary)
                
                Spacer()
                
                Button(action: {
                    try? authService.signOut()
                }) {
                    Text("Sign Out")
                        .font(.headline)
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 50)
                        .background(Color.red)
                        .cornerRadius(10)
                }
                .padding(.horizontal, 32)
                .padding(.bottom, 32)
            }
            .padding()
            .navigationTitle("Home")
        }
    }
}

#Preview {
    LoginView()
}
