//
//  RegisterView.swift
//  CoachHub
//
//  Created by Air AC on 2026/5/19.
//

import SwiftUI

struct RegisterView: View {
    @EnvironmentObject var authViewModel: AuthViewModel
    @Environment(\.dismiss) var dismiss
    @State private var name = ""
    @State private var email = ""
    @State private var password = ""
    @State private var selectedRole = "player"
    @State private var errorMessage = ""
    @State private var isLoading = false

    var body: some View {
        NavigationView {
            VStack(spacing: 20) {
                Text("Create Account")
                    .font(.largeTitle).bold()

                TextField("Full Name", text: $name)
                    .textFieldStyle(RoundedBorderTextFieldStyle())

                TextField("Email", text: $email)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
                    .autocapitalization(.none)
                    .keyboardType(.emailAddress)

                SecureField("Password (min. 6 characters)", text: $password)
                    .textFieldStyle(RoundedBorderTextFieldStyle())

                VStack(alignment: .leading, spacing: 8) {
                    Text("I am a...").font(.headline)
                    Picker("Role", selection: $selectedRole) {
                        Text("Player").tag("player")
                        Text("Coach").tag("coach")
                    }
                    .pickerStyle(SegmentedPickerStyle())
                }

                if !errorMessage.isEmpty {
                    Text(errorMessage)
                        .foregroundColor(.red).font(.caption)
                        .multilineTextAlignment(.center)
                }

                Button(action: handleRegister) {
                    if isLoading {
                        ProgressView().frame(maxWidth: .infinity).padding()
                    } else {
                        Text("Create Account")
                            .frame(maxWidth: .infinity).padding()
                            .background(Color.green).foregroundColor(.white)
                            .cornerRadius(10)
                    }
                }
            }
            .padding()
            .navigationBarItems(leading: Button("Cancel") { dismiss() })
        }
    }

    func handleRegister() {
        guard !name.trimmingCharacters(in: .whitespaces).isEmpty else {
            errorMessage = "Please enter your name."
            return
        }
        errorMessage = ""
        isLoading = true
        authViewModel.register(email: email, password: password, name: name, role: selectedRole) { error in
            isLoading = false
            if let error = error { errorMessage = error }
            else { dismiss() }
        }
    }
}
