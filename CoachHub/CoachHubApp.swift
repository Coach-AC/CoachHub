//
//  CoachHubApp.swift
//  CoachHub
//
//  FIXES APPLIED:
//  #8  Removed the outer NavigationStack that was double-wrapping every child view's own NavigationView,
//      causing double nav bars and broken back-button behaviour.
//      Child views (LoginView, CoachDashboardView, PlayerDashboardView) each own their own
//      NavigationView / NavigationStack — that's the correct pattern for sheet-based navigation.
//

import SwiftUI
import FirebaseCore

class AppDelegate: NSObject, UIApplicationDelegate {
    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        FirebaseApp.configure()
        return true
    }
}

@main
struct CoachHubApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) var delegate

    var body: some Scene {
        WindowGroup {
            // FIX #8: No outer NavigationStack — child views manage their own navigation
            ContentView()
        }
    }
}
