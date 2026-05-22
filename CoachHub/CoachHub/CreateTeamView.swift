//
//  CreateTeamView.swift
//  CoachHub
//
//  Created by Air AC on 2026/5/19.
//

import SwiftUI

struct CreateTeamView: View {
    @EnvironmentObject var authViewModel: AuthViewModel
    @ObservedObject var teamViewModel: TeamViewModel
    @Environment(\.dismiss) var dismiss
    @State private var teamName = ""
    @State private var teamDescription = ""
    @State private var errorMessage = ""
    @State private var isLoading = false
    @State private var showSuccess = false
    @State private var generatedCode = ""

    var body: some View {
        NavigationView {
            VStack(spacing: 20) {
                if showSuccess {
                    VStack(spacing: 16) {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 60)).foregroundColor(.green)
                        Text("Team Created!").font(.title).bold()
                        Text("Share this code with your players:").foregroundColor(.gray)
                        Text(generatedCode)
                            .font(.system(size: 36, weight: .bold, design: .monospaced))
                            .padding().background(Color.blue.opacity(0.1)).cornerRadius(12)
                        Button("Done") { dismiss() }
                            .frame(maxWidth: .infinity).padding()
                            .background(Color.blue).foregroundColor(.white).cornerRadius(10)
                    }
                    .padding()
                } else {
                    VStack(spacing: 20) {
                        Text("Create a New Team").font(.title2).bold()

                        TextField("Team Name (e.g. U16 Panthers)", text: $teamName)
                            .textFieldStyle(RoundedBorderTextFieldStyle())

                        TextField("Description (optional)", text: $teamDescription)
                            .textFieldStyle(RoundedBorderTextFieldStyle())

                        if !errorMessage.isEmpty {
                            Text(errorMessage).foregroundColor(.red).font(.caption)
                        }

                        Button(action: handleCreate) {
                            if isLoading {
                                ProgressView().frame(maxWidth: .infinity).padding()
                            } else {
                                Text("Create Team")
                                    .frame(maxWidth: .infinity).padding()
                                    .background(Color.blue).foregroundColor(.white).cornerRadius(10)
                            }
                        }
                    }
                    .padding()
                }
            }
            .navigationBarItems(leading: Button("Cancel") { dismiss() })
        }
    }

    func handleCreate() {
        guard !teamName.trimmingCharacters(in: .whitespaces).isEmpty else {
            errorMessage = "Please enter a team name."
            return
        }
        guard let coach = authViewModel.currentUser else { return }
        isLoading = true
        teamViewModel.createTeam(name: teamName, description: teamDescription, coachId: coach.id, coachName: coach.name) { code, error in
            isLoading = false
            if let error = error {
                errorMessage = error
            } else if let code = code {
                generatedCode = code
                showSuccess = true
            }
        }
    }
}
