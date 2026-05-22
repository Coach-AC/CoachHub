//
//  PlayerDashboardView.swift
//  CoachHub
//
//  Created by Air AC on 2026/5/19.
//

import SwiftUI

struct PlayerDashboardView: View {
    @EnvironmentObject var authViewModel: AuthViewModel
    @StateObject private var teamViewModel = TeamViewModel()
    @State private var showJoinTeam = false

    var body: some View {
        NavigationView {
            Group {
                if teamViewModel.isLoading {
                    ProgressView("Loading teams...")
                } else if teamViewModel.myTeams.isEmpty {
                    VStack(spacing: 16) {
                        Image(systemName: "sportscourt")
                            .font(.system(size: 60)).foregroundColor(.gray)
                        Text("No teams yet").font(.title2).foregroundColor(.gray)
                        Text("Ask your coach for a team code, then tap + to join")
                            .foregroundColor(.gray).multilineTextAlignment(.center).padding(.horizontal)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    List(teamViewModel.myTeams) { team in
                        VStack(alignment: .leading, spacing: 4) {
                            Text(team.name).font(.headline)
                            Text("Coach: \(team.coachName)").font(.caption).foregroundColor(.gray)
                        }
                        .padding(.vertical, 4)
                    }
                }
            }
            .navigationTitle("My Teams")
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Text("👋 \(authViewModel.currentUser?.name ?? "")")
                        .font(.caption).foregroundColor(.gray)
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    HStack {
                        Button { showJoinTeam = true } label: {
                            Image(systemName: "plus")
                        }
                        Button("Log Out") { authViewModel.logout() }
                            .foregroundColor(.red).font(.caption)
                    }
                }
            }
            .sheet(isPresented: $showJoinTeam, onDismiss: {
                if let id = authViewModel.currentUser?.id {
                    teamViewModel.fetchPlayerTeams(playerId: id)
                }
            }) {
                JoinTeamView(teamViewModel: teamViewModel)
                    .environmentObject(authViewModel)
            }
            .onAppear {
                if let id = authViewModel.currentUser?.id {
                    teamViewModel.fetchPlayerTeams(playerId: id)
                }
            }
        }
    }
}
