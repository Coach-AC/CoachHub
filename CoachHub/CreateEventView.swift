//
//  CreateEventView.swift
//  CoachHub
//
//  Created by Air AC on 2026/5/26.
//

import Foundation
//  CreateEventView.swift
//  CoachHub

import SwiftUI

struct CreateEventView: View {
    @EnvironmentObject var authViewModel: AuthViewModel
    @ObservedObject var eventViewModel: EventViewModel
    @ObservedObject var teamViewModel: TeamViewModel
    @Environment(\.dismiss) private var dismiss

    let teams: [Team]

    @State private var title = ""
    @State private var eventType = "game"
    @State private var description = ""
    @State private var location = ""
    @State private var date = Date().addingTimeInterval(86_400)
    @State private var selectedTeamId = ""
    @State private var selectedPlayerIds: Set<String> = []
    @State private var errorMessage = ""
    @State private var isSaving = false

    private let eventTypes = ["game", "tournament", "activity"]

    private var selectedTeam: Team? {
        teams.first { $0.id == selectedTeamId } ?? teams.first
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Event Details") {
                    TextField("Event title", text: $title)

                    Picker("Type", selection: $eventType) {
                        ForEach(eventTypes, id: \.self) { type in
                            Text(type.capitalized).tag(type)
                        }
                    }
                    .pickerStyle(.segmented)

                    TextField("Location", text: $location)

                    DatePicker("Date & Time", selection: $date,
                               displayedComponents: [.date, .hourAndMinute])

                    TextField("Description (optional)", text: $description, axis: .vertical)
                        .lineLimit(3...6)
                }

                Section("Team") {
                    Picker("Team", selection: $selectedTeamId) {
                        ForEach(teams) { team in
                            Text(team.name).tag(team.id)
                        }
                    }
                    .onChange(of: selectedTeamId) {
                        selectedPlayerIds = []
                        if let team = selectedTeam {
                            teamViewModel.fetchApprovedPlayers(teamId: team.id)
                        }
                    }
                }

                Section("Invite Players") {
                    if teamViewModel.approvedPlayers.isEmpty {
                        Text("No approved players in this team yet")
                            .foregroundColor(.gray).font(.caption)
                    } else {
                        // Select all toggle
                        let allIds = Set(teamViewModel.approvedPlayers.map(\.userId))
                        HStack {
                            Text("Select All")
                            Spacer()
                            if selectedPlayerIds == allIds {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundColor(.blue)
                            } else {
                                Image(systemName: "circle")
                                    .foregroundColor(.gray)
                            }
                        }
                        .contentShape(Rectangle())
                        .onTapGesture {
                            if selectedPlayerIds == allIds {
                                selectedPlayerIds = []
                            } else {
                                selectedPlayerIds = allIds
                            }
                        }

                        ForEach(teamViewModel.approvedPlayers) { player in
                            HStack {
                                Text(player.userName)
                                Spacer()
                                if selectedPlayerIds.contains(player.userId) {
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundColor(.blue)
                                } else {
                                    Image(systemName: "circle")
                                        .foregroundColor(.gray)
                                }
                            }
                            .contentShape(Rectangle())
                            .onTapGesture {
                                if selectedPlayerIds.contains(player.userId) {
                                    selectedPlayerIds.remove(player.userId)
                                } else {
                                    selectedPlayerIds.insert(player.userId)
                                }
                            }
                        }
                    }
                }

                if !errorMessage.isEmpty {
                    Section {
                        Text(errorMessage).foregroundColor(.red)
                    }
                }
            }
            .navigationTitle("New Event")
            .navigationBarItems(
                leading: Button("Cancel") { if !isSaving { dismiss() } },
                trailing: Button(isSaving ? "Saving..." : "Publish") { handleSave() }
                    .disabled(isSaving || teams.isEmpty)
            )
            .onAppear {
                if selectedTeamId.isEmpty {
                    selectedTeamId = teams.first?.id ?? ""
                    if let team = selectedTeam {
                        teamViewModel.fetchApprovedPlayers(teamId: team.id)
                    }
                }
            }
        }
    }

    private func handleSave() {
        guard let team = selectedTeam else {
            errorMessage = "Please select a team."
            return
        }
        guard !title.trimmingCharacters(in: .whitespaces).isEmpty else {
            errorMessage = "Please enter an event title."
            return
        }
        guard !location.trimmingCharacters(in: .whitespaces).isEmpty else {
            errorMessage = "Please enter a location."
            return
        }
        guard !selectedPlayerIds.isEmpty else {
            errorMessage = "Please invite at least one player."
            return
        }
        guard date > Date() else {
            errorMessage = "Event date must be in the future."
            return
        }
        guard let coach = authViewModel.currentUser else { return }

        errorMessage = ""
        isSaving = true

        eventViewModel.createEvent(
            title:            title,
            eventType:        eventType,
            description:      description,
            location:         location,
            date:             date,
            team:             team,
            coachId:          coach.id,
            invitedPlayerIds: Array(selectedPlayerIds)
        ) { error in
            isSaving = false
            if let error { errorMessage = error }
            else          { dismiss() }
        }
    }
}
