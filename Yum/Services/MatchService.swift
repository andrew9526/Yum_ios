//
//  MatchService.swift
//  Linken
//
//  Service for handling likes, matches, and chat creation
//

import Foundation
import FirebaseFirestore
import Combine

class MatchService: ObservableObject {
    @Published var matches: [Match] = []
    @Published var newMatch: Match?
    
    private let db = Firestore.firestore()
    private var matchesListener: ListenerRegistration?
    
    // MARK: - Like User
    
    /// Send a like to another user
    func likeUser(fromUserId: String, toUserId: String) async throws -> Bool {
        print("👍 Attempting to like user: \(toUserId)")
        
        // Check if already liked
        let existingLike = try await checkExistingLike(fromUserId: fromUserId, toUserId: toUserId)
        if existingLike != nil {
            print("⚠️ Already liked this user")
            return false
        }
        
        // Create new like
        let like = Like(
            fromUserId: fromUserId,
            toUserId: toUserId,
            timestamp: Date(),
            status: .pending
        )
        
        let likeData: [String: Any] = [
            "fromUserId": like.fromUserId,
            "toUserId": like.toUserId,
            "timestamp": Timestamp(date: like.timestamp),
            "status": like.status.rawValue
        ]
        
        // Save like to Firestore
        try await db.collection("likes").addDocument(data: likeData)
        print("✅ Like sent to \(toUserId)")
        
        // Check if it's a match (mutual like)
        let isMatch = try await checkForMatch(fromUserId: fromUserId, toUserId: toUserId)
        
        if isMatch {
            // Create match!
            try await createMatch(user1Id: fromUserId, user2Id: toUserId)
            return true
        }
        
        return false
    }
    
    // MARK: - Check for Match
    
    /// Check if the other user has also liked this user (mutual like)
    private func checkForMatch(fromUserId: String, toUserId: String) async throws -> Bool {
        print("🔍 Checking for mutual like...")
        
        let snapshot = try await db.collection("likes")
            .whereField("fromUserId", isEqualTo: toUserId)
            .whereField("toUserId", isEqualTo: fromUserId)
            .whereField("status", isEqualTo: "pending")
            .getDocuments()
        
        let hasMatch = !snapshot.documents.isEmpty
        print("🔍 Mutual like found: \(hasMatch)")
        return hasMatch
    }
    
    /// Check if user already liked another user
    private func checkExistingLike(fromUserId: String, toUserId: String) async throws -> Like? {
        let snapshot = try await db.collection("likes")
            .whereField("fromUserId", isEqualTo: fromUserId)
            .whereField("toUserId", isEqualTo: toUserId)
            .getDocuments()
        
        guard let document = snapshot.documents.first,
              let data = document.data() as? [String: Any] else {
            return nil
        }
        
        return Like(
            id: document.documentID,
            fromUserId: data["fromUserId"] as? String ?? "",
            toUserId: data["toUserId"] as? String ?? "",
            timestamp: (data["timestamp"] as? Timestamp)?.dateValue() ?? Date(),
            status: Like.LikeStatus(rawValue: data["status"] as? String ?? "pending") ?? .pending
        )
    }
    
    // MARK: - Create Match
    
    /// Create a match between two users
    private func createMatch(user1Id: String, user2Id: String) async throws {
        print("🎉 Creating match between \(user1Id) and \(user2Id)")
        
        // Check if match already exists
        let existingMatch = try await checkExistingMatch(user1Id: user1Id, user2Id: user2Id)
        if existingMatch != nil {
            print("⚠️ Match already exists")
            return
        }
        
        // Generate chat room ID
        let chatRoomId = "chat_\(UUID().uuidString)"
        
        // Create match
        let match = Match(
            user1Id: user1Id,
            user2Id: user2Id,
            matchedAt: Date(),
            chatRoomId: chatRoomId
        )
        
        let matchData: [String: Any] = [
            "user1Id": match.user1Id,
            "user2Id": match.user2Id,
            "matchedAt": Timestamp(date: match.matchedAt),
            "chatRoomId": match.chatRoomId
        ]
        
        // Save match to Firestore
        let docRef = try await db.collection("matches").addDocument(data: matchData)
        print("✅ Match saved to Firestore with ID: \(docRef.documentID)")
        
        // Update likes to "matched" status
        try await updateLikesStatus(user1Id: user1Id, user2Id: user2Id)
        
        // Fetch user objects
        let user1 = try await fetchUser(userId: user1Id)
        let user2 = try await fetchUser(userId: user2Id)
        
        var newMatch = match
        newMatch.id = docRef.documentID
        newMatch.user1 = user1
        newMatch.user2 = user2
        
        // Notify about new match
        await MainActor.run {
            self.newMatch = newMatch
            print("🎉 MATCH! \(user1Id) ↔️ \(user2Id)")
            print("🎉 Match notification should appear now!")
        }
    }
    
    /// Check if match already exists
    private func checkExistingMatch(user1Id: String, user2Id: String) async throws -> Match? {
        // Check both directions since user1Id and user2Id can be in any order
        let snapshot1 = try await db.collection("matches")
            .whereField("user1Id", isEqualTo: user1Id)
            .whereField("user2Id", isEqualTo: user2Id)
            .getDocuments()
        
        if !snapshot1.documents.isEmpty {
            return try? await parseMatch(document: snapshot1.documents.first!)
        }
        
        let snapshot2 = try await db.collection("matches")
            .whereField("user1Id", isEqualTo: user2Id)
            .whereField("user2Id", isEqualTo: user1Id)
            .getDocuments()
        
        if !snapshot2.documents.isEmpty {
            return try? await parseMatch(document: snapshot2.documents.first!)
        }
        
        return nil
    }
    
    /// Update like status to matched
    private func updateLikesStatus(user1Id: String, user2Id: String) async throws {
        // Update like from user1 to user2
        let snapshot1 = try await db.collection("likes")
            .whereField("fromUserId", isEqualTo: user1Id)
            .whereField("toUserId", isEqualTo: user2Id)
            .getDocuments()
        
        for document in snapshot1.documents {
            try await document.reference.updateData(["status": "matched"])
        }
        
        // Update like from user2 to user1
        let snapshot2 = try await db.collection("likes")
            .whereField("fromUserId", isEqualTo: user2Id)
            .whereField("toUserId", isEqualTo: user1Id)
            .getDocuments()
        
        for document in snapshot2.documents {
            try await document.reference.updateData(["status": "matched"])
        }
        
        print("✅ Updated like statuses to 'matched'")
    }
    
    // MARK: - Fetch Matches
    
    /// Start listening to matches for current user
    func listenToMatches(userId: String) {
        print("👂 Starting to listen for matches for user: \(userId)")
        matchesListener?.remove()
        
        // SIMPLER APPROACH: Listen to all matches and filter locally
        // This avoids the need for composite indexes
        matchesListener = db.collection("matches")
            .order(by: "matchedAt", descending: true)
            .addSnapshotListener { [weak self] snapshot, error in
                guard let self = self else { return }
                
                if let error = error {
                    print("❌ Error fetching matches: \(error.localizedDescription)")
                    return
                }
                
                guard let documents = snapshot?.documents else {
                    print("⚠️ No documents in matches snapshot")
                    return
                }
                
                print("📥 Received \(documents.count) total matches from Firestore")
                
                Task {
                    var matches: [Match] = []
                    
                    for document in documents {
                        let data = document.data()
                        let user1Id = data["user1Id"] as? String ?? ""
                        let user2Id = data["user2Id"] as? String ?? ""
                        
                        // Filter for current user
                        if user1Id == userId || user2Id == userId {
                            if let match = try? await self.parseMatch(document: document) {
                                matches.append(match)
                                print("✅ Parsed match: \(match.id ?? "no-id")")
                            } else {
                                print("❌ Failed to parse match document: \(document.documentID)")
                            }
                        }
                    }
                    
                    await MainActor.run {
                        self.matches = matches
                        print("📊 Loaded \(matches.count) matches for user \(userId)")
                    }
                }
            }
    }
    
    /// Alternative: Listen with separate queries if you prefer server-side filtering
    func listenToMatchesWithSeparateQueries(userId: String) {
        print("👂 Starting to listen for matches (separate queries) for user: \(userId)")
        matchesListener?.remove()
        
        // We'll use TWO separate queries and merge results
        var allMatches: [Match] = []
        var completedQueries = 0
        
        func updateMatches() {
            if completedQueries == 2 {
                Task { @MainActor in
                    // Remove duplicates
                    let uniqueMatches = Array(Set(allMatches))
                    self.matches = uniqueMatches.sorted { $0.matchedAt > $1.matchedAt }
                    print("📊 Loaded \(self.matches.count) matches for user \(userId)")
                }
            }
        }
        
        // Query 1: Where user is user1
        db.collection("matches")
            .whereField("user1Id", isEqualTo: userId)
            .order(by: "matchedAt", descending: true)
            .addSnapshotListener { [weak self] snapshot, error in
                guard let self = self else { return }
                
                if let error = error {
                    print("❌ Error in query 1: \(error.localizedDescription)")
                    completedQueries += 1
                    updateMatches()
                    return
                }
                
                guard let documents = snapshot?.documents else {
                    completedQueries += 1
                    updateMatches()
                    return
                }
                
                print("📥 Query 1 returned \(documents.count) matches")
                
                Task {
                    var matches: [Match] = []
                    for document in documents {
                        if let match = try? await self.parseMatch(document: document) {
                            matches.append(match)
                        }
                    }
                    
                    await MainActor.run {
                        // Replace matches from query 1
                        allMatches.removeAll { $0.user1Id == userId }
                        allMatches.append(contentsOf: matches)
                        completedQueries = 1
                        updateMatches()
                    }
                }
            }
        
        // Query 2: Where user is user2
        db.collection("matches")
            .whereField("user2Id", isEqualTo: userId)
            .order(by: "matchedAt", descending: true)
            .addSnapshotListener { [weak self] snapshot, error in
                guard let self = self else { return }
                
                if let error = error {
                    print("❌ Error in query 2: \(error.localizedDescription)")
                    completedQueries += 1
                    updateMatches()
                    return
                }
                
                guard let documents = snapshot?.documents else {
                    completedQueries += 1
                    updateMatches()
                    return
                }
                
                print("📥 Query 2 returned \(documents.count) matches")
                
                Task {
                    var matches: [Match] = []
                    for document in documents {
                        if let match = try? await self.parseMatch(document: document) {
                            matches.append(match)
                        }
                    }
                    
                    await MainActor.run {
                        // Replace matches from query 2
                        allMatches.removeAll { $0.user2Id == userId }
                        allMatches.append(contentsOf: matches)
                        completedQueries = 2
                        updateMatches()
                    }
                }
            }
    }
    
    /// Parse match from Firestore document
    private func parseMatch(document: QueryDocumentSnapshot) async throws -> Match {
        let data = document.data()
        
        let user1Id = data["user1Id"] as? String ?? ""
        let user2Id = data["user2Id"] as? String ?? ""
        
        print("📄 Parsing match: user1=\(user1Id.prefix(8)), user2=\(user2Id.prefix(8))")
        
        let user1 = try await fetchUser(userId: user1Id)
        let user2 = try await fetchUser(userId: user2Id)
        
        var match = Match(
            id: document.documentID,
            user1Id: user1Id,
            user2Id: user2Id,
            matchedAt: (data["matchedAt"] as? Timestamp)?.dateValue() ?? Date(),
            chatRoomId: data["chatRoomId"] as? String ?? "",
            lastMessageAt: (data["lastMessageAt"] as? Timestamp)?.dateValue()
        )
        
        match.user1 = user1
        match.user2 = user2
        
        return match
    }
    
    // MARK: - Fetch User
    
    private func fetchUser(userId: String) async throws -> User {
        let document = try await db.collection("users").document(userId).getDocument()
        
        guard let data = document.data() else {
            throw NSError(domain: "MatchService", code: 404, userInfo: [NSLocalizedDescriptionKey: "User not found"])
        }
        
        return User(
            id: userId,
            email: data["email"] as? String ?? "",
            firstName: data["firstName"] as? String ?? "",
            nickname: data["nickname"] as? String ?? "",
            age: data["age"] as? Int ?? 18,
            sex: data["sex"] as? String ?? "",
            profileImageURL: data["profileImageURL"] as? String,
            createdAt: (data["createdAt"] as? Timestamp)?.dateValue() ?? Date(),
            lastSeen: (data["lastSeen"] as? Timestamp)?.dateValue(),
            bleIdentifier: data["bleIdentifier"] as? String
        )
    }
    
    // MARK: - Stop Listening
    
    func stopListening() {
        matchesListener?.remove()
        matchesListener = nil
    }
    
    deinit {
        stopListening()
    }
}
