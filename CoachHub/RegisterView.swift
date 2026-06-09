//
//  RegisterView.swift
//  CoachHub
//
//  FIXES APPLIED:
//  #3  After successful registration, authViewModel.register() now calls fetchUserProfile,
//      so the user is logged in automatically — no manual second login needed.
//      RegisterView just dismisses; ContentView re-routes via isLoggedIn automatically.
//  #11 Email format is validated client-side before hitting Firebase
//  #12 Password minimum length (6 chars) is enforced client-side, not just shown in placeholder
//

import SwiftUI

struct RegisterView: View {
    @EnvironmentObject var authViewModel: AuthViewModel
    @Environment(\.dismiss) var dismiss
    @State private var name          = ""
    @State private var email         = ""
    @State private var password      = ""
    @State private var selectedRole  = "player"
    @State private var errorMessage  = ""
    @State private var isLoading     = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                Text("Create Account")
                    .font(.largeTitle).bold()

                TextField("Full Name", text: $name)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
                    .disabled(isLoading)

                // FIX #11: label signals expected format; validated in handleRegister()
                TextField("Email", text: $email)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .keyboardType(.emailAddress)
                    .disabled(isLoading)

                // FIX #12: placeholder still hints at minimum, but now it's actually enforced
                SecureField("Password (min. 6 characters)", text: $password)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
                    .disabled(isLoading)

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
                        .foregroundColor(.red)
                        .font(.caption)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)
                }

                Button(action: handleRegister) {
                    if isLoading {
                        ProgressView()
                            .frame(maxWidth: .infinity).padding()
                    } else {
                        Text("Create Account")
                            .frame(maxWidth: .infinity).padding()
                            .background(Color.green)
                            .foregroundColor(.white)
                            .cornerRadius(10)
                    }
                }
                .disabled(isLoading)
            }
            .padding()
            .navigationBarItems(leading: Button("Cancel") {
                if !isLoading { dismiss() }
            })
        }
    }

    func handleRegister() {
        let trimmedName  = name.trimmingCharacters(in: .whitespaces)
        let trimmedEmail = email.trimmingCharacters(in: .whitespaces)

        // FIX #11 + #12: client-side validation
        guard !trimmedName.isEmpty else {
            errorMessage = "Please enter your name."
            return
        }
        guard !trimmedEmail.isEmpty, isValidEmail(trimmedEmail) else {
            errorMessage = "Please enter a valid email address."
            return
        }
        guard password.count >= 6 else {
            // FIX #12: enforced — not just a placeholder hint
            errorMessage = "Password must be at least 6 characters."
            return
        }

        errorMessage = ""
        isLoading    = true

        authViewModel.register(
            email: trimmedEmail,
            password: password,
            name: trimmedName,
            role: selectedRole
        ) { error in
            isLoading = false
            if let error = error {
                errorMessage = error
            } else {
                // FIX #3: authViewModel.isLoggedIn is now true (set inside fetchUserProfile).
                // ContentView observes isLoggedIn and reroutes automatically.
                // We just dismiss the sheet.
                dismiss()
            }
        }
    }

    // FIX #11: basic RFC-style email format check
    private func isValidEmail(_ email: String) -> Bool {
        let pattern = #"^[A-Z0-9a-z._%+\-]+@[A-Za-z0-9.\-]+\.[A-Za-z]{2,}$"#
        return email.range(of: pattern, options: .regularExpression) != nil
    }
}
