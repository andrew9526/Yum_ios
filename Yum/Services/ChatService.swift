//
//  ChatService.swift
//  Linken
//
//  Service for managing chat messages
//

import Foundation
import FirebaseFirestore
import Combine

class ChatService: ObservableObject {
    @Published var messages: [Message] = []
    @Published var unreadCount: Int = 0
    
    private let db = Firestore.firestore()
    private var messagesListener: ListenerRegistration?
    
    // MARK: - Send Message
    
    /// Send a message in a chat room
    func sendMessage(chatRoomId: String, senderId: String, receiverId: String, text: String) async throws {
        guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            print("⚠️ Cannot send empty message")
            return
        }
        
        let message = Message(
            chatRoomId: chatRoomId,
            senderId: senderId,
            receiverId: receiverId,
            text: text,
            timestamp: Date(),
            isRead: false
        )
        
        let messageData: [String: Any] = [
            "chatRoomId": message.chatRoomId,
            "senderId": message.senderId,
            "receiverId": message.receiverId,
            "text": message.text,
            "timestamp": Timestamp(date: message.timestamp),
            "isRead": message.isRead
        ]
        
        // Save message to Firestore
        try await db.collection("chats")
            .document(chatRoomId)
            .collection("messages")
            .addDocument(data: messageData)
        
        // Update match's lastMessageAt
        try await updateMatchLastMessage(chatRoomId: chatRoomId)
        
        print("✅ Message sent in chat: \(chatRoomId)")
    }
    
    // MARK: - Listen to Messages
    
    /// Start listening to messages in a chat room
    func listenToMessages(chatRoomId: String, currentUserId: String) {
        print("👂 Starting to listen for messages in chat: \(chatRoomId)")
        messagesListener?.remove()
        
        messagesListener = db.collection("chats")
            .document(chatRoomId)
            .collection("messages")
            .order(by: "timestamp", descending: false)
            .addSnapshotListener { [weak self] snapshot, error in
                guard let self = self else { return }
                
                if let error = error {
                    print("❌ Error fetching messages: \(error.localizedDescription)")
                    return
                }
                
                guard let documents = snapshot?.documents else {
                    print("⚠️ No messages in chat")
                    return
                }
                
                print("📥 Received \(documents.count) messages")
                
                Task {
                    var messages: [Message] = []
                    
                    for document in documents {
                        if let message = self.parseMessage(document: document) {
                            messages.append(message)
                        }
                    }
                    
                    await MainActor.run {
                        self.messages = messages
                        
                        // Mark received messages as read
                        self.markMessagesAsRead(messages: messages, currentUserId: currentUserId)
                        
                        print("📊 Loaded \(messages.count) messages")
                    }
                }
            }
    }
    
    /// Parse message from Firestore document
    private func parseMessage(document: QueryDocumentSnapshot) -> Message? {
        let data = document.data()
        
        guard let chatRoomId = data["chatRoomId"] as? String,
              let senderId = data["senderId"] as? String,
              let receiverId = data["receiverId"] as? String,
              let text = data["text"] as? String else {
            print("❌ Invalid message data")
            return nil
        }
        
        return Message(
            id: document.documentID,
            chatRoomId: chatRoomId,
            senderId: senderId,
            receiverId: receiverId,
            text: text,
            timestamp: (data["timestamp"] as? Timestamp)?.dateValue() ?? Date(),
            isRead: data["isRead"] as? Bool ?? false
        )
    }
    
    // MARK: - Mark as Read
    
    /// Mark messages as read
    private func markMessagesAsRead(messages: [Message], currentUserId: String) {
        for message in messages {
            // Only mark messages sent TO current user (not from current user)
            if message.receiverId == currentUserId && !message.isRead {
                Task {
                    try? await markMessageAsRead(message: message)
                }
            }
        }
    }
    
    /// Mark a single message as read
    private func markMessageAsRead(message: Message) async throws {
        guard let messageId = message.id else { return }
        
        try await db.collection("chats")
            .document(message.chatRoomId)
            .collection("messages")
            .document(messageId)
            .updateData(["isRead": true])
        
        print("✅ Marked message as read: \(messageId)")
    }
    
    // MARK: - Update Match
    
    /// Update match's lastMessageAt timestamp
    private func updateMatchLastMessage(chatRoomId: String) async throws {
        // Find match with this chatRoomId
        let snapshot = try await db.collection("matches")
            .whereField("chatRoomId", isEqualTo: chatRoomId)
            .getDocuments()
        
        guard let matchDoc = snapshot.documents.first else {
            print("⚠️ No match found for chatRoomId: \(chatRoomId)")
            return
        }
        
        try await matchDoc.reference.updateData([
            "lastMessageAt": Timestamp(date: Date())
        ])
        
        print("✅ Updated match lastMessageAt")
    }
    
    // MARK: - Fetch Unread Count
    
    /// Get count of unread messages for current user
    func fetchUnreadCount(userId: String) async {
        do {
            let snapshot = try await db.collectionGroup("messages")
                .whereField("receiverId", isEqualTo: userId)
                .whereField("isRead", isEqualTo: false)
                .getDocuments()
            
            await MainActor.run {
                self.unreadCount = snapshot.documents.count
                print("📊 Unread messages: \(self.unreadCount)")
            }
        } catch {
            print("❌ Error fetching unread count: \(error.localizedDescription)")
        }
    }
    
    // MARK: - Fetch Unread Count (per chat room)

    /// Get count of unread messages for current user in a specific chat room
    func fetchUnreadCount(chatRoomId: String, userId: String) async -> Int {
        do {
            let snapshot = try await db.collection("chats")
                .document(chatRoomId)
                .collection("messages")
                .whereField("receiverId", isEqualTo: userId)
                .whereField("isRead", isEqualTo: false)
                .getDocuments()

            return snapshot.documents.count
        } catch {
            print("❌ Error fetching unread count for chat: \(error.localizedDescription)")
            return 0
        }
    }

    // MARK: - Fetch Last Message
    
    /// Get last message in a chat room
    func fetchLastMessage(chatRoomId: String) async -> Message? {
        do {
            let snapshot = try await db.collection("chats")
                .document(chatRoomId)
                .collection("messages")
                .order(by: "timestamp", descending: true)
                .limit(to: 1)
                .getDocuments()
            
            guard let document = snapshot.documents.first else {
                return nil
            }
            
            return parseMessage(document: document)
        } catch {
            print("❌ Error fetching last message: \(error.localizedDescription)")
            return nil
        }
    }
    
    // MARK: - Delete Message
    
    /// Delete a message (optional feature)
    func deleteMessage(message: Message) async throws {
        guard let messageId = message.id else { return }
        
        try await db.collection("chats")
            .document(message.chatRoomId)
            .collection("messages")
            .document(messageId)
            .delete()
        
        print("🗑️ Deleted message: \(messageId)")
    }
    
    // MARK: - Stop Listening
    
    func stopListening() {
        messagesListener?.remove()
        messagesListener = nil
        messages = []
    }
    
    deinit {
        stopListening()
    }
}
