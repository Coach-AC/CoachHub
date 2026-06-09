//
//  CreateTeamView.swift
//  CoachHub
//
//  No API-level bugs, but updated to work cleanly with the async TeamViewModel.
//  Loading/error states were already handled correctly here.
//

import SwiftUI
import PhotosUI
import UIKit

struct CreateTeamView: View {
    @EnvironmentObject var authViewModel: AuthViewModel
    @ObservedObject var teamViewModel: TeamViewModel
    @Environment(\.dismiss) var dismiss
    @State private var teamName        = ""
    @State private var teamDescription = ""
    @State private var ageGroup        = ""
    @State private var location        = ""
    @State private var level           = "Recreational"
    @State private var selectedLogoItem: PhotosPickerItem?
    @State private var selectedLogoData: Data?
    @State private var errorMessage    = ""
    @State private var isLoading       = false
    @State private var showSuccess     = false
    @State private var generatedCode   = ""

    private let levels = ["Recreational", "Development", "Competitive", "Elite"]

    var body: some View {
        NavigationStack {
            Form {
                if showSuccess {
                    Section {
                        VStack(spacing: 16) {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.system(size: 60)).foregroundColor(.green)
                            Text("Team Created!").font(.title).bold()
                            Text("Share this code with your players:")
                                .foregroundColor(.gray)
                            Text(generatedCode)
                                .font(.system(size: 36, weight: .bold, design: .monospaced))
                                .padding()
                                .background(Color.blue.opacity(0.1))
                                .cornerRadius(12)
                            Button("Done") { dismiss() }
                                .frame(maxWidth: .infinity).padding()
                                .background(Color.blue).foregroundColor(.white).cornerRadius(10)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical)
                    }
                } else {
                    Section("Team Profile") {
                        TextField("Team Name (e.g. U16 Panthers)", text: $teamName)
                            .disabled(isLoading)

                        TextField("Age Group (e.g. U16, Adult)", text: $ageGroup)
                            .disabled(isLoading)

                        TextField("Location", text: $location)
                            .disabled(isLoading)

                        Picker("Level", selection: $level) {
                            ForEach(levels, id: \.self) { level in
                                Text(level).tag(level)
                            }
                        }

                        TextField("Description (optional)", text: $teamDescription, axis: .vertical)
                            .lineLimit(3...6)
                            .disabled(isLoading)
                    }

                    Section("Team Logo") {
                        HStack(spacing: 14) {
                            TeamLogoPreview(imageData: selectedLogoData)

                            PhotosPicker(selection: $selectedLogoItem, matching: .images) {
                                Text(selectedLogoData == nil ? "Choose Logo" : "Change Logo")
                            }
                            .disabled(isLoading)
                        }
                    }

                    if !errorMessage.isEmpty {
                        Section {
                            Text(errorMessage)
                                .foregroundColor(.red).font(.caption)
                                .multilineTextAlignment(.center)
                        }
                    }

                    Section {
                        Button(action: handleCreate) {
                            HStack {
                                Spacer()
                                if isLoading {
                                    ProgressView()
                                } else {
                                    Text("Create Team")
                                }
                                Spacer()
                            }
                        }
                        .disabled(isLoading)
                    }
                }
            }
            .navigationTitle("Create Team")
            .navigationBarItems(leading: Button("Cancel") {
                if !isLoading { dismiss() }
            })
            .onChange(of: selectedLogoItem) { _, item in
                loadLogoData(from: item)
            }
        }
    }

    func handleCreate() {
        let trimmedName = teamName.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedAgeGroup = ageGroup.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedLocation = location.trimmingCharacters(in: .whitespacesAndNewlines)

        guard !trimmedName.isEmpty else {
            errorMessage = "Please enter a team name."
            return
        }
        guard !trimmedAgeGroup.isEmpty else {
            errorMessage = "Please enter an age group."
            return
        }
        guard let coach = authViewModel.currentUser else { return }
        errorMessage = ""
        isLoading    = true

        teamViewModel.createTeam(
            name:        trimmedName,
            description: teamDescription.trimmingCharacters(in: .whitespacesAndNewlines),
            logoData:    selectedLogoData,
            ageGroup:    trimmedAgeGroup,
            location:    trimmedLocation,
            level:       level,
            coachId:     coach.id,
            coachName:   coach.name
        ) { code, error in
            isLoading = false
            if let error = error {
                errorMessage = error
            } else if let code = code {
                generatedCode = code
                showSuccess   = true
            }
        }
    }

    private func loadLogoData(from item: PhotosPickerItem?) {
        guard let item else {
            return
        }

        Task {
            if let data = try? await item.loadTransferable(type: Data.self),
               let image = UIImage(data: data) {
                selectedLogoData = image.jpegData(compressionQuality: 0.75)
            }
        }
    }
}

private struct TeamLogoPreview: View {
    let imageData: Data?

    var body: some View {
        Group {
            if let imageData, let image = UIImage(data: imageData) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
            } else {
                Image(systemName: "person.3.fill")
                    .font(.title2)
                    .foregroundColor(.gray)
            }
        }
        .frame(width: 64, height: 64)
        .background(Color.gray.opacity(0.12))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}
