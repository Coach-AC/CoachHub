//
//  ContentView.swift
//  CoachHub
//
//  Created by Air AC on 2026/5/17.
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
