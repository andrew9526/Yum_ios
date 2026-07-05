//
//  BLEManager.swift
//  Linken
//
//  Manages Bluetooth Low Energy device discovery and advertising
//

import Foundation
import CoreBluetooth
import Combine
import FirebaseFirestore

class BLEManager: NSObject, ObservableObject {
    // Published properties for UI updates
    @Published var discoveredUsers: [String: NearbyUser] = [:] // Key: User ID
    @Published var isScanning = false
    @Published var isAdvertising = false
    @Published var bluetoothState: CBManagerState = .unknown
    
    // BLE components
    private var centralManager: CBCentralManager!
    private var peripheralManager: CBPeripheralManager!
    
    // Firestore
    private let db = Firestore.firestore()
    
    // Connected peripherals for reading characteristics
    private var connectedPeripherals: [CBPeripheral] = []
    private var peripheralUserIDs: [UUID: String] = [:] // Map peripheral UUID to user ID
    
    // Service and Characteristic UUIDs (must be unique for your app)
    private let serviceUUID = CBUUID(string: "A1B2C3D4-E5F6-7890-1234-567890ABCDEF")
    private let characteristicUUID = CBUUID(string: "B2C3D4E5-F678-9012-3456-7890ABCDEF01")
    
    // Current user info
    private var currentUserId: String?
    
    // Timer for cleaning up stale discoveries
    private var cleanupTimer: Timer?
    
    override init() {
        super.init()
        
        // Initialize Central Manager (for scanning)
        centralManager = CBCentralManager(delegate: self, queue: nil)
        
        // Initialize Peripheral Manager (for advertising)
        peripheralManager = CBPeripheralManager(delegate: self, queue: nil)
    }
    
    // MARK: - Public Methods
    
    /// Start advertising current user's presence
    func startAdvertising(userId: String) {
        self.currentUserId = userId
        
        guard peripheralManager.state == .poweredOn else {
            print("⚠️ Bluetooth not ready for advertising")
            return
        }
        
        // Create service with user ID in characteristic
        let service = CBMutableService(type: serviceUUID, primary: true)
        let characteristic = CBMutableCharacteristic(
            type: characteristicUUID,
            properties: [.read],
            value: userId.data(using: .utf8),
            permissions: [.readable]
        )
        service.characteristics = [characteristic]
        
        // Add service
        peripheralManager.add(service)
        
        // Start advertising
        let advertisementData: [String: Any] = [
            CBAdvertisementDataServiceUUIDsKey: [serviceUUID],
            CBAdvertisementDataLocalNameKey: "Linken-\(userId.prefix(8))"
        ]
        peripheralManager.startAdvertising(advertisementData)
        
        isAdvertising = true
        print("✅ Started advertising as: \(userId)")
    }
    
    /// Stop advertising
    func stopAdvertising() {
        peripheralManager.stopAdvertising()
        isAdvertising = false
        print("🛑 Stopped advertising")
    }
    
    /// Start scanning for nearby users
    func startScanning() {
        guard centralManager.state == .poweredOn else {
            print("⚠️ Bluetooth not ready for scanning")
            return
        }
        
        centralManager.scanForPeripherals(
            withServices: [serviceUUID],
            options: [CBCentralManagerScanOptionAllowDuplicatesKey: true]
        )
        
        isScanning = true
        startCleanupTimer()
        print("🔍 Started scanning for nearby users")
    }
    
    /// Stop scanning
    func stopScanning() {
        centralManager.stopScan()
        isScanning = false
        stopCleanupTimer()
        print("🛑 Stopped scanning")
    }
    
    /// Get user by ID from discovered users
    func getUser(by id: String) -> NearbyUser? {
        return discoveredUsers[id]
    }
    
    // MARK: - Private Methods
    
    /// Start timer to clean up stale discoveries
    private func startCleanupTimer() {
        cleanupTimer = Timer.scheduledTimer(withTimeInterval: 5.0, repeats: true) { [weak self] _ in
            self?.cleanupStaleUsers()
        }
    }
    
    /// Stop cleanup timer
    private func stopCleanupTimer() {
        cleanupTimer?.invalidate()
        cleanupTimer = nil
    }
    
    /// Remove users not seen recently
    private func cleanupStaleUsers() {
        let now = Date()
        discoveredUsers = discoveredUsers.filter { _, user in
            now.timeIntervalSince(user.lastSeen) < 10 // Keep users seen in last 10 seconds
        }
    }
    
    /// Calculate approximate distance from RSSI
    /// Formula: distance = 10 ^ ((txPower - RSSI) / (10 * n))
    /// where n = path loss exponent (typically 2-4)
    private func calculateDistance(rssi: Int) -> Double {
        let txPower = -59 // Measured power at 1 meter (typical value)
        let n = 2.0 // Path loss exponent (2 = free space)
        
        if rssi == 0 {
            return -1.0 // Invalid
        }
        
        let ratio = Double(txPower - rssi) / (10.0 * n)
        let distance = pow(10.0, ratio)
        
        return min(max(distance, 0), 100) // Clamp between 0-100m
    }
    
    /// Generate random angle for user position on radar
    private func generateRandomAngle() -> Double {
        return Double.random(in: 0..<360)
    }
    
    /// Fetch user profile from Firestore
    private func fetchUserProfile(userId: String) async -> User? {
        do {
            let document = try await db.collection("users").document(userId).getDocument()
            
            if let data = document.data() {
                let user = User(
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
                print("✅ Fetched user profile: \(user.nickname)")
                return user
            }
        } catch {
            print("❌ Error fetching user profile: \(error.localizedDescription)")
        }
        return nil
    }
}

// MARK: - CBCentralManagerDelegate

extension BLEManager: CBCentralManagerDelegate {
    func centralManagerDidUpdateState(_ central: CBCentralManager) {
        bluetoothState = central.state
        
        switch central.state {
        case .poweredOn:
            print("✅ Bluetooth is powered on")
        case .poweredOff:
            print("⚠️ Bluetooth is powered off")
        case .unauthorized:
            print("⚠️ Bluetooth unauthorized")
        case .unsupported:
            print("⚠️ Bluetooth not supported")
        default:
            print("⚠️ Bluetooth state: \(central.state.rawValue)")
        }
    }
    
    func centralManager(_ central: CBCentralManager, didDiscover peripheral: CBPeripheral, advertisementData: [String: Any], rssi RSSI: NSNumber) {
        // Extract user ID hint from advertisement
        guard let localName = advertisementData[CBAdvertisementDataLocalNameKey] as? String,
              localName.hasPrefix("Linken-") else {
            return
        }
        
        let rssiValue = RSSI.intValue
        let distance = calculateDistance(rssi: rssiValue)
        
        // Skip if already connected or connecting
        guard !connectedPeripherals.contains(where: { $0.identifier == peripheral.identifier }) else {
            // Update existing user's distance
            if let userId = peripheralUserIDs[peripheral.identifier],
               var existingUser = discoveredUsers[userId] {
                existingUser.rssi = rssiValue
                existingUser.distance = distance
                existingUser.lastSeen = Date()
                discoveredUsers[userId] = existingUser
            }
            return
        }
        
        // Connect to peripheral to read full user ID
        peripheral.delegate = self
        connectedPeripherals.append(peripheral)
        centralManager.connect(peripheral, options: nil)
        
        // Store temporary RSSI data for this peripheral
        peripheralUserIDs[peripheral.identifier] = "pending_\(rssiValue)_\(distance)"
    }
    
    func centralManager(_ central: CBCentralManager, didConnect peripheral: CBPeripheral) {
        print("✅ Connected to peripheral: \(peripheral.identifier)")
        // Discover services
        peripheral.discoverServices([serviceUUID])
    }
    
    func centralManager(_ central: CBCentralManager, didFailToConnect peripheral: CBPeripheral, error: Error?) {
        print("❌ Failed to connect to peripheral: \(error?.localizedDescription ?? "unknown")")
        connectedPeripherals.removeAll { $0.identifier == peripheral.identifier }
        peripheralUserIDs.removeValue(forKey: peripheral.identifier)
    }
    
    func centralManager(_ central: CBCentralManager, didDisconnectPeripheral peripheral: CBPeripheral, error: Error?) {
        print("🔌 Disconnected from peripheral")
        connectedPeripherals.removeAll { $0.identifier == peripheral.identifier }
    }
}

// MARK: - CBPeripheralManagerDelegate

extension BLEManager: CBPeripheralManagerDelegate {
    func peripheralManagerDidUpdateState(_ peripheral: CBPeripheralManager) {
        switch peripheral.state {
        case .poweredOn:
            print("✅ Peripheral manager powered on")
        case .poweredOff:
            print("⚠️ Peripheral manager powered off")
        default:
            print("⚠️ Peripheral manager state: \(peripheral.state.rawValue)")
        }
    }
    
    func peripheralManagerDidStartAdvertising(_ peripheral: CBPeripheralManager, error: Error?) {
        if let error = error {
            print("❌ Error advertising: \(error.localizedDescription)")
        } else {
            print("✅ Successfully started advertising")
        }
    }
}

// MARK: - CBPeripheralDelegate

extension BLEManager: CBPeripheralDelegate {
    func peripheral(_ peripheral: CBPeripheral, didDiscoverServices error: Error?) {
        if let error = error {
            print("❌ Error discovering services: \(error.localizedDescription)")
            return
        }
        
        guard let services = peripheral.services else { return }
        
        for service in services {
            if service.uuid == serviceUUID {
                // Discover characteristics for our service
                peripheral.discoverCharacteristics([characteristicUUID], for: service)
            }
        }
    }
    
    func peripheral(_ peripheral: CBPeripheral, didDiscoverCharacteristicsFor service: CBService, error: Error?) {
        if let error = error {
            print("❌ Error discovering characteristics: \(error.localizedDescription)")
            return
        }
        
        guard let characteristics = service.characteristics else { return }
        
        for characteristic in characteristics {
            if characteristic.uuid == characteristicUUID {
                // Read the user ID from characteristic
                peripheral.readValue(for: characteristic)
            }
        }
    }
    
    func peripheral(_ peripheral: CBPeripheral, didUpdateValueFor characteristic: CBCharacteristic, error: Error?) {
        if let error = error {
            print("❌ Error reading characteristic: \(error.localizedDescription)")
            return
        }
        
        guard let data = characteristic.value,
              let userId = String(data: data, encoding: .utf8) else {
            print("❌ Invalid user ID data")
            return
        }
        
        // Skip if it's current user
        guard userId != currentUserId else {
            centralManager.cancelPeripheralConnection(peripheral)
            return
        }
        
        print("✅ Read full user ID: \(userId)")
        
        // Get RSSI and distance from temporary storage
        let tempData = peripheralUserIDs[peripheral.identifier] ?? ""
        let components = tempData.components(separatedBy: "_")
        let rssiValue = Int(components.dropFirst().first ?? "-60") ?? -60
        let distance = Double(components.last ?? "10") ?? 10.0
        
        // Store user ID mapping
        peripheralUserIDs[peripheral.identifier] = userId
        
        // Disconnect - we have what we need
        centralManager.cancelPeripheralConnection(peripheral)
        
        // Fetch user profile from Firestore
        Task {
            if let user = await fetchUserProfile(userId: userId) {
                let nearbyUser = NearbyUser(
                    id: userId,
                    user: user,
                    distance: distance,
                    rssi: rssiValue,
                    lastSeen: Date(),
                    angle: generateRandomAngle()
                )
                
                await MainActor.run {
                    self.discoveredUsers[userId] = nearbyUser
                    print("📍 Discovered: \(user.nickname) (\(user.age), \(user.sex)) at ~\(String(format: "%.1f", distance))m")
                }
            } else {
                print("❌ Failed to fetch user profile for: \(userId)")
            }
        }
    }
}
