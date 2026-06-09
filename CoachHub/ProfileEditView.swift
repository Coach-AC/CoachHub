//
//  ProfileEditView.swift
//  CoachHub
//

import SwiftUI

struct ProfileEditView: View {
    @EnvironmentObject var authViewModel: AuthViewModel
    @Environment(\.dismiss) private var dismiss

    @State private var name = ""
    @State private var dob = Calendar.current.date(from: DateComponents(year: 2005, month: 1, day: 1)) ?? Date()
    @State private var sex = "Prefer not to say"
    @State private var location = ""
    @State private var intro = ""
    @State private var errorMessage = ""
    @State private var isSaving = false
    @State private var didPopulate = false

    private let sexOptions = ["Prefer not to say", "Female", "Male", "Non-binary", "Other"]

    var body: some View {
        NavigationStack {
            Form {
                Section("Basic Info") {
                    TextField("Name", text: $name)
                        .disabled(isSaving)

                    DatePicker("Date of Birth", selection: $dob, in: ...Date(), displayedComponents: .date)
                        .disabled(isSaving)

                    Picker("Sex", selection: $sex) {
                        ForEach(sexOptions, id: \.self) { option in
                            Text(option).tag(option)
                        }
                    }
                    .disabled(isSaving)
                }

                Section("Profile") {
                    TextField("Location", text: $location)
                        .disabled(isSaving)

                    TextField("Intro", text: $intro, axis: .vertical)
                        .lineLimit(4...8)
                        .disabled(isSaving)
                }

                if !errorMessage.isEmpty {
                    Section {
                        Text(errorMessage)
                            .font(.caption)
                            .foregroundColor(.red)
                    }
                }
            }
            .navigationTitle("Edit Profile")
            .navigationBarItems(
                leading: Button("Cancel") {
                    if !isSaving { dismiss() }
                },
                trailing: Button(isSaving ? "Saving..." : "Save") {
                    handleSave()
                }
                .disabled(isSaving)
            )
            .onAppear(perform: populateFromCurrentUser)
        }
    }

    private func populateFromCurrentUser() {
        guard !didPopulate, let user = authViewModel.currentUser else {
            return
        }

        name = user.name
        dob = user.dob ?? dob
        sex = user.sex.isEmpty ? "Prefer not to say" : user.sex
        location = user.location
        intro = user.intro
        didPopulate = true
    }

    private func handleSave() {
        guard !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            errorMessage = "Please enter your name."
            return
        }

        errorMessage = ""
        isSaving = true

        authViewModel.updateProfile(
            name: name,
            dob: dob,
            sex: sex,
            location: location,
            intro: intro
        ) { error in
            isSaving = false
            if let error {
                errorMessage = error
            } else {
                dismiss()
            }
        }
    }
}
