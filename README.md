# Linken

**Link with people nearby**

A proximity-based social connection platform that helps you discover and connect with people around you in real-time.

## 🎯 What is Linken?

Linken uses Bluetooth Low Energy (BLE) to show you people nearby in real-time. Like someone? They'll know when you cross paths again and like you back. Match naturally, connect authentically.

## ✨ Features

### 🎯 Discovery
- See people nearby in real-time on radar view
- BLE-based proximity detection
- Accurate distance tracking

### 💫 Connections
- Like anyone for any reason (dating, friends, networking)
- Matches happen when both users like each other
- Natural, low-pressure interactions
- Likes persist across encounters

### 💬 Chat
- Real-time messaging with matches
- Message bubbles with timestamps
- Read receipts

### 📢 Social (Coming in v2.0)
- Post local announcements
- Discover nearby events
- Connect with your community

## 🛠️ Tech Stack

- **Platform:** iOS 17.0+
- **Language:** Swift & SwiftUI
- **Backend:** Firebase (Auth, Firestore)
- **Discovery:** Core Bluetooth (BLE)
- **Authentication:** Google Sign-In

## 📱 Requirements

- Xcode 15.0+
- iOS 17.0+
- Physical iOS device (BLE doesn't work in simulator)
- Firebase project configured

## 🚀 Installation

1. Clone the repository
```bash
git clone https://github.com/yourusername/linken.git
cd linken
```

2. Add your `GoogleService-Info.plist` to the project

3. Configure Firebase:
   - Create Firebase project
   - Enable Authentication (Google)
   - Create Firestore database
   - Add iOS app with bundle ID

4. Build and run on a physical device

## 📐 Architecture

- **Pattern:** MVVM (Model-View-ViewModel)
- **Reactive:** Combine framework
- **Backend:** Firebase (Firestore, Auth)
- **Real-time:** BLE for proximity, Firestore for data sync

## 📊 Version History

### v1.0.0 - Initial Release
- ✅ Google Sign-In authentication
- ✅ Profile setup with photos
- ✅ BLE-based nearby user discovery
- ✅ Like/Match system
- ✅ Real-time chat
- ✅ Match notifications

### v2.0.0 - Linken (In Development)
- 🔄 App rebranded as Linken
- 🔄 Fixed radar positioning
- 🔄 Social shout-out features
- 🔄 Enhanced profiles
- 🔄 Encounter tracking
- 🔄 Custom app icon

## 🎨 Brand

**Name:** Linken
**Tagline:** Link with people nearby
**Colors:** Blue/Teal primary, Coral accent
**Mission:** Enable authentic connections through proximity

## 📄 License

[]

## 📧 Contact

                    [Ryan Biugos (andrew952604@gmail.com)]

---

**Built with ❤️ for connecting people nearby**
