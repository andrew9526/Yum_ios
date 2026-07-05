//
//  ChatView.swift
//  Linken
//
//  Chat interface for messaging matched users
//

import SwiftUI

struct ChatView: View {
    let match: Match
    let currentUserId: String
    
    @StateObject private var chatService = ChatService()
    @State private var messageText = ""
    @State private var isLoading = false
    @FocusState private var isTextFieldFocused: Bool
    @Environment(\.dismiss) var dismiss
    
    // Get the other user in the match
    private var otherUser: User? {
        match.getOtherUser(currentUserId: currentUserId)
    }
    
    var body: some View {
        VStack(spacing: 0) {
            // Messages List
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(spacing: 12) {
                        if chatService.messages.isEmpty {
                            emptyStateView
                        } else {
                            ForEach(chatService.messages) { message in
                                MessageBubbleView(
                                    message: message,
                                    isCurrentUser: message.isSentByCurrentUser(currentUserId: currentUserId),
                                    otherUserNickname: otherUser?.nickname ?? "User"
                                )
                                .id(message.id)
                            }
                        }
                    }
                    .padding()
                }
                .onChange(of: chatService.messages.count) { _, _ in
                    // Auto-scroll to bottom when new message arrives
                    if let lastMessage = chatService.messages.last {
                        withAnimation {
                            proxy.scrollTo(lastMessage.id, anchor: .bottom)
                        }
                    }
                }
                .onAppear {
                    // Scroll to bottom on first load
                    if let lastMessage = chatService.messages.last {
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                            proxy.scrollTo(lastMessage.id, anchor: .bottom)
                        }
                    }
                }
            }
            
            Divider()
            
            // Message Input
            messageInputView
        }
        .navigationTitle(otherUser?.nickname ?? "Chat")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                if let otherUser = otherUser {
                    Button(action: {
                        // TODO: Show user profile
                        print("Show profile for \(otherUser.nickname)")
                    }) {
                        if let imageURL = otherUser.profileImageURL,
                           let url = URL(string: imageURL) {
                            AsyncImage(url: url) { phase in
                                switch phase {
                                case .success(let image):
                                    image
                                        .resizable()
                                        .scaledToFill()
                                        .frame(width: 32, height: 32)
                                        .clipShape(Circle())
                                case .empty, .failure:
                                    Circle()
                                        .fill(Color.gray.opacity(0.3))
                                        .frame(width: 32, height: 32)
                                        .overlay(
                                            Text(String(otherUser.nickname.prefix(1)))
                                                .font(.caption)
                                                .fontWeight(.bold)
                                        )
                                @unknown default:
                                    Circle()
                                        .fill(Color.gray.opacity(0.3))
                                        .frame(width: 32, height: 32)
                                }
                            }
                        } else {
                            Circle()
                                .fill(Color.gray.opacity(0.3))
                                .frame(width: 32, height: 32)
                                .overlay(
                                    Text(String(otherUser.nickname.prefix(1)))
                                        .font(.caption)
                                        .fontWeight(.bold)
                                )
                        }
                    }
                }
            }
        }
        .onAppear {
            chatService.listenToMessages(chatRoomId: match.chatRoomId, currentUserId: currentUserId)
        }
        .onDisappear {
            chatService.stopListening()
        }
    }
    
    // MARK: - Empty State
    
    private var emptyStateView: some View {
        VStack(spacing: 20) {
            Spacer()
            
            Image(systemName: "message.fill")
                .font(.system(size: 60))
                .foregroundColor(Theme.Colors.outline.opacity(0.5))

            Text("No messages yet")
                .font(.title3)
                .fontWeight(.semibold)
                .foregroundColor(Theme.Colors.onSurfaceVariant)

            Text("Say hi to \(otherUser?.nickname ?? "your match")!")
                .font(.subheadline)
                .foregroundColor(Theme.Colors.onSurfaceVariant)
            
            Spacer()
        }
        .frame(maxWidth: .infinity)
        .padding()
    }
    
    // MARK: - Message Input
    
    private var messageInputView: some View {
        HStack(spacing: 12) {
            // Text Field
            TextField("Message...", text: $messageText, axis: .vertical)
                .textFieldStyle(PlainTextFieldStyle())
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(Theme.Colors.surfaceContainer)
                .cornerRadius(20)
                .lineLimit(1...5)
                .focused($isTextFieldFocused)

            // Send Button
            Button(action: sendMessage) {
                Image(systemName: "arrow.up.circle.fill")
                    .font(.system(size: 32))
                    .foregroundColor(messageText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? Theme.Colors.outline : Theme.Colors.secondary)
            }
            .disabled(messageText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || isLoading)
        }
        .padding(.horizontal)
        .padding(.vertical, 8)
        .background(Color(UIColor.systemBackground))
    }
    
    // MARK: - Send Message
    
    private func sendMessage() {
        let trimmedText = messageText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedText.isEmpty else { return }
        
        isLoading = true
        let textToSend = trimmedText
        messageText = "" // Clear input immediately
        
        Task {
            do {
                guard let otherUserId = otherUser?.id else {
                    print("❌ Other user ID not found")
                    return
                }
                
                try await chatService.sendMessage(
                    chatRoomId: match.chatRoomId,
                    senderId: currentUserId,
                    receiverId: otherUserId,
                    text: textToSend
                )
                
                await MainActor.run {
                    isLoading = false
                }
            } catch {
                await MainActor.run {
                    print("❌ Error sending message: \(error.localizedDescription)")
                    messageText = textToSend // Restore text on error
                    isLoading = false
                }
            }
        }
    }
}

// MARK: - Message Bubble View

struct MessageBubbleView: View {
    let message: Message
    let isCurrentUser: Bool
    let otherUserNickname: String
    
    var body: some View {
        HStack {
            if isCurrentUser {
                Spacer()
            }
            
            VStack(alignment: isCurrentUser ? .trailing : .leading, spacing: 4) {
                // Message bubble
                Text(message.text)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .background(isCurrentUser ? Theme.Colors.secondary : Theme.Colors.surfaceContainer)
                    .foregroundColor(isCurrentUser ? .white : .primary)
                    .cornerRadius(20)
                
                // Timestamp
                Text(message.formattedTime)
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
            .frame(maxWidth: 250, alignment: isCurrentUser ? .trailing : .leading)
            
            if !isCurrentUser {
                Spacer()
            }
        }
    }
}

// MARK: - Preview

#Preview {
    NavigationView {
        ChatView(
            match: Match(
                id: "1",
                user1Id: "user1",
                user2Id: "user2",
                chatRoomId: "chat_123"
            ),
            currentUserId: "user1"
        )
    }
}
