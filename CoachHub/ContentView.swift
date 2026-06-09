//
//  ContentView.swift
//  CoachHub
//
//  No bug fixes needed in this file — it correctly observes authViewModel.isLoggedIn
//  and authViewModel.currentUser?.role to route between screens.
//  The fix that makes routing safe is in AuthViewModel (#2): currentUser is always
//  populated before isLoggedIn becomes true, so the role check here is never on nil.
//

import SwiftUI

struct ContentView: View {
    @StateObject private var authViewModel = AuthViewModel()

    var body: some View {
        Group {
            if authViewModel.isLoading {
                ProgressView("Loading...")
            } else if authViewModel.isLoggedIn {
                if authViewModel.currentUser?.role == "coach" {
                    CoachDashboardView()
                        .environmentObject(authViewModel)
                } else {
                    PlayerDashboardView()
                        .environmentObject(authViewModel)
                }
            } else {
                LoginView()
                    .environmentObject(authViewModel)
            }
        }
    }
}
