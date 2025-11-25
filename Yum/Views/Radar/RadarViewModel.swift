//
//  RadarViewModel.swift
//  Linken
//
//  ViewModel for Radar screen - manages BLE and user discovery
//

import Foundation
import Combine

@MainActor
class RadarViewModel: ObservableObject {
    @Published var nearbyUsers: [NearbyUser] = []
    @Published var isScanning = false
    @Published var scanningError: String?
    
    private let bleManager = BLEManager()
    private let authService: AuthenticationService
    private var cancellables = Set<AnyCancellable>()
    
    init(authService: AuthenticationService) {
        self.authService = authService
        setupBindings()
    }
    
    // MARK: - Setup
    
    private func setupBindings() {
        // Observe BLE discovered users
        bleManager.$discoveredUsers
            .map { dictionary in
                Array(dictionary.values)
                    .filter { $0.isActive }
                    .sorted { $0.distance < $1.distance }
            }
            .receive(on: DispatchQueue.main)
            .assign(to: &$nearbyUsers)
        
        // Observe scanning state
        bleManager.$isScanning
            .receive(on: DispatchQueue.main)
            .assign(to: &$isScanning)
    }
    
    // MARK: - Public Methods
    
    /// Start radar (scanning and advertising)
    func startRadar() {
        guard let userId = authService.currentUser?.id else {
            scanningError = "User not authenticated"
            return
        }
        
        // Start advertising current user
        bleManager.startAdvertising(userId: userId)
        
        // Start scanning for nearby users
        bleManager.startScanning()
        
        print("🎯 Radar started for user: \(userId)")
    }
    
    /// Stop radar
    func stopRadar() {
        bleManager.stopScanning()
        bleManager.stopAdvertising()
        print("🛑 Radar stopped")
    }
    
    /// Refresh radar
    func refresh() {
        stopRadar()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            self.startRadar()
        }
    }
    
    /// Get display array (limited to 8 users)
    var displayUsers: [NearbyUser] {
        Array(nearbyUsers.prefix(8))
    }
    
    /// Get count of nearby users
    var nearbyCount: Int {
        nearbyUsers.count
    }
}
