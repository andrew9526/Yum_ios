//
//  NearbyUser.swift
//  Linken
//
//  Model for nearby users discovered via BLE
//

import Foundation

struct NearbyUser: Identifiable, Equatable {
    let id: String // User's UID from Firestore
    var user: User
    var distance: Double // Approximate distance in meters
    var rssi: Int // Signal strength (dBm)
    var lastSeen: Date
    var angle: Double // Position on radar (0-360 degrees)
    
    // Calculate distance category for UI
    var distanceCategory: DistanceCategory {
        switch distance {
        case 0..<10:
            return .veryClose
        case 10..<30:
            return .close
        case 30..<60:
            return .medium
        case 60..<100:
            return .far
        default:
            return .veryFar
        }
    }
    
    // Check if user is still nearby (seen in last 10 seconds)
    var isActive: Bool {
        Date().timeIntervalSince(lastSeen) < 10
    }
    
    // MARK: - Equatable Conformance
    
    static func == (lhs: NearbyUser, rhs: NearbyUser) -> Bool {
        // Compare by id, distance, and angle for positioning purposes
        lhs.id == rhs.id &&
        lhs.distance == rhs.distance &&
        lhs.angle == rhs.angle
    }
}

enum DistanceCategory {
    case veryClose  // 0-10m
    case close      // 10-30m
    case medium     // 30-60m
    case far        // 60-100m
    case veryFar    // 100m+
    
    var displayText: String {
        switch self {
        case .veryClose: return "Very close"
        case .close: return "Close"
        case .medium: return "Nearby"
        case .far: return "Far"
        case .veryFar: return "Very far"
        }
    }
    
    var color: String {
        switch self {
        case .veryClose: return "green"
        case .close: return "blue"
        case .medium: return "orange"
        case .far: return "red"
        case .veryFar: return "gray"
        }
    }
}
