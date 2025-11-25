//
//  ProfileSetupView.swift
//  Linken
//
//  Profile setup screen for new users
//

import SwiftUI
import PhotosUI

struct ProfileSetupView: View {
    @ObservedObject var authService: AuthenticationService
    @Environment(\.dismiss) var dismiss
    
    @State private var firstName: String = ""
    @State private var nickname: String = ""
    @State private var age: String = ""
    @State private var sex: String = ""
    @State private var selectedImage: PhotosPickerItem?
    @State private var profileImage: Image?
    @State private var isLoading = false
    @State private var errorMessage: String?
    
    let sexOptions = ["Male", "Female", "Non-binary", "Prefer not to say"]
    
    var isFormValid: Bool {
        !firstName.isEmpty &&
        !nickname.isEmpty &&
        !age.isEmpty &&
        Int(age) ?? 0 >= 18 &&
        !sex.isEmpty
    }
    
    var body: some View {
        NavigationView {
            ZStack {
                ScrollView {
                    VStack(spacing: 24) {
                        // Header
                        VStack(spacing: 8) {
                            Text("Complete Your Profile")
                                .font(.title)
                                .fontWeight(.bold)
                            Text("Help others find you!")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                        }
                        .padding(.top, 20)
                        
                        // Profile Photo Picker
                        VStack(spacing: 12) {
                            PhotosPicker(selection: $selectedImage, matching: .images) {
                                ZStack {
                                    if let profileImage {
                                        profileImage
                                            .resizable()
                                            .scaledToFill()
                                            .frame(width: 120, height: 120)
                                            .clipShape(Circle())
                                    } else {
                                        Circle()
                                            .fill(Color.gray.opacity(0.3))
                                            .frame(width: 120, height: 120)
                                            .overlay {
                                                VStack {
                                                    Image(systemName: "camera.fill")
                                                        .font(.title)
                                                    Text("Add Photo")
                                                        .font(.caption)
                                                }
                                                .foregroundColor(.gray)
                                            }
                                    }
                                }
                            }
                            .onChange(of: selectedImage) { _, newValue in
                                loadImage(from: newValue)
                            }
                            
                            Text("Tap to add a photo")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        
                        // Form Fields
                        VStack(spacing: 16) {
                            // First Name
                            VStack(alignment: .leading, spacing: 8) {
                                Text("First Name")
                                    .font(.subheadline)
                                    .fontWeight(.medium)
                                TextField("Enter your first name", text: $firstName)
                                    .textFieldStyle(RoundedBorderTextFieldStyle())
                                    .textContentType(.givenName)
                            }
                            
                            // Nickname
                            VStack(alignment: .leading, spacing: 8) {
                                Text("Nickname")
                                    .font(.subheadline)
                                    .fontWeight(.medium)
                                TextField("What should we call you?", text: $nickname)
                                    .textFieldStyle(RoundedBorderTextFieldStyle())
                                    .textContentType(.nickname)
                            }
                            
                            // Age
                            VStack(alignment: .leading, spacing: 8) {
                                Text("Age")
                                    .font(.subheadline)
                                    .fontWeight(.medium)
                                TextField("Must be 18 or older", text: $age)
                                    .textFieldStyle(RoundedBorderTextFieldStyle())
                                    .keyboardType(.numberPad)
                            }
                            
                            // Sex
                            VStack(alignment: .leading, spacing: 8) {
                                Text("Gender")
                                    .font(.subheadline)
                                    .fontWeight(.medium)
                                Picker("Select gender", selection: $sex) {
                                    Text("Select...").tag("")
                                    ForEach(sexOptions, id: \.self) { option in
                                        Text(option).tag(option)
                                    }
                                }
                                .pickerStyle(MenuPickerStyle())
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding()
                                .background(Color.gray.opacity(0.1))
                                .cornerRadius(8)
                            }
                        }
                        .padding(.horizontal, 20)
                        
                        // Error Message
                        if let error = errorMessage {
                            Text(error)
                                .font(.caption)
                                .foregroundColor(.red)
                                .padding()
                                .background(Color.red.opacity(0.1))
                                .cornerRadius(8)
                        }
                        
                        // Continue Button
                        Button(action: saveProfile) {
                            Text("Continue")
                                .font(.headline)
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity)
                                .frame(height: 50)
                                .background(isFormValid ? Color.pink : Color.gray)
                                .cornerRadius(10)
                        }
                        .disabled(!isFormValid || isLoading)
                        .padding(.horizontal, 20)
                        .padding(.top, 20)
                        
                        Spacer()
                    }
                }
                
                // Loading Overlay
                if isLoading {
                    Color.black.opacity(0.3)
                        .ignoresSafeArea()
                    ProgressView()
                        .scaleEffect(1.5)
                        .progressViewStyle(CircularProgressViewStyle(tint: .white))
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Sign Out") {
                        try? authService.signOut()
                    }
                    .foregroundColor(.red)
                }
            }
        }
        .onAppear {
            prefillData()
        }
    }
    
    // MARK: - Prefill Data from Auth Provider
    private func prefillData() {
        if let user = authService.currentUser {
            // Pre-fill with data from Google Sign-In
            firstName = user.firstName
            nickname = user.nickname.isEmpty ? user.firstName : user.nickname
            
            // If user already has age and sex filled in, show them
            if user.age > 18 {
                age = String(user.age)
            }
            if !user.sex.isEmpty {
                sex = user.sex
            }
            
            // TODO: Load profile image from URL when available
            // For now, we'll handle image upload when user selects new one
        }
    }
    
    // MARK: - Load Selected Image
    private func loadImage(from item: PhotosPickerItem?) {
        guard let item = item else { return }
        
        item.loadTransferable(type: Data.self) { result in
            switch result {
            case .success(let data):
                if let data = data, let uiImage = UIImage(data: data) {
                    profileImage = Image(uiImage: uiImage)
                }
            case .failure(let error):
                print("Error loading image: \(error.localizedDescription)")
            }
        }
    }
    
    // MARK: - Save Profile
    private func saveProfile() {
        guard let ageInt = Int(age), ageInt >= 18 else {
            errorMessage = "You must be at least 18 years old"
            return
        }
        
        isLoading = true
        errorMessage = nil
        
        Task {
            do {
                // TODO: Upload profile image to Firebase Storage when available
                try await authService.updateUserProfile(
                    firstName: firstName,
                    nickname: nickname,
                    age: ageInt,
                    sex: sex,
                    profileImageURL: nil // Will add image upload later
                )
                // Profile is now complete, parent view will handle navigation
                await MainActor.run {
                    isLoading = false
                }
            } catch {
                await MainActor.run {
                    errorMessage = error.localizedDescription
                    isLoading = false
                }
            }
        }
    }
}

#Preview {
    ProfileSetupView(authService: AuthenticationService())
}
