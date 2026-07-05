//
//  ProfileView.swift
//  Linken
//
//  View-only profile page, reachable from the avatar in the top bar
//

import SwiftUI

struct ProfileView: View {
    @ObservedObject var authService: AuthenticationService
    @Environment(\.dismiss) var dismiss

    private var user: User? { authService.currentUser }

    var body: some View {
        NavigationView {
            VStack(spacing: Theme.Spacing.lg) {
                Spacer().frame(height: Theme.Spacing.lg)

                ZStack {
                    Circle()
                        .fill(Theme.Colors.surfaceContainerHigh)
                        .frame(width: 140, height: 140)

                    if let imageURL = user?.profileImageURL, let url = URL(string: imageURL) {
                        AsyncImage(url: url) { phase in
                            switch phase {
                            case .success(let image):
                                image
                                    .resizable()
                                    .scaledToFill()
                                    .frame(width: 140, height: 140)
                                    .clipShape(Circle())
                            default:
                                initialsView
                            }
                        }
                    } else {
                        initialsView
                    }
                }

                VStack(spacing: Theme.Spacing.sm) {
                    Text(user?.nickname ?? "")
                        .font(Theme.Fonts.headlineMd())
                        .foregroundColor(Theme.Colors.onSurface)

                    if let user {
                        Text("\(user.age) • \(user.sex)")
                            .font(Theme.Fonts.bodyLg())
                            .foregroundColor(Theme.Colors.onSurfaceVariant)
                    }

                    if let bio = user?.bio, !bio.isEmpty {
                        Text(bio)
                            .font(Theme.Fonts.bodyMd())
                            .foregroundColor(Theme.Colors.onSurfaceVariant)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, Theme.Spacing.lg)
                    }
                }

                Spacer()

                Button {
                    try? authService.signOut()
                    dismiss()
                } label: {
                    Text("Sign Out")
                        .font(Theme.Fonts.labelLg())
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 50)
                        .background(Capsule().fill(Theme.Colors.error))
                }
                .padding(.horizontal, Theme.Spacing.marginMobile)
                .padding(.bottom, Theme.Spacing.marginMobile)
            }
            .navigationTitle("Profile")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }

    private var initialsView: some View {
        Text(String(user?.nickname.prefix(1) ?? "?"))
            .font(.system(size: 48, weight: .bold))
            .foregroundColor(Theme.Colors.onSurfaceVariant)
    }
}
