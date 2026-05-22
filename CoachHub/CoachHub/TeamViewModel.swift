//
//  TeamViewModel.swift
//  CoachHub
//
//  Created by Air AC on 2026/5/19.
//

import Foundation
import Combine
import FirebaseFirestore

class TeamViewModel: ObservableObject {
    @Published var myTeams: [Team] = []
    @Published var pendingMembers: [TeamMember] = []
    @Published var isLoading = false

    private var db = Firestore.firestore()

    // MARK: - Coach: Create a Team
    func createTeam(name: String, description: String, coachId: String, coachName: String, completion: @escaping (String?, String?) -> Void) {
        let teamCode = generateTeamCode()
        let teamData: [String: Any] = [
            "name": name,
            "description": description,
            "coachId": coachId,
            "coachName": coachName,
            "teamCode": teamCode,
            "createdAt": Timestamp()
        ]
        db.collection("teams").addDocument(data: teamData) { error in
            if let error = error {
                completion(nil, error.localizedDescription)
            } else {
                completion(teamCode, nil)
            }
        }
    }

    // MARK: - Coach: Load Their Teams
    func fetchCoachTeams(coachId: String) {
        isLoading = true
        db.collection("teams")
            .whereField("coachId", isEqualTo: coachId)
            .getDocuments { [weak self] snapshot, error in
                DispatchQueue.main.async {
                    self?.isLoading = false
                    self?.myTeams = snapshot?.documents.compactMap { doc in
                        let data = doc.data()
                        return Team(
                            id: doc.documentID,
                            name: data["name"] as? String ?? "",
                            description: data["description"] as? String ?? "",
                            coachId: data["coachId"] as? String ?? "",
                            coachName: data["coachName"] as? String ?? "",
                            teamCode: data["teamCode"] as? String ?? ""
                        )
                    } ?? []
                }
            }
    }

    // MARK: - Coach: Load Pending Join Requests
    func fetchPendingMembers(teamId: String) {
        db.collection("teamMembers")
            .whereField("teamId", isEqualTo: teamId)
            .whereField("status", isEqualTo: "pending")
            .getDocuments { [weak self] snapshot, error in
                DispatchQueue.main.async {
                    self?.pendingMembers = snapshot?.documents.compactMap { doc in
                        let data = doc.data()
                        return TeamMember(
                            id: doc.documentID,
                            teamId: data["teamId"] as? String ?? "",
                            userId: data["userId"] as? String ?? "",
                            userName: data["userName"] as? String ?? "",
                            status: data["status"] as? String ?? ""
                        )
                    } ?? []
                }
            }
    }

    // MARK: - Coach: Approve a Player
    func approveMember(docId: String, completion: @escaping (String?) -> Void) {
        db.collection("teamMembers").document(docId)
            .updateData(["status": "approved"]) { error in
                completion(error?.localizedDescription)
            }
    }

    // MARK: - Player: Join a Team by Code
    func joinTeam(teamCode: String, playerId: String, playerName: String, completion: @escaping (String?) -> Void) {
        db.collection("teams")
            .whereField("teamCode", isEqualTo: teamCode.uppercased())
            .getDocuments { [weak self] snapshot, error in
                if let error = error {
                    completion(error.localizedDescription)
                    return
                }
                guard let teamDoc = snapshot?.documents.first else {
                    completion("Team not found. Please check the code.")
                    return
                }

                let teamId = teamDoc.documentID
                let docId = "\(teamId)_\(playerId)"

                self?.db.collection("teamMembers").document(docId).getDocument { snap, _ in
                    if snap?.exists == true {
                        completion("You already requested to join this team.")
                        return
                    }
                    let memberData: [String: Any] = [
                        "teamId": teamId,
                        "userId": playerId,
                        "userName": playerName,
                        "status": "pending",
                        "joinedAt": Timestamp()
                    ]
                    self?.db.collection("teamMembers").document(docId).setData(memberData) { error in
                        completion(error?.localizedDescription)
                    }
                }
            }
    }

    // MARK: - Player: Load Their Approved Teams
    func fetchPlayerTeams(playerId: String) {
        isLoading = true
        db.collection("teamMembers")
            .whereField("userId", isEqualTo: playerId)
            .whereField("status", isEqualTo: "approved")
            .getDocuments { [weak self] snapshot, error in
                guard let docs = snapshot?.documents, !docs.isEmpty else {
                    DispatchQueue.main.async {
                        self?.isLoading = false
                        self?.myTeams = []
                    }
                    return
                }
                let teamIds = docs.compactMap { $0.data()["teamId"] as? String }
                self?.db.collection("teams")
                    .whereField(FieldPath.documentID(), in: teamIds)
                    .getDocuments { snapshot, error in
                        DispatchQueue.main.async {
                            self?.isLoading = false
                            self?.myTeams = snapshot?.documents.compactMap { doc in
                                let data = doc.data()
                                return Team(
                                    id: doc.documentID,
                                    name: data["name"] as? String ?? "",
                                    description: data["description"] as? String ?? "",
                                    coachId: data["coachId"] as? String ?? "",
                                    coachName: data["coachName"] as? String ?? "",
                                    teamCode: data["teamCode"] as? String ?? ""
                                )
                            } ?? []
                        }
                    }
            }
    }

    // MARK: - Helper
    private func generateTeamCode() -> String {
        let chars = "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789"
        return String((0..<6).map { _ in chars.randomElement()! })
    }
}
