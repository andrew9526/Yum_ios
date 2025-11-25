//
//  AuthenticationService.swift
//  Linken
//
//  Handles all Firebase Authentication operations
//

import Foundation
import Combine
import FirebaseCore
import FirebaseAuth
import FirebaseFirestore
import GoogleSignIn
import UIKit

class AuthenticationService: ObservableObject {
    @Published var currentUser: User?
    @Published var isAuthenticated = false
    
    private let auth = Auth.auth()
    private let db = Firestore.firestore()
    
    init() {
        checkAuthStatus()
    }
    
    // MARK: - Check Authentication Status
    func checkAuthStatus() {
        if let firebaseUser = auth.currentUser {
            Task { @MainActor in
                await self.fetchUser(uid: firebaseUser.uid)
            }
        }
    }
    
    // MARK: - Fetch User from Firestore
    func fetchUser(uid: String) async {
        do {
            let document = try await db.collection("users").document(uid).getDocument()
            
            if let data = document.data() {
                let user = User(
                    id: uid,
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
                
                await MainActor.run {
                    self.currentUser = user
                    self.isAuthenticated = true
                }
            }
        } catch {
            print("Error fetching user: \(error.localizedDescription)")
        }
    }
    
    // MARK: - Google Sign-In
    func signInWithGoogle() async throws {
        // Get the root view controller
        guard let windowScene = await UIApplication.shared.connectedScenes.first as? UIWindowScene,
              let rootViewController = await windowScene.windows.first?.rootViewController else {
            throw AuthError.noRootViewController
        }
        
        // Get Google Client ID from GoogleService-Info.plist
        guard let clientID = FirebaseApp.app()?.options.clientID else {
            throw AuthError.missingClientID
        }
        
        // Configure Google Sign-In
        let config = GIDConfiguration(clientID: clientID)
        GIDSignIn.sharedInstance.configuration = config
        
        // Start Google Sign-In flow
        let result = try await GIDSignIn.sharedInstance.signIn(withPresenting: rootViewController)
        let user = result.user
        
        guard let idToken = user.idToken?.tokenString else {
            throw AuthError.tokenError
        }
        
        let accessToken = user.accessToken.tokenString
        let credential = GoogleAuthProvider.credential(withIDToken: idToken, accessToken: accessToken)
        
        // Sign in to Firebase with Google credential
        let authResult = try await auth.signIn(with: credential)
        
        // Create or fetch user profile
        await createOrFetchUser(firebaseUser: authResult.user)
    }
    
    // MARK: - Create or Fetch User Profile
    private func createOrFetchUser(firebaseUser: FirebaseAuth.User) async {
        let userRef = db.collection("users").document(firebaseUser.uid)
        
        do {
            let document = try await userRef.getDocument()
            
            if document.exists {
                // User exists, fetch their data
                await fetchUser(uid: firebaseUser.uid)
            } else {
                // New user, create profile with Google data
                // Extract first name from display name (e.g., "John Doe" -> "John")
                let displayName = firebaseUser.displayName ?? ""
                let firstName = displayName.components(separatedBy: " ").first ?? ""
                
                let newUser = User(
                    id: firebaseUser.uid,
                    email: firebaseUser.email ?? "",
                    firstName: firstName,
                    nickname: firstName, // Default nickname to first name
                    age: 18,
                    sex: "",
                    profileImageURL: firebaseUser.photoURL?.absoluteString, // Get Google profile photo
                    createdAt: Date()
                )
                
                let userData: [String: Any] = [
                    "email": newUser.email,
                    "firstName": newUser.firstName,
                    "nickname": newUser.nickname,
                    "age": newUser.age,
                    "sex": newUser.sex,
                    "createdAt": Timestamp(date: newUser.createdAt),
                    "bleIdentifier": newUser.bleIdentifier ?? UUID().uuidString,
                    "profileImageURL": newUser.profileImageURL ?? ""
                ]
                
                try await userRef.setData(userData)
                
                await MainActor.run {
                    self.currentUser = newUser
                    self.isAuthenticated = true
                }
            }
        } catch {
            print("Error creating/fetching user: \(error.localizedDescription)")
        }
    }
    
    // MARK: - Update User Profile
    func updateUserProfile(firstName: String, nickname: String, age: Int, sex: String, profileImageURL: String? = nil) async throws {
        guard let userId = currentUser?.id else { return }
        
        var updateData: [String: Any] = [
            "firstName": firstName,
            "nickname": nickname,
            "age": age,
            "sex": sex
        ]
        
        if let imageURL = profileImageURL {
            updateData["profileImageURL"] = imageURL
        }
        
        let userRef = db.collection("users").document(userId)
        try await userRef.updateData(updateData)
        
        // Update local user object
        await fetchUser(uid: userId)
    }
    
    // MARK: - Sign Out
    func signOut() throws {
        try auth.signOut()
        GIDSignIn.sharedInstance.signOut()
        
        Task { @MainActor in
            self.currentUser = nil
            self.isAuthenticated = false
        }
    }
}

// MARK: - Auth Errors
enum AuthError: LocalizedError {
    case noRootViewController
    case missingClientID
    case tokenError
    
    var errorDescription: String? {
        switch self {
        case .noRootViewController:
            return "Could not find root view controller"
        case .missingClientID:
            return "Missing Google Client ID"
        case .tokenError:
            return "Could not retrieve token"
        }
    }
}
