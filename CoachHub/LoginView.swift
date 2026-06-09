//
//  LoginView.swift
//  CoachHub
//
//  FIXES APPLIED:
//  #1  handleLogin() now uses the completion-handler version of authViewModel.login()
//      so isLoading stops and errorMessage appears only after the async Firebase call resolves
//  #10 errorMessage is driven by the completion handler, not just local state —
//      Firebase errors are guaranteed to surface in the UI
//  #11 (minor) Basic non-empty email/password guard before hitting the network
//

import SwiftUI

struct LoginView: View {
    @EnvironmentObject var authViewModel: AuthViewModel
    @State private var email        = ""
    @State private var password     = ""
    @State private var errorMessage = ""
    @State private var isLoading    = false
    @State private var showRegister = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                Spacer()

                Text("🏀 CoachHub")
                    .font(.largeTitle).bold()
                Text("Sign in to continue")
                    .foregroundColor(.gray)

                TextField("Email", text: $email)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .keyboardType(.emailAddress)
                    .padding(.top, 20)
                    .disabled(isLoading)

                SecureField("Password", text: $password)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
                    .disabled(isLoading)

                // FIX #10: errorMessage reflects actual Firebase errors via completion handler
                if !errorMessage.isEmpty {
                    Text(errorMessage)
                        .foregroundColor(.red)
                        .font(.caption)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)
                }

                Button(action: handleLogin) {
                    if isLoading {
                        ProgressView()
                            .frame(maxWidth: .infinity)
                            .padding()
                    } else {
                        Text("Log In")
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Color.blue)
                            .foregroundColor(.white)
                            .cornerRadius(10)
                    }
                }
                .disabled(isLoading)

                Button("Don't have an account? Register here") {
                    showRegister = true
                }
                .foregroundColor(.blue)
                .disabled(isLoading)

                Spacer()
            }
            .padding()
            .navigationBarHidden(true)
            .sheet(isPresented: $showRegister) {
                RegisterView()
                    .environmentObject(authViewModel)
            }
        }
    }

    // FIX #1: isLoading is set true before the async call and false only inside the completion handler,
    // which runs after Firebase responds. errorMessage is populated from the actual Firebase error.
    func handleLogin() {
        // FIX #11: lightweight client-side guard before hitting the network
        guard !email.trimmingCharacters(in: .whitespaces).isEmpty,
              !password.isEmpty else {
            errorMessage = "Please enter your email and password."
            return
        }

        errorMessage = ""
        isLoading    = true

        authViewModel.login(email: email, password: password) { error in
            // This runs on MainActor (AuthViewModel is @MainActor)
            isLoading = false
            if let error = error {
                errorMessage = error
            }
            // On success: authViewModel.isLoggedIn becomes true → ContentView reroutes automatically
        }
    }
}

