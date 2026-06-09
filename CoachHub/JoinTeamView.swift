//
//  JoinTeamView.swift
//  CoachHub
//
//  No API-level bugs here — error handling and loading state were correctly
//  managed via the completion handler already. File kept clean and consistent.
//

import SwiftUI

struct JoinTeamView: View {
    @EnvironmentObject var authViewModel: AuthViewModel
    @ObservedObject var teamViewModel: TeamViewModel
    @Environment(\.dismiss) var dismiss
    @State private var teamCode     = ""
    @State private var errorMessage = ""
    @State private var isLoading    = false
    @State private var showSuccess  = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                if showSuccess {
                    VStack(spacing: 16) {
                        Image(systemName: "clock.badge.checkmark")
                            .font(.system(size: 60)).foregroundColor(.orange)
                        Text("Request Sent!").font(.title).bold()
                        Text("Your coach will approve your request. The team will appear in your list once approved.")
                            .foregroundColor(.gray)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal)
                        Button("Done") { dismiss() }
                            .frame(maxWidth: .infinity).padding()
                            .background(Color.blue).foregroundColor(.white).cornerRadius(10)
                    }
                    .padding()
                } else {
                    VStack(spacing: 20) {
                        Image(systemName: "person.badge.plus")
                            .font(.system(size: 60)).foregroundColor(.blue)
                        Text("Join a Team").font(.title2).bold()
                        Text("Enter the 6-character code from your coach")
                            .foregroundColor(.gray).multilineTextAlignment(.center)

                        TextField("Team Code (e.g. ABC123)", text: $teamCode)
                            .textFieldStyle(RoundedBorderTextFieldStyle())
                            .textInputAutocapitalization(.characters)
                            .autocorrectionDisabled()
                            .multilineTextAlignment(.center)
                            .font(.title3)
                            .disabled(isLoading)

                        if !errorMessage.isEmpty {
                            Text(errorMessage)
                                .foregroundColor(.red)
                                .font(.caption)
                                .multilineTextAlignment(.center)
                        }

                        Button(action: handleJoin) {
                            if isLoading {
                                ProgressView()
                                    .frame(maxWidth: .infinity).padding()
                            } else {
                                Text("Join Team")
                                    .frame(maxWidth: .infinity).padding()
                                    .background(Color.blue)
                                    .foregroundColor(.white).cornerRadius(10)
                            }
                        }
                        .disabled(isLoading)
                    }
                    .padding()
                }
            }
            .navigationBarItems(leading: Button("Cancel") {
                if !isLoading { dismiss() }
            })
        }
    }

    func handleJoin() {
        let code = teamCode.trimmingCharacters(in: .whitespaces)
        guard !code.isEmpty else {
            errorMessage = "Please enter a team code."
            return
        }
        guard let player = authViewModel.currentUser else { return }
        errorMessage = ""
        isLoading    = true

        teamViewModel.joinTeam(
            teamCode:   code,
            playerId:   player.id,
            playerName: player.name
        ) { error in
            isLoading = false
            if let error = error {
                errorMessage = error
            } else {
                showSuccess = true
            }
        }
    }
}
