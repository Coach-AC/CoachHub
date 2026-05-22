//
//  CoachDashboardView.swift
//  CoachHub
//
//  Created by Air AC on 2026/5/19.
//

import SwiftUI

struct CoachDashboardView: View {
    @EnvironmentObject var authViewModel: AuthViewModel
    @StateObject private var teamViewModel = TeamViewModel()
    @State private var showCreateTeam = false

    var body: some View {
        NavigationView {
            Group {
                if teamViewModel.isLoading {
                    ProgressView("Loading teams...")
                } else if teamViewModel.myTeams.isEmpty {
                    VStack(spacing: 16) {
                        Image(systemName: "person.3")
                            .font(.system(size: 60)).foregroundColor(.gray)
                        Text("No teams yet").font(.title2).foregroundColor(.gray)
                        Text("Tap + to create your first team")
                            .foregroundColor(.gray).multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    List(teamViewModel.myTeams) { team in
                        TeamCardView(team: team, teamViewModel: teamViewModel)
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
                        Button { showCreateTeam = true } label: {
                            Image(systemName: "plus")
                        }
                        Button("Log Out") { authViewModel.logout() }
                            .foregroundColor(.red).font(.caption)
                    }
                }
            }
            .sheet(isPresented: $showCreateTeam, onDismiss: {
                if let id = authViewModel.currentUser?.id {
                    teamViewModel.fetchCoachTeams(coachId: id)
                }
            }) {
                CreateTeamView(teamViewModel: teamViewModel)
                    .environmentObject(authViewModel)
            }
            .onAppear {
                if let id = authViewModel.currentUser?.id {
                    teamViewModel.fetchCoachTeams(coachId: id)
                }
            }
        }
    }
}

struct TeamCardView: View {
    let team: Team
    @ObservedObject var teamViewModel: TeamViewModel
    @State private var showPending = false

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(team.name).font(.headline)
            if !team.description.isEmpty {
                Text(team.description).font(.caption).foregroundColor(.gray)
            }
            HStack {
                Label(team.teamCode, systemImage: "number")
                    .font(.caption).padding(6)
                    .background(Color.blue.opacity(0.1)).cornerRadius(6)
                Spacer()
                Button("Pending Requests") {
                    teamViewModel.fetchPendingMembers(teamId: team.id)
                    showPending = true
                }
                .font(.caption).foregroundColor(.orange)
            }
        }
        .padding(.vertical, 4)
        .sheet(isPresented: $showPending) {
            PendingApprovalsView(team: team, teamViewModel: teamViewModel)
        }
    }
}
