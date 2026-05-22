//
//  LoginView.swift
//  CoachHub
//
//  Created by Air AC on 2026/5/19.
//

import SwiftUI

struct LoginView: View {
    @EnvironmentObject var authViewModel: AuthViewModel
    @State private var email = ""
    @State private var password = ""
    @State private var errorMessage = ""
    @State private var isLoading = false
    @State private var showRegister = false

    var body: some View {
        NavigationView {
            VStack(spacing: 20) {
                Spacer()
                Text("🏀 CoachApp")
                    .font(.largeTitle).bold()
                Text("Sign in to continue")
                    .foregroundColor(.gray)

                TextField("Email", text: $email)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
                    .autocapitalization(.none)
                    .keyboardType(.emailAddress)
                    .padding(.top, 20)

                SecureField("Password", text: $password)
                    .textFieldStyle(RoundedBorderTextFieldStyle())

                if !errorMessage.isEmpty {
                    Text(errorMessage)
                        .foregroundColor(.red).font(.caption)
                        .multilineTextAlignment(.center)
                }

                Button(action: handleLogin) {
                    if isLoading {
                        ProgressView().frame(maxWidth: .infinity).padding()
                    } else {
                        Text("Log In")
                            .frame(maxWidth: .infinity).padding()
                            .background(Color.blue).foregroundColor(.white)
                            .cornerRadius(10)
                    }
                }

                Button("Don't have an account? Register here") {
                    showRegister = true
                }
                .foregroundColor(.blue)
                Spacer()
            }
            .padding()
            .sheet(isPresented: $showRegister) {
                RegisterView().environmentObject(authViewModel)
            }
        }
    }

    func handleLogin() {
        errorMessage = ""
        isLoading = true
        authViewModel.login(email: email, password: password)
        isLoading = false
    }
}
