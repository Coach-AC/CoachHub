//
//  AuthViewModel.swift
//  CoachHub
//
//  Created by Air AC on 2026/5/19.
//

import Foundation
import Combine
import FirebaseAuth
import FirebaseFirestore

class AuthViewModel: ObservableObject {
    @Published var isLoggedIn = false
    @Published var isLoading = true
    @Published var errorMessage: String = ""   
    @Published var currentUser: UserProfile?

    private var db = Firestore.firestore()
    private var authListener: AuthStateDidChangeListenerHandle?

    init() {
        // Automatically detect if a user is already logged in when app opens
        authListener = Auth.auth().addStateDidChangeListener { [weak self] _, user in
            if let user = user {
                self?.fetchUserProfile(userId: user.uid)
            } else {
                DispatchQueue.main.async {
                    self?.isLoggedIn = false
                    self?.isLoading = false
                    self?.currentUser = nil
                }
            }
        }
    }

    deinit {
        if let listener = authListener {
            Auth.auth().removeStateDidChangeListener(listener)
        }
    }

    func fetchUserProfile(userId: String) {
        db.collection("users").document(userId).getDocument { [weak self] snapshot, error in
            DispatchQueue.main.async {
                self?.isLoading = false
                if let data = snapshot?.data() {
                    self?.currentUser = UserProfile(
                        id: userId,
                        name: data["name"] as? String ?? "",
                        email: data["email"] as? String ?? "",
                        role: data["role"] as? String ?? ""
                    )
                    self?.isLoggedIn = true
                }
            }
        }
    }

    func login(email: String, password: String) {
        Auth.auth().signIn(withEmail: email, password: password) { result, error in
            if let error = error {
                self.errorMessage = error.localizedDescription
                return
            }
            self.isLoggedIn = true
        }
    }

    func register(email: String, password: String, name: String, role: String, completion: @escaping (String?) -> Void) {
        Auth.auth().createUser(withEmail: email, password: password) { [weak self] result, error in
            if let error = error {
                completion(error.localizedDescription)
                return
            }
            guard let user = result?.user else { return }

            let userData: [String: Any] = [
                "name": name,
                "email": email,
                "role": role,
                "createdAt": Timestamp()
            ]

            self?.db.collection("users").document(user.uid).setData(userData) { error in
                completion(error?.localizedDescription)
            }
        }
    }

    func logout() {
        try? Auth.auth().signOut()
    }
}
