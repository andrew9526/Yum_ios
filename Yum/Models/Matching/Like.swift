//
//  Like.swift
//  Linken
//
//  Model for user likes
//

import Foundation
import FirebaseFirestore

struct Like: Identifiable, Codable {
    var id: String?
    var fromUserId: String
    var toUserId: String
    var timestamp: Date
    var status: LikeStatus
    
    enum LikeStatus: String, Codable {
        case pending
        case matched
    }
    
    init(id: String? = nil,
         fromUserId: String,
         toUserId: String,
         timestamp: Date = Date(),
         status: LikeStatus = .pending) {
        self.id = id
        self.fromUserId = fromUserId
        self.toUserId = toUserId
        self.timestamp = timestamp
        self.status = status
    }
}
