//
//  Message.swift
//  Linken
//
//  Model for chat messages
//

import Foundation
import FirebaseFirestore

struct Message: Identifiable, Codable, Equatable {
    var id: String?
    var chatRoomId: String
    var senderId: String
    var receiverId: String
    var text: String
    var timestamp: Date
    var isRead: Bool
    
    // Sender info (fetched separately)
    var senderNickname: String?
    var senderProfileImageURL: String?
    
    init(id: String? = nil,
         chatRoomId: String,
         senderId: String,
         receiverId: String,
         text: String,
         timestamp: Date = Date(),
         isRead: Bool = false,
         senderNickname: String? = nil,
         senderProfileImageURL: String? = nil) {
        self.id = id
        self.chatRoomId = chatRoomId
        self.senderId = senderId
        self.receiverId = receiverId
        self.text = text
        self.timestamp = timestamp
        self.isRead = isRead
        self.senderNickname = senderNickname
        self.senderProfileImageURL = senderProfileImageURL
    }
    
    // Check if current user is the sender
    func isSentByCurrentUser(currentUserId: String) -> Bool {
        return senderId == currentUserId
    }
    
    // Format timestamp for display
    var formattedTime: String {
        let formatter = DateFormatter()
        let calendar = Calendar.current
        
        if calendar.isDateInToday(timestamp) {
            formatter.timeStyle = .short
            return formatter.string(from: timestamp)
        } else if calendar.isDateInYesterday(timestamp) {
            return "Yesterday"
        } else {
            formatter.dateStyle = .short
            return formatter.string(from: timestamp)
        }
    }
    
    // Equatable conformance
    static func == (lhs: Message, rhs: Message) -> Bool {
        return lhs.id == rhs.id &&
               lhs.chatRoomId == rhs.chatRoomId &&
               lhs.senderId == rhs.senderId
    }
}
