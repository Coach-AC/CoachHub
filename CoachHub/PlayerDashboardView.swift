//
//  PlayerDashboardView.swift
//  CoachHub
//
//  FIXES APPLIED:
//  #14 Displays teamViewModel.errorMessage when fetch fails (was silently ignored before)
//

import SwiftUI

struct PlayerDashboardView: View {
    @EnvironmentObject var authViewModel: AuthViewModel
    @StateObject private var teamViewModel = TeamViewModel()
    @StateObject private var taskViewModel = TaskViewModel()
    @StateObject private var eventViewModel = EventViewModel()
    @State private var showJoinTeam = false
    @State private var showEditProfile = false
    @State private var taskErrorMessage = ""

    var body: some View {
        NavigationStack {
            Group {
                if teamViewModel.isLoading {
                    ProgressView("Loading teams...")
                } else if !teamViewModel.errorMessage.isEmpty {
                    // FIX #14: surface fetch errors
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
                                teamViewModel.fetchPlayerTeams(playerId: id)
                            }
                        }
                        .padding(.horizontal, 24).padding(.vertical, 10)
                        .background(Color.blue).foregroundColor(.white).cornerRadius(8)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else if teamViewModel.myTeams.isEmpty {
                    VStack(spacing: 16) {
                        Image(systemName: "sportscourt")
                            .font(.system(size: 60)).foregroundColor(.gray)
                        Text("No teams yet")
                            .font(.title2).foregroundColor(.gray)
                        Text("Ask your coach for a team code, then tap + to join")
                            .foregroundColor(.gray)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    List {
                        Section("Tasks") {
                            if !taskErrorMessage.isEmpty {
                                Text(taskErrorMessage)
                                    .font(.caption)
                                    .foregroundColor(.red)
                            }

                            if taskViewModel.isLoading {
                                HStack {
                                    Spacer()
                                    ProgressView("Loading tasks...")
                                    Spacer()
                                }
                            } else if !taskViewModel.errorMessage.isEmpty {
                                VStack(alignment: .leading, spacing: 8) {
                                    Text("Could not load tasks")
                                        .font(.headline)
                                    Text(taskViewModel.errorMessage)
                                        .font(.caption)
                                        .foregroundColor(.gray)
                                    Button("Retry") {
                                        refreshTasks()
                                    }
                                    .font(.caption)
                                }
                            } else if taskViewModel.tasks.isEmpty {
                                Text("No tasks assigned yet")
                                    .foregroundColor(.gray)
                            } else {
                                ForEach(taskViewModel.tasks) { task in
                                    PlayerTaskRow(
                                        task: task,
                                        playerId: authViewModel.currentUser?.id ?? "",
                                        onMarkDone: { markTaskDone(task) }
                                    )
                                }
                            }
                        }

                        Section("Events") {
                            if eventViewModel.isLoading {
                                HStack { Spacer(); ProgressView(); Spacer() }
                            } else if eventViewModel.events.isEmpty {
                                Text("No upcoming events").foregroundColor(.gray).font(.caption)
                            } else {
                                ForEach(eventViewModel.events) { event in
                                    PlayerEventRow(
                                        event:       event,
                                        playerId:    authViewModel.currentUser?.id ?? "",
                                        playerName:  authViewModel.currentUser?.name ?? "",
                                        eventViewModel: eventViewModel
                                    )
                                }
                            }
                        }
                        
                        Section("Teams") {
                            ForEach(teamViewModel.myTeams) { team in
                                HStack(spacing: 12) {
                                    AsyncImage(url: URL(string: team.logoURL)) { image in
                                        image.resizable().scaledToFill()
                                    } placeholder: {
                                        Image(systemName: "person.3.fill")
                                            .foregroundColor(.gray)
                                    }
                                    .frame(width: 44, height: 44)
                                    .background(Color.gray.opacity(0.12))
                                    .clipShape(RoundedRectangle(cornerRadius: 9))

                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(team.name).font(.headline)
                                        Text("Coach: \(team.coachName)").font(.caption).foregroundColor(.gray)
                                        if !team.ageGroup.isEmpty || !team.level.isEmpty {
                                            Text([team.ageGroup, team.level].filter { !$0.isEmpty }.joined(separator: " • "))
                                                .font(.caption)
                                                .foregroundColor(.gray)
                                        }
                                    }
                                }
                                .padding(.vertical, 4)
                            }
                        }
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
                    teamViewModel.fetchPlayerTeams(playerId: id) {
                        refreshTasks()
                        refreshEvents()
                    }
                }
            }){
                JoinTeamView(teamViewModel: teamViewModel)
                    .environmentObject(authViewModel)
            }
            .sheet(isPresented: $showEditProfile) {
                ProfileEditView()
                    .environmentObject(authViewModel)
            }
            .onAppear {
                if let id = authViewModel.currentUser?.id {
                    teamViewModel.fetchPlayerTeams(playerId: id) {
                        refreshTasks()
                        refreshEvents()
                    }
                }
            }
        }
    }

    private func refreshTasks() {
        guard let playerId = authViewModel.currentUser?.id else {
            return
        }

        taskViewModel.fetchPlayerTasks(playerId: playerId, teams: teamViewModel.myTeams)
    }
    private func refreshEvents() {
        guard let playerId = authViewModel.currentUser?.id else { return }
        eventViewModel.fetchPlayerEvents(playerId: playerId, teams: teamViewModel.myTeams)
        let eventIds = eventViewModel.events.map(\.id)
        if !eventIds.isEmpty {
            eventViewModel.fetchPlayerResponses(playerId: playerId, eventIds: eventIds)
        }
    }
    private func markTaskDone(_ task: TrainingTask) {
        guard let playerId = authViewModel.currentUser?.id else {
            return
        }


        taskErrorMessage = ""
        taskViewModel.markTaskDone(taskId: task.id, playerId: playerId) { error in
            if let error {
                taskErrorMessage = error
            }
        }
    }
}

struct PlayerTaskRow: View {
    let task: TrainingTask
    let playerId: String
    let onMarkDone: () -> Void

    private var isDone: Bool {
        task.isCompleted(by: playerId)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(task.title)
                        .font(.headline)
                    Text(task.teamName)
                        .font(.caption)
                        .foregroundColor(.gray)
                }
                Spacer()
                if isDone {
                    Label("Done", systemImage: "checkmark.circle.fill")
                        .font(.caption)
                        .foregroundColor(.green)
                }
            }

            if let url = URL(string: task.videoURL) {
                Link(destination: url) {
                    Label("Open video", systemImage: "play.rectangle")
                        .font(.caption)
                }
            }

            HStack {
                Label(task.deadline.formatted(date: .abbreviated, time: .shortened), systemImage: "calendar")
                    .font(.caption)
                    .foregroundColor(.gray)
                Spacer()
                Button(isDone ? "Completed" : "Mark Done") {
                    onMarkDone()
                }
                .disabled(isDone)
                .font(.caption)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(isDone ? Color.gray.opacity(0.2) : Color.green)
                .foregroundColor(isDone ? .gray : .white)
                .cornerRadius(8)
            }
        }
        .padding(.vertical, 6)
    }
}
