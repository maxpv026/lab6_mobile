//
//  lab6FallDetectorApp.swift
//  lab6FallDetector
//
//  Created by Максим Пивоваров on 22.11.2025.
//

import SwiftUI
import FirebaseCore

// Створюємо адаптер, який керує запуском Firebase
class AppDelegate: NSObject, UIApplicationDelegate {
  func application(_ application: UIApplication,
                   didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey : Any]? = nil) -> Bool {
    FirebaseApp.configure()
    return true
  }
}

@main
struct lab6FallDetectorApp: App {
    // Підключаємо адаптер
    @UIApplicationDelegateAdaptor(AppDelegate.self) var delegate

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}
