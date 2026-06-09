//
//  CreateTaskView.swift
//  CoachHub
//

import SwiftUI

struct CreateTaskView: View {
    @EnvironmentObject var authViewModel: AuthViewModel
    @ObservedObject var taskViewModel: TaskViewModel
    @Environment(\.dismiss) private var dismiss

    let teams: [Team]

    @State private var selectedTeamId = ""
    @State private var selectedPlayerId = "all"
    @State private var title = ""
    @State private var videoURL = ""
    @State private var deadline = Date().addingTimeInterval(86_400)
    @State private var errorMessage = ""
    @State private var isSaving = false

    private var selectedTeam: Team? {
        teams.first { $0.id == selectedTeamId } ?? teams.first
    }

    private var selectedPlayer: TeamMember? {
        taskViewModel.approvedPlayers.first { $0.userId == selectedPlayerId }
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Task") {
                    TextField("Task description", text: $title, axis: .vertical)
                        .lineLimit(2...5)
                    TextField("Video URL", text: $videoURL)
                        .keyboardType(.URL)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    DatePicker("Deadline", selection: $deadline, displayedComponents: [.date, .hourAndMinute])
                }

                Section("Assignment") {
                    Picker("Team", selection: $selectedTeamId) {
                        ForEach(teams) { team in
                            Text(team.name).tag(team.id)
                        }
                    }

                    Picker("Player", selection: $selectedPlayerId) {
                        Text("Entire team").tag("all")
                        ForEach(taskViewModel.approvedPlayers) { player in
                            Text(player.userName).tag(player.userId)
                        }
                    }
                }

                if !errorMessage.isEmpty {
                    Section {
                        Text(errorMessage)
                            .foregroundColor(.red)
                    }
                }
            }
            .navigationTitle("New Task")
            .navigationBarItems(
                leading: Button("Cancel") {
                    if !isSaving { dismiss() }
                },
                trailing: Button(isSaving ? "Saving..." : "Save") {
                    handleSave()
                }
                .disabled(isSaving || teams.isEmpty)
            )
            .onAppear {
                if selectedTeamId.isEmpty {
                    selectedTeamId = teams.first?.id ?? ""
                }
                loadPlayersForSelectedTeam()
            }
            .onChange(of: selectedTeamId) {
                selectedPlayerId = "all"
                loadPlayersForSelectedTeam()
            }
        }
    }

    private func loadPlayersForSelectedTeam() {
        guard let selectedTeam else {
            return
        }

        taskViewModel.fetchApprovedPlayers(teamId: selectedTeam.id)
    }

    private func handleSave() {
        guard let selectedTeam else {
            errorMessage = "Create a team before assigning tasks."
            return
        }
        guard let coach = authViewModel.currentUser else {
            errorMessage = "You need to be logged in as a coach."
            return
        }
        guard deadline > Date() else {
            errorMessage = "Deadline must be in the future."
            return
        }

        errorMessage = ""
        isSaving = true

        taskViewModel.createTask(
            title: title,
            videoURL: videoURL,
            deadline: deadline,
            team: selectedTeam,
            coachId: coach.id,
            assignedPlayer: selectedPlayer
        ) { error in
            isSaving = false
            if let error {
                errorMessage = error
            } else {
                dismiss()
            }
        }
    }
}
