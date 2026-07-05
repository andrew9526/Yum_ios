//
//  NewMatchAvatarView.swift
//  Linken
//
//  Rotating dashed-ring avatar cell used in the "New Matches" row,
//  shared between the Matches tab and the Chat tab.
//

import SwiftUI

struct NewMatchAvatarView: View {
    let user: User
    let index: Int

    private var duration: Double {
        [8.0, 10.0, 12.0, 15.0][index % 4]
    }

    var body: some View {
        VStack(spacing: Theme.Spacing.sm) {
            TimelineView(.animation) { context in
                let elapsed = context.date.timeIntervalSinceReferenceDate
                let angle = (elapsed / duration).truncatingRemainder(dividingBy: 1) * 360

                ZStack {
                    Circle()
                        .strokeBorder(style: StrokeStyle(lineWidth: 2, dash: [4, 4]))
                        .foregroundColor(Theme.Colors.secondary)
                        .rotationEffect(.degrees(angle))

                    ZStack {
                        Circle().fill(Theme.Colors.surfaceContainerHigh)

                        if let imageURL = user.profileImageURL, let url = URL(string: imageURL) {
                            AsyncImage(url: url) { phase in
                                if case .success(let image) = phase {
                                    image.resizable().scaledToFill()
                                }
                            }
                        } else {
                            Text(String(user.nickname.prefix(1)))
                                .font(Theme.Fonts.headlineSm())
                                .foregroundColor(Theme.Colors.onSurfaceVariant)
                        }
                    }
                    .frame(width: 88, height: 88)
                    .clipShape(Circle())
                }
                .frame(width: 96, height: 96)
                .overlay(alignment: .bottomTrailing) {
                    Image(systemName: "heart.fill")
                        .font(.system(size: 12))
                        .foregroundColor(.white)
                        .padding(6)
                        .background(Circle().fill(Theme.Colors.secondary))
                }
            }
            .frame(width: 96, height: 96)

            Text(user.nickname)
                .font(Theme.Fonts.labelSm())
                .foregroundColor(Theme.Colors.onSurface)
                .lineLimit(1)
        }
        .frame(width: 96)
    }
}
