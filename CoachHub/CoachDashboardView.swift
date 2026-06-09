//
//  CoachDashboardView.swift
//  CoachHub
//
//  FIXES APPLIED:
//  #14 Displays teamViewModel.errorMessage when fetch fails (was silently ignored before)
//  #6  (addressed) Teams list refreshes via onDismiss of sheet — existing behaviour preserved
//

import SwiftUI

struct CoachDashboardView: View {
    @EnvironmentObject var authViewModel: AuthViewModel
    @StateObject private var teamViewModel = TeamViewModel()
    @StateObject private var taskViewModel = TaskViewModel()
    @State private var showCreateTeam = false
    @State private var showCreateTask = false
    @State private var showEditProfile = false
    @StateObject private var eventViewModel = EventViewModel()
    @State private var showEventsFor: Team? = nil
    @State private var showCreateEvent = false

    var body: some View {
        NavigationStack {
            Group {
                if teamViewModel.isLoading {
                    ProgressView("Loading teams...")
                } else if !teamViewModel.errorMessage.isEmpty {
                    // FIX #14: surface fetch errors instead of silently failing
                    VStack(spacing: 16) {
                        Image(systemName: "exclamationmark.triangle")
                            .font(.system(size: 50)).foregroundColor(.orange)
                        Text("Could not load teams")
                            .font(.title3).foregroundColor(.gray)
                        Text(teamViewModel.errorMessage)
                            .font(.caption).foregroundColor(.gray)
                            .multilineTextAlignment(.center).padding(.horizontal)
                        Button("Retry") {
                            if let id = authViewModel.currentUser?.id {
                                teamViewModel.fetchCoachTeams(coachId: id)
                            }
                        }
                        .padding(.horizontal, 24).padding(.vertical, 10)
                        .background(Color.blue).foregroundColor(.white).cornerRadius(8)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else if teamViewModel.myTeams.isEmpty {
                    VStack(spacing: 16) {
                        Image(systemName: "person.3")
                            .font(.system(size: 60)).foregroundColor(.gray)
                        Text("No teams yet")
                            .font(.title2).foregroundColor(.gray)
                        Text("Tap + to create your first team")
                            .foregroundColor(.gray).multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    List(teamViewModel.myTeams) { team in
                        TeamCardView(team: team, teamViewModel: teamViewModel, eventViewModel: eventViewModel)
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
                        Button { showEditProfile = true } label: {
                            Image(systemName: "person.crop.circle")
                        }

                        Button { showCreateTask = true } label: {
                            Image(systemName: "checklist")
                        }
                        .disabled(teamViewModel.myTeams.isEmpty)

                        Button { showCreateTeam = true } label: {
                            Image(systemName: "plus")
                        }
                        Button("Log Out") { authViewModel.logout() }
                            .foregroundColor(.red).font(.caption)
                        Button { showCreateEvent = true } label: {
                            Image(systemName: "calendar.badge.plus")
                        }
                        .disabled(teamViewModel.myTeams.isEmpty)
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
            .sheet(isPresented: $showCreateTask) {
                CreateTaskView(taskViewModel: taskViewModel, teams: teamViewModel.myTeams)
                    .environmentObject(authViewModel)
            }
            .sheet(isPresented: $showEditProfile) {
                ProfileEditView()
                    .environmentObject(authViewModel)
            }
            .onAppear {
                if let id = authViewModel.currentUser?.id {
                    teamViewModel.fetchCoachTeams(coachId: id)
                }
            }
            .sheet(isPresented: $showCreateEvent, onDismiss: {
                // events list will refresh on its own onAppear
            }) {
                CreateEventView(
                    eventViewModel: eventViewModel,
                    teamViewModel:  teamViewModel,
                    teams:          teamViewModel.myTeams
                )
                .environmentObject(authViewModel)
            }
        }
    }
}

struct TeamCardView: View {
    let team: Team
    @ObservedObject var teamViewModel: TeamViewModel
    @ObservedObject var eventViewModel: EventViewModel
    @State private var showPending = false
    @State private var showEvents = false

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            AsyncImage(url: URL(string: team.logoURL)) { image in
                image.resizable().scaledToFill()
            } placeholder: {
                Image(systemName: "person.3.fill")
                    .foregroundColor(.gray)
            }
            .frame(width: 52, height: 52)
            .background(Color.gray.opacity(0.12))
            .clipShape(RoundedRectangle(cornerRadius: 10))

            VStack(alignment: .leading, spacing: 8) {
                Text(team.name).font(.headline)
                if !team.description.isEmpty {
                    Text(team.description).font(.caption).foregroundColor(.gray)
                }
                HStack {
                    if !team.ageGroup.isEmpty {
                        Label(team.ageGroup, systemImage: "person.2")
                    }
                    if !team.level.isEmpty {
                        Label(team.level, systemImage: "chart.line.uptrend.xyaxis")
                    }
                }
                .font(.caption)
                .foregroundColor(.gray)

                HStack {
                    Label(team.teamCode, systemImage: "number")
                        .font(.caption).padding(6)
                        .background(Color.blue.opacity(0.1)).cornerRadius(6)
                    Spacer()
                    Button("Events") {
                        eventViewModel.fetchTeamEvents(teamId: team.id)
                        showEvents = true
                    }
                    .font(.caption).foregroundColor(.blue)

                    Button("Pending Requests") {
                        teamViewModel.fetchPendingMembers(teamId: team.id)
                        showPending = true
                    }
                    .font(.caption).foregroundColor(.orange)
                }
            }
        }
        .padding(.vertical, 4)
        .sheet(isPresented: $showPending, onDismiss: {
            teamViewModel.fetchPendingMembers(teamId: team.id)
        }) {
            PendingApprovalsView(team: team, teamViewModel: teamViewModel)
        }
        .sheet(isPresented: $showEvents, onDismiss: {
            eventViewModel.fetchTeamEvents(teamId: team.id)
        }) {
            CoachEventsView(team: team, eventViewModel: eventViewModel)
        }
    }
}
