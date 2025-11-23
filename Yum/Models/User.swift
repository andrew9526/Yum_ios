//
//  User.swift
//  Yum
//
//  Core data model for user profiles
//

import Foundation
import FirebaseFirestore

struct User: Identifiable, Codable, Equatable, Hashable {
    var id: String?
    var email: String
    var firstName: String
    var nickname: String
    var age: Int
    var sex: String
    var profileImageURL: String?
    var createdAt: Date
    var lastSeen: Date?
    
    // BLE identification - will be used for device discovery
    var bleIdentifier: String?
    
    // Initialize new user with default values
    init(id: String? = nil,
         email: String,
         firstName: String = "",
         nickname: String = "",
         age: Int = 18,
         sex: String = "",
         profileImageURL: String? = nil,
         createdAt: Date = Date(),
         lastSeen: Date? = nil,
         bleIdentifier: String? = nil) {
        self.id = id
        self.email = email
        self.firstName = firstName
        self.nickname = nickname
        self.age = age
        self.sex = sex
        self.profileImageURL = profileImageURL
        self.createdAt = createdAt
        self.lastSeen = lastSeen
        self.bleIdentifier = bleIdentifier ?? UUID().uuidString
    }
    
    // Check if profile is complete
    var isProfileComplete: Bool {
        return !firstName.isEmpty &&
               !nickname.isEmpty &&
               age >= 18 &&
               !sex.isEmpty
    }
    
    // Equatable conformance
    static func == (lhs: User, rhs: User) -> Bool {
        return lhs.id == rhs.id
    }
    
    // Hashable conformance
    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
}
