//
//  LinkenApp.swift
//  Linken
//
//  Created by Ryan Andrew Biugos on 10/30/25.
//

import SwiftUI
import FirebaseCore

@main
struct LinkenApp: App {
    
    // Initialize Firebase when app launches
    init() {
        FirebaseApp.configure()
    }
    
    var body: some Scene {
        WindowGroup {
            LoginView()  // Changed from ContentView() to LoginView()
                .preferredColorScheme(.light)
        }
    }
}
