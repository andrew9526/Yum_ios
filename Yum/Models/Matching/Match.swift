//
//  Match.swift
//  Linken
//
//  Model for matched users
//

import Foundation
import FirebaseFirestore

struct Match: Identifiable, Codable, Equatable, Hashable {
    var id: String?
    var user1Id: String
    var user2Id: String
    var matchedAt: Date
    var chatRoomId: String
    var lastMessageAt: Date?
    
    // User objects (fetched separately)
    var user1: User?
    var user2: User?
    
    init(id: String? = nil,
         user1Id: String,
         user2Id: String,
         matchedAt: Date = Date(),
         chatRoomId: String,
         lastMessageAt: Date? = nil) {
        self.id = id
        self.user1Id = user1Id
        self.user2Id = user2Id
        self.matchedAt = matchedAt
        self.chatRoomId = chatRoomId
        self.lastMessageAt = lastMessageAt
    }
    
    // Equatable conformance
    static func == (lhs: Match, rhs: Match) -> Bool {
        return lhs.id == rhs.id &&
               lhs.user1Id == rhs.user1Id &&
               lhs.user2Id == rhs.user2Id
    }
    
    // Hashable conformance
    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
        hasher.combine(user1Id)
        hasher.combine(user2Id)
    }
    
    // Get the other user in the match
    func getOtherUser(currentUserId: String) -> User? {
        if user1Id == currentUserId {
            return user2
        } else {
            return user1
        }
    }
    
    // Get the other user ID
    func getOtherUserId(currentUserId: String) -> String {
        return user1Id == currentUserId ? user2Id : user1Id
    }
}
