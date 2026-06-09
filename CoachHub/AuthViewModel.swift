//
//  AuthViewModel.swift
//  CoachHub
//
//  FIXES APPLIED:
//  #1  login() now has a completion handler so callers can stop their loading spinner and show errors
//  #2  login() routes through fetchUserProfile — isLoggedIn is never true while currentUser is nil
//  #3  register() calls fetchUserProfile on success, auto-logging the user in
//  #7  @MainActor class annotation guarantees all @Published mutations happen on the main thread
//

import Foundation
import Combine
import FirebaseAuth
import FirebaseFirestore

@MainActor                          // FIX #7: eliminates manual DispatchQueue.main.async boilerplate
class AuthViewModel: ObservableObject {
    @Published var isLoggedIn  = false
    @Published var isLoading   = true
    @Published var errorMessage: String = ""
    @Published var currentUser: UserProfile?

    private let db = Firestore.firestore()
    private var authListener: AuthStateDidChangeListenerHandle?

    init() {
        authListener = Auth.auth().addStateDidChangeListener { [weak self] _, user in
            Task { @MainActor in
                if let user = user {
                    await self?.fetchUserProfile(userId: user.uid)
                } else {
                    self?.isLoggedIn  = false
                    self?.isLoading   = false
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

    // MARK: - Fetch Profile
    // Central method — the ONLY place that sets isLoggedIn = true
    func fetchUserProfile(userId: String) async {
        do {
            let snapshot = try await db.collection("users").document(userId).getDocument()
            isLoading = false
            if let data = snapshot.data() {
                currentUser = UserProfile(
                    id: userId,
                    name:  data["name"]  as? String ?? "",
                    email: data["email"] as? String ?? "",
                    role:  data["role"]  as? String ?? "player",
                    dob: (data["dob"] as? Timestamp)?.dateValue(),
                    sex: data["sex"] as? String ?? "",
                    location: data["location"] as? String ?? "",
                    intro: data["intro"] as? String ?? ""
                )
                isLoggedIn = true   // FIX #2: set AFTER currentUser is populated
            } else {
                // Document missing — user exists in Auth but not Firestore; treat as logged out
                isLoggedIn  = false
                currentUser = nil
            }
        } catch {
            isLoading     = false
            isLoggedIn    = false
            currentUser   = nil
            errorMessage  = error.localizedDescription
        }
    }

    // MARK: - Login
    // FIX #1: completion handler lets LoginView stop its spinner and display errors
    // FIX #2: never touches isLoggedIn here — that's fetchUserProfile's job
    func login(email: String, password: String, completion: @escaping (String?) -> Void) {
        Auth.auth().signIn(withEmail: email, password: password) { [weak self] result, error in
            Task { @MainActor in
                if let error = error {
                    self?.errorMessage = error.localizedDescription
                    completion(error.localizedDescription)
                    return
                }
                guard let uid = result?.user.uid else {
                    completion("Unexpected error. Please try again.")
                    return
                }
                await self?.fetchUserProfile(userId: uid)
                completion(nil)
            }
        }
    }

    // MARK: - Register
    // FIX #3: calls fetchUserProfile on success so user is logged in automatically after registration
    func register(
        email: String,
        password: String,
        name: String,
        role: String,
        completion: @escaping (String?) -> Void
    ) {
        Auth.auth().createUser(withEmail: email, password: password) { [weak self] result, error in
            Task { @MainActor in
                if let error = error {
                    completion(error.localizedDescription)
                    return
                }
                guard let user = result?.user else {
                    completion("Unexpected error. Please try again.")
                    return
                }

                let userData: [String: Any] = [
                    "name":      name,
                    "email":     email,
                    "role":      role,
                    "createdAt": Timestamp()
                ]

                do {
                    try await self?.db.collection("users").document(user.uid).setData(userData)
                    // FIX #3: auto-login — populate currentUser, then set isLoggedIn = true
                    await self?.fetchUserProfile(userId: user.uid)
                    completion(nil)
                } catch {
                    completion(error.localizedDescription)
                }
            }
        }
    }

    // MARK: - Logout
    func logout() {
        try? Auth.auth().signOut()
        // Auth state listener fires automatically and resets all state above
    }

    func updateProfile(
        name: String,
        dob: Date?,
        sex: String,
        location: String,
        intro: String,
        completion: @escaping (String?) -> Void
    ) {
        guard let currentUser else {
            completion("You need to be logged in to edit your profile.")
            return
        }

        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty else {
            completion("Please enter your name.")
            return
        }

        var data: [String: Any] = [
            "name": trimmedName,
            "sex": sex,
            "location": location.trimmingCharacters(in: .whitespacesAndNewlines),
            "intro": intro.trimmingCharacters(in: .whitespacesAndNewlines),
            "updatedAt": Timestamp()
        ]

        if let dob {
            data["dob"] = Timestamp(date: dob)
        }

        Task {
            do {
                try await db.collection("users").document(currentUser.id).updateData(data)
                await fetchUserProfile(userId: currentUser.id)
                completion(nil)
            } catch {
                completion(error.localizedDescription)
            }
        }
    }
}
