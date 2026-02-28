//
//  auto_shutdownApp.swift
//  auto-shutdown
//
//  Created by José Manuel Rives on 17/8/25.
//

import SwiftUI

@main
struct auto_shutdownApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .defaultSize(width: 320, height: 190)
        .windowResizability(.contentSize)
    }
}
