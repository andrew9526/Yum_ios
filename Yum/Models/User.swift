//
//  User.swift
//  NexDate (formerly Yum)
//
//  Core data model for user profiles - Premium Ready
//

import Foundation
import FirebaseFirestore

struct User: Identifiable, Codable, Equatable, Hashable {
    // MARK: - Basic Info
    var id: String?
    var email: String
    var firstName: String
    var nickname: String
    var age: Int
    var sex: String
    var profileImageURL: String?
    var photos: [String] // Multiple photos (1-6)
    var bio: String?
    var interests: [String] // Interest tags
    
    // MARK: - Subscription (Premium Ready) 💎
    var subscriptionStatus: SubscriptionStatus
    var subscriptionExpiry: Date?
    var subscriptionPlatform: String? // "apple" | "google"
    var subscriptionProductId: String?
    
    // MARK: - Usage Limits (Free Tier)
    var dailyPostCount: Int
    var lastPostResetDate: Date
    
    // MARK: - Privacy & Settings
    var isVisible: Bool // Hide from radar
    var maxDistance: Int? // Don't show beyond X meters
    
    // MARK: - BLE & Discovery
    var bleIdentifier: String?
    var createdAt: Date
    var lastSeen: Date?
    
    // MARK: - Initialization
    init(id: String? = nil,
         email: String,
         firstName: String = "",
         nickname: String = "",
         age: Int = 18,
         sex: String = "",
         profileImageURL: String? = nil,
         photos: [String] = [],
         bio: String? = nil,
         interests: [String] = [],
         subscriptionStatus: SubscriptionStatus = .free,
         subscriptionExpiry: Date? = nil,
         subscriptionPlatform: String? = nil,
         subscriptionProductId: String? = nil,
         dailyPostCount: Int = 0,
         lastPostResetDate: Date = Date(),
         isVisible: Bool = true,
         maxDistance: Int? = nil,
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
        self.photos = photos
        self.bio = bio
        self.interests = interests
        self.subscriptionStatus = subscriptionStatus
        self.subscriptionExpiry = subscriptionExpiry
        self.subscriptionPlatform = subscriptionPlatform
        self.subscriptionProductId = subscriptionProductId
        self.dailyPostCount = dailyPostCount
        self.lastPostResetDate = lastPostResetDate
        self.isVisible = isVisible
        self.maxDistance = maxDistance
        self.createdAt = createdAt
        self.lastSeen = lastSeen
        self.bleIdentifier = bleIdentifier ?? UUID().uuidString
    }
    
    // MARK: - Computed Properties
    
    /// Check if profile is complete
    var isProfileComplete: Bool {
        return !firstName.isEmpty &&
               !nickname.isEmpty &&
               age >= 18 &&
               !sex.isEmpty
    }
    
    /// Check if user has active premium subscription
    var isPremium: Bool {
        guard subscriptionStatus == .premium || subscriptionStatus == .trial else {
            return false
        }
        
        // Check if subscription hasn't expired
        if let expiry = subscriptionExpiry {
            return expiry > Date()
        }
        
        return true
    }
    
    /// Check if user can post (based on daily limit)
    var canPost: Bool {
        // Premium users can always post
        if isPremium {
            return true
        }
        
        // Check if need to reset counter (new day)
        let calendar = Calendar.current
        if !calendar.isDateInToday(lastPostResetDate) {
            return true // Will be reset when posting
        }
        
        // Check daily limit (3 posts for free users)
        return dailyPostCount < 3
    }
    
    /// Remaining posts today (for free users)
    var remainingPosts: Int {
        if isPremium {
            return Int.max // Unlimited
        }
        
        let calendar = Calendar.current
        if !calendar.isDateInToday(lastPostResetDate) {
            return 3 // New day
        }
        
        return max(0, 3 - dailyPostCount)
    }
    
    /// Get premium features based on subscription status
    var premiumFeatures: PremiumFeatures {
        return PremiumFeatures(subscriptionStatus: subscriptionStatus, subscriptionExpiry: subscriptionExpiry)
    }
    
    // MARK: - Equatable
    static func == (lhs: User, rhs: User) -> Bool {
        return lhs.id == rhs.id
    }
    
    // MARK: - Hashable
    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
}

// MARK: - Subscription Status

enum SubscriptionStatus: String, Codable {
    case free = "free"
    case premium = "premium"
    case trial = "trial"
    case expired = "expired"
    
    var displayName: String {
        switch self {
        case .free: return "Free"
        case .premium: return "Premium"
        case .trial: return "Trial"
        case .expired: return "Expired"
        }
    }
}

// MARK: - Premium Features

struct PremiumFeatures: Codable {
    var canSeeWhoLikedMe: Bool
    var hasUnlimitedPosts: Bool
    var hasActivityHeatmap: Bool
    var isAdFree: Bool
    var hasPriorityMatching: Bool
    var hasReadReceipts: Bool
    var canRewind: Bool
    var hasAdvancedFilters: Bool
    var hasIncognitoMode: Bool
    var canBoostProfile: Bool
    
    init(subscriptionStatus: SubscriptionStatus, subscriptionExpiry: Date? = nil) {
        // Check if subscription is active
        var isActive = subscriptionStatus == .premium || subscriptionStatus == .trial
        
        // Verify expiry date if exists
        if let expiry = subscriptionExpiry {
            isActive = isActive && expiry > Date()
        }
        
        // Set all features based on active status
        self.canSeeWhoLikedMe = isActive
        self.hasUnlimitedPosts = isActive
        self.hasActivityHeatmap = isActive
        self.isAdFree = isActive
        self.hasPriorityMatching = isActive
        self.hasReadReceipts = isActive
        self.canRewind = isActive
        self.hasAdvancedFilters = isActive
        self.hasIncognitoMode = isActive
        self.canBoostProfile = isActive
    }
}

// MARK: - Firestore Helpers

extension User {
    /// Convert User to Firestore dictionary
    func toFirestoreData() -> [String: Any] {
        var data: [String: Any] = [
            "email": email,
            "firstName": firstName,
            "nickname": nickname,
            "age": age,
            "sex": sex,
            "photos": photos,
            "interests": interests,
            "subscriptionStatus": subscriptionStatus.rawValue,
            "dailyPostCount": dailyPostCount,
            "lastPostResetDate": Timestamp(date: lastPostResetDate),
            "isVisible": isVisible,
            "createdAt": Timestamp(date: createdAt),
            "bleIdentifier": bleIdentifier ?? UUID().uuidString
        ]
        
        // Optional fields
        if let profileImageURL = profileImageURL {
            data["profileImageURL"] = profileImageURL
        }
        if let bio = bio {
            data["bio"] = bio
        }
        if let subscriptionExpiry = subscriptionExpiry {
            data["subscriptionExpiry"] = Timestamp(date: subscriptionExpiry)
        }
        if let subscriptionPlatform = subscriptionPlatform {
            data["subscriptionPlatform"] = subscriptionPlatform
        }
        if let subscriptionProductId = subscriptionProductId {
            data["subscriptionProductId"] = subscriptionProductId
        }
        if let maxDistance = maxDistance {
            data["maxDistance"] = maxDistance
        }
        if let lastSeen = lastSeen {
            data["lastSeen"] = Timestamp(date: lastSeen)
        }
        
        return data
    }
    
    /// Create User from Firestore document
    static func fromFirestore(document: DocumentSnapshot) -> User? {
        guard let data = document.data() else { return nil }
        
        return User(
            id: document.documentID,
            email: data["email"] as? String ?? "",
            firstName: data["firstName"] as? String ?? "",
            nickname: data["nickname"] as? String ?? "",
            age: data["age"] as? Int ?? 18,
            sex: data["sex"] as? String ?? "",
            profileImageURL: data["profileImageURL"] as? String,
            photos: data["photos"] as? [String] ?? [],
            bio: data["bio"] as? String,
            interests: data["interests"] as? [String] ?? [],
            subscriptionStatus: SubscriptionStatus(rawValue: data["subscriptionStatus"] as? String ?? "free") ?? .free,
            subscriptionExpiry: (data["subscriptionExpiry"] as? Timestamp)?.dateValue(),
            subscriptionPlatform: data["subscriptionPlatform"] as? String,
            subscriptionProductId: data["subscriptionProductId"] as? String,
            dailyPostCount: data["dailyPostCount"] as? Int ?? 0,
            lastPostResetDate: (data["lastPostResetDate"] as? Timestamp)?.dateValue() ?? Date(),
            isVisible: data["isVisible"] as? Bool ?? true,
            maxDistance: data["maxDistance"] as? Int,
            createdAt: (data["createdAt"] as? Timestamp)?.dateValue() ?? Date(),
            lastSeen: (data["lastSeen"] as? Timestamp)?.dateValue(),
            bleIdentifier: data["bleIdentifier"] as? String
        )
    }
}
