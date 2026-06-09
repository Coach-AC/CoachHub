//
//  TeamViewModel.swift
//  CoachHub
//
//  FIXES APPLIED:
//  #4  fetchPlayerTeams() now batches teamIds into chunks of 30 to respect Firestore's `in` query limit
//  #9  createTeam() checks Firestore for code uniqueness before saving; retries up to 5 times
//  #14 fetchCoachTeams() and fetchPlayerTeams() now surface errors via an @Published errorMessage
//

import Foundation
import Combine
import FirebaseFirestore
import FirebaseStorage

@MainActor
class TeamViewModel: ObservableObject {
    @Published var myTeams:        [Team]       = []
    @Published var pendingMembers: [TeamMember] = []
    @Published var approvedPlayers: [TeamMember] = []
    @Published var isLoading       = false
    @Published var errorMessage:   String       = ""   // FIX #14

    private let db = Firestore.firestore()

    // MARK: - Coach: Create a Team
    // FIX #9: verifies code uniqueness before saving; retries up to 5 times
    func createTeam(
        name: String,
        description: String,
        logoData: Data?,
        ageGroup: String,
        location: String,
        level: String,
        coachId: String,
        coachName: String,
        completion: @escaping (String?, String?) -> Void
    ) {
        Task {
            do {
                let teamCode = try await generateUniqueTeamCode()
                let teamRef = db.collection("teams").document()
                let logoURL = try await uploadTeamLogoIfNeeded(logoData, teamId: teamRef.documentID)
                let teamData: [String: Any] = [
                    "name":        name,
                    "description": description,
                    "logoURL":     logoURL,
                    "ageGroup":    ageGroup,
                    "location":    location,
                    "level":       level,
                    "coachId":     coachId,
                    "coachName":   coachName,
                    "teamCode":    teamCode,
                    "createdAt":   Timestamp()
                ]
                try await teamRef.setData(teamData)
                completion(teamCode, nil)
            } catch {
                completion(nil, error.localizedDescription)
            }
        }
    }

    // FIX #9: generates a code and verifies it doesn't already exist in Firestore
    private func generateUniqueTeamCode(maxAttempts: Int = 5) async throws -> String {
        for _ in 0..<maxAttempts {
            let candidate = makeRandomCode()
            let snapshot = try await db.collection("teams")
                .whereField("teamCode", isEqualTo: candidate)
                .getDocuments()
            if snapshot.documents.isEmpty {
                return candidate   // unique — use it
            }
        }
        throw NSError(
            domain: "CoachHub",
            code: -1,
            userInfo: [NSLocalizedDescriptionKey: "Could not generate a unique team code. Please try again."]
        )
    }

    private func makeRandomCode() -> String {
        let chars = "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789"
        return String((0..<6).map { _ in chars.randomElement()! })
    }

    // MARK: - Coach: Load Their Teams
    // FIX #14: errors surfaced via errorMessage
    func fetchCoachTeams(coachId: String, completion: (() -> Void)? = nil) {
        isLoading    = true
        errorMessage = ""
        Task {
            do {
                let snapshot = try await db.collection("teams")
                    .whereField("coachId", isEqualTo: coachId)
                    .getDocuments()
                myTeams  = snapshot.documents.compactMap { Self.teamFrom(doc: $0) }
                isLoading = false
                completion?()
            } catch {
                isLoading    = false
                errorMessage = error.localizedDescription
                completion?()
            }
        }
    }

    // MARK: - Coach: Load Pending Join Requests
    func fetchPendingMembers(teamId: String) {
        Task {
            do {
                let snapshot = try await db.collection("teamMembers")
                    .whereField("teamId",  isEqualTo: teamId)
                    .whereField("status",  isEqualTo: "pending")
                    .getDocuments()
                pendingMembers = snapshot.documents.compactMap { Self.memberFrom(doc: $0) }
            } catch {
                errorMessage = error.localizedDescription
            }
        }
    }

    // MARK: - Coach: Approve a Player
    func approveMember(docId: String, completion: @escaping (String?) -> Void) {
        Task {
            do {
                try await db.collection("teamMembers").document(docId)
                    .updateData(["status": "approved"])
                completion(nil)
            } catch {
                completion(error.localizedDescription)
            }
        }
    }

    // MARK: - Coach: Reject / Remove a Player Request
    func rejectMember(docId: String, completion: @escaping (String?) -> Void) {
        Task {
            do {
                try await db.collection("teamMembers").document(docId)
                    .updateData(["status": "rejected"])
                completion(nil)
            } catch {
                completion(error.localizedDescription)
            }
        }
    }
    // In TeamViewModel.swift
    func fetchApprovedPlayers(teamId: String) {
        Task {
            do {
                let snapshot = try await db.collection("teamMembers")
                    .whereField("teamId", isEqualTo: teamId)
                    .whereField("status", isEqualTo: "approved")
                    .getDocuments()
                approvedPlayers = snapshot.documents.compactMap { Self.memberFrom(doc: $0) }
            } catch {
                errorMessage = error.localizedDescription
            }
        }
    }

    // Also add to @Published properties:

    // MARK: - Player: Join a Team by Code
    func joinTeam(
        teamCode: String,
        playerId: String,
        playerName: String,
        completion: @escaping (String?) -> Void
    ) {
        Task {
            do {
                let snapshot = try await db.collection("teams")
                    .whereField("teamCode", isEqualTo: teamCode.uppercased())
                    .getDocuments()

                guard let teamDoc = snapshot.documents.first else {
                    completion("Team not found. Please check the code.")
                    return
                }

                let teamId = teamDoc.documentID
                let docId  = "\(teamId)_\(playerId)"

                let existing = try await db.collection("teamMembers").document(docId).getDocument()
                if existing.exists {
                    completion("You already requested to join this team.")
                    return
                }

                let memberData: [String: Any] = [
                    "teamId":    teamId,
                    "userId":    playerId,
                    "userName":  playerName,
                    "status":    "pending",
                    "joinedAt":  Timestamp()
                ]
                try await db.collection("teamMembers").document(docId).setData(memberData)
                completion(nil)
            } catch {
                completion(error.localizedDescription)
            }
        }
    }

    // MARK: - Player: Load Their Approved Teams
    // FIX #4: batches teamIds into chunks of 30 to stay within Firestore's `in` query limit
    // FIX #14: errors surfaced via errorMessage
    func fetchPlayerTeams(playerId: String, completion: (() -> Void)? = nil) {
        isLoading    = true
        errorMessage = ""
        Task {
            do {
                let memberSnapshot = try await db.collection("teamMembers")
                    .whereField("userId", isEqualTo: playerId)
                    .whereField("status", isEqualTo: "approved")
                    .getDocuments()

                let teamIds = memberSnapshot.documents.compactMap {
                    $0.data()["teamId"] as? String
                }

                guard !teamIds.isEmpty else {
                    myTeams   = []
                    isLoading = false
                    completion?()
                    return
                }

                // FIX #4: chunk into groups of 30
                let chunks   = stride(from: 0, to: teamIds.count, by: 30).map {
                    Array(teamIds[$0..<min($0 + 30, teamIds.count)])
                }
                var allTeams: [Team] = []
                for chunk in chunks {
                    let snapshot = try await db.collection("teams")
                        .whereField(FieldPath.documentID(), in: chunk)
                        .getDocuments()
                    allTeams += snapshot.documents.compactMap { Self.teamFrom(doc: $0) }
                }
                myTeams   = allTeams
                isLoading = false
                completion?()
            } catch {
                isLoading    = false
                errorMessage = error.localizedDescription
                completion?()
            }
        }
    }

    // MARK: - Helpers
    private static func teamFrom(doc: QueryDocumentSnapshot) -> Team? {
        let data = doc.data()
        return Team(
            id:          doc.documentID,
            name:        data["name"]        as? String ?? "",
            description: data["description"] as? String ?? "",
            coachId:     data["coachId"]     as? String ?? "",
            coachName:   data["coachName"]   as? String ?? "",
            teamCode:    data["teamCode"]    as? String ?? "",
            logoURL:     data["logoURL"]     as? String ?? "",
            ageGroup:    data["ageGroup"]    as? String ?? "",
            location:    data["location"]    as? String ?? "",
            level:       data["level"]       as? String ?? ""
        )
    }

    private static func memberFrom(doc: QueryDocumentSnapshot) -> TeamMember? {
        let data = doc.data()
        return TeamMember(
            id:       doc.documentID,
            teamId:   data["teamId"]   as? String ?? "",
            userId:   data["userId"]   as? String ?? "",
            userName: data["userName"] as? String ?? "",
            status:   data["status"]   as? String ?? ""
        )
    }

    private func uploadTeamLogoIfNeeded(_ logoData: Data?, teamId: String) async throws -> String {
        guard let logoData else {
            return ""
        }

        let metadata = StorageMetadata()
        metadata.contentType = "image/jpeg"
        let ref = Storage.storage().reference().child("teamLogos/\(teamId).jpg")

        _ = try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<StorageMetadata?, Error>) in
            ref.putData(logoData, metadata: metadata) { metadata, error in
                if let error {
                    continuation.resume(throwing: error)
                } else {
                    continuation.resume(returning: metadata)
                }
            }
        }

        return try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<String, Error>) in
            ref.downloadURL { url, error in
                if let error {
                    continuation.resume(throwing: error)
                } else {
                    continuation.resume(returning: url?.absoluteString ?? "")
                }
            }
        }
    }
}
