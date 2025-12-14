//
//  RadarPositioning.swift
//  Linken
//
//  Created by Ryan Andrew Biugos on 12/14/25.
//

//
//  RadarPositioning.swift
//  Linken
//
//  Smart positioning algorithm to prevent user dot overlaps on radar
//

import Foundation
import CoreGraphics

struct RadarPositioning {
    
    // MARK: - Configuration
    
    /// Radar dimensions
    static let radarRadius: CGFloat = 150 // Radar is 300x300, radius is 150
    static let centerPoint = CGPoint(x: 150, y: 150)
    
    /// User dot size
    static let dotRadius: CGFloat = 18 // Dot is 36x36, radius is 18
    
    /// Minimum distance between dots to prevent overlap
    static let minSeparation: CGFloat = 45 // Gives some padding
    
    /// Number of zones around the radar
    static let numberOfZones = 12 // Divides radar into 12 sections (30° each)
    
    // MARK: - Zone-Based Positioning
    
    /// Assign users to zones based on their angle and distance
    /// This prevents overlapping while maintaining relative positioning
    static func calculatePositions(for users: [NearbyUser], maxDisplayCount: Int = 8) -> [String: CGPoint] {
        var positions: [String: CGPoint] = [:]
        
        // Limit to max display count
        let usersToShow = Array(users.prefix(maxDisplayCount))
        
        // Group users by distance rings
        let rings = organizeIntoRings(users: usersToShow)
        
        // Assign positions for each ring
        for (ringIndex, ringUsers) in rings.enumerated() {
            let ringPositions = positionUsersInRing(
                users: ringUsers,
                ringIndex: ringIndex,
                totalRings: rings.count
            )
            positions.merge(ringPositions) { (_, new) in new }
        }
        
        return positions
    }
    
    // MARK: - Ring Organization
    
    private static func organizeIntoRings(users: [NearbyUser]) -> [[NearbyUser]] {
        // Define ring boundaries (in meters)
        let ringBoundaries: [Double] = [0, 20, 40, 60, 100]
        
        var rings: [[NearbyUser]] = Array(repeating: [], count: ringBoundaries.count - 1)
        
        for user in users {
            // Find which ring this user belongs to
            for i in 0..<ringBoundaries.count - 1 {
                if user.distance >= ringBoundaries[i] && user.distance < ringBoundaries[i + 1] {
                    rings[i].append(user)
                    break
                }
            }
        }
        
        // Remove empty rings
        return rings.filter { !$0.isEmpty }
    }
    
    // MARK: - Ring Positioning
    
    private static func positionUsersInRing(users: [NearbyUser], ringIndex: Int, totalRings: Int) -> [String: CGPoint] {
        var positions: [String: CGPoint] = [:]
        
        // Calculate ring radius (distance from center)
        let ringRadius = calculateRingRadius(ringIndex: ringIndex, totalRings: totalRings)
        
        // Sort users by their original angle
        let sortedUsers = users.sorted { $0.angle < $1.angle }
        
        // Distribute users evenly around the ring
        let angleStep = 360.0 / Double(max(users.count, 4)) // Minimum 4 positions
        
        for (index, user) in sortedUsers.enumerated() {
            // Calculate angle for this user (evenly distributed)
            let angle = Double(index) * angleStep
            let angleRadians = angle * .pi / 180
            
            // Calculate position
            let x = centerPoint.x + ringRadius * cos(angleRadians)
            let y = centerPoint.y + ringRadius * sin(angleRadians)
            
            positions[user.id] = CGPoint(x: x, y: y)
        }
        
        return positions
    }
    
    private static func calculateRingRadius(ringIndex: Int, totalRings: Int) -> CGFloat {
        // Distribute rings evenly from center to edge
        let minRadius: CGFloat = 50 // Closest ring
        let maxRadius: CGFloat = 140 // Farthest ring (keep away from edge)
        
        let step = (maxRadius - minRadius) / CGFloat(max(totalRings - 1, 1))
        return minRadius + (step * CGFloat(ringIndex))
    }
    
    // MARK: - Collision Detection & Adjustment
    
    /// Check if two positions would cause overlapping dots
    static func wouldOverlap(pos1: CGPoint, pos2: CGPoint) -> Bool {
        let distance = sqrt(pow(pos2.x - pos1.x, 2) + pow(pos2.y - pos1.y, 2))
        return distance < minSeparation
    }
    
    /// Adjust position to avoid overlap
    static func adjustPosition(_ position: CGPoint, avoiding others: [CGPoint]) -> CGPoint {
        var adjustedPosition = position
        var attempts = 0
        let maxAttempts = 8
        
        while attempts < maxAttempts {
            var hasOverlap = false
            
            for otherPos in others {
                if wouldOverlap(pos1: adjustedPosition, pos2: otherPos) {
                    hasOverlap = true
                    // Move slightly in a different direction
                    let angle = Double(attempts) * 45.0 * .pi / 180 // Try different angles
                    adjustedPosition.x += cos(angle) * 10
                    adjustedPosition.y += sin(angle) * 10
                    break
                }
            }
            
            if !hasOverlap {
                break
            }
            
            attempts += 1
        }
        
        // Ensure position stays within radar bounds
        return clampToRadar(adjustedPosition)
    }
    
    /// Ensure position stays within radar circle
    static func clampToRadar(_ position: CGPoint) -> CGPoint {
        let dx = position.x - centerPoint.x
        let dy = position.y - centerPoint.y
        let distance = sqrt(dx * dx + dy * dy)
        
        if distance > radarRadius - dotRadius {
            // Point is outside radar, bring it back
            let angle = atan2(dy, dx)
            let maxDistance = radarRadius - dotRadius - 5 // 5pt padding
            
            return CGPoint(
                x: centerPoint.x + cos(angle) * maxDistance,
                y: centerPoint.y + sin(angle) * maxDistance
            )
        }
        
        return position
    }
    
    // MARK: - Alternative: Grid-Based Positioning
    
    /// Position users on a predefined grid to guarantee no overlaps
    static func calculateGridPositions(for users: [NearbyUser], maxDisplayCount: Int = 8) -> [String: CGPoint] {
        var positions: [String: CGPoint] = [:]
        
        // Define grid positions (8 slots around center)
        let gridSlots: [CGPoint] = [
            CGPoint(x: 150, y: 50),   // Top
            CGPoint(x: 212, y: 88),   // Top-right
            CGPoint(x: 250, y: 150),  // Right
            CGPoint(x: 212, y: 212),  // Bottom-right
            CGPoint(x: 150, y: 250),  // Bottom
            CGPoint(x: 88, y: 212),   // Bottom-left
            CGPoint(x: 50, y: 150),   // Left
            CGPoint(x: 88, y: 88)     // Top-left
        ]
        
        let usersToShow = Array(users.prefix(min(maxDisplayCount, gridSlots.count)))
        
        // Sort by distance (closest first)
        let sortedUsers = usersToShow.sorted { $0.distance < $1.distance }
        
        // Assign each user to a grid slot
        for (index, user) in sortedUsers.enumerated() {
            positions[user.id] = gridSlots[index]
        }
        
        return positions
    }
    
    // MARK: - Smooth Transitions
    
    /// Calculate smooth transition from old position to new position
    static func interpolatePosition(from oldPos: CGPoint?, to newPos: CGPoint, progress: CGFloat) -> CGPoint {
        guard let oldPos = oldPos else { return newPos }
        
        return CGPoint(
            x: oldPos.x + (newPos.x - oldPos.x) * progress,
            y: oldPos.y + (newPos.y - oldPos.y) * progress
        )
    }
    
    // MARK: - Distance-Based Scaling
    
    /// Scale distance in meters to radar pixels
    static func scaleDistance(_ distanceInMeters: Double) -> CGFloat {
        // Scale: 100m = 140 pixels (edge of radar)
        let maxDistance: Double = 100
        let maxRadius: CGFloat = 140
        
        let scaled = CGFloat(min(distanceInMeters / maxDistance, 1.0)) * maxRadius
        return max(scaled, 30) // Minimum 30px from center
    }
    
    // MARK: - Angle Normalization
    
    /// Normalize angle to 0-360 range
    static func normalizeAngle(_ angle: Double) -> Double {
        var normalized = angle.truncatingRemainder(dividingBy: 360)
        if normalized < 0 {
            normalized += 360
        }
        return normalized
    }
}

// MARK: - RadarPosition Helper

struct RadarPosition {
    let point: CGPoint
    let angle: Double
    let distance: CGFloat
    
    init(point: CGPoint) {
        self.point = point
        
        let dx = point.x - RadarPositioning.centerPoint.x
        let dy = point.y - RadarPositioning.centerPoint.y
        
        self.distance = sqrt(dx * dx + dy * dy)
        self.angle = atan2(dy, dx) * 180 / .pi
    }
}
