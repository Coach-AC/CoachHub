//
//  TaskViewModel.swift
//  CoachHub
//

import Foundation
import Combine
import FirebaseFirestore

@MainActor
class TaskViewModel: ObservableObject {
    @Published var tasks: [TrainingTask] = []
    @Published var approvedPlayers: [TeamMember] = []
    @Published var isLoading = false
    @Published var errorMessage = ""

    private let db = Firestore.firestore()

    func createTask(
        title: String,
        videoURL: String,
        deadline: Date,
        team: Team,
        coachId: String,
        assignedPlayer: TeamMember?,
        completion: @escaping (String?) -> Void
    ) {
        let trimmedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedURL = videoURL.trimmingCharacters(in: .whitespacesAndNewlines)

        guard !trimmedTitle.isEmpty else {
            completion("Please enter a task description.")
            return
        }

        guard let url = URL(string: trimmedURL),
              url.scheme != nil,
              url.host != nil else {
            completion("Please enter a valid video URL.")
            return
        }

        var taskData: [String: Any] = [
            "title": trimmedTitle,
            "videoURL": trimmedURL,
            "deadline": Timestamp(date: deadline),
            "teamId": team.id,
            "teamName": team.name,
            "coachId": coachId,
            "completedBy": [],
            "createdAt": Timestamp()
        ]

        if let assignedPlayer {
            taskData["assignedPlayerId"] = assignedPlayer.userId
            taskData["assignedPlayerName"] = assignedPlayer.userName
        }

        Task {
            do {
                try await db.collection("tasks").addDocument(data: taskData)
                completion(nil)
            } catch {
                completion(error.localizedDescription)
            }
        }
    }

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

    func fetchPlayerTasks(playerId: String, teams: [Team]) {
        isLoading = true
        errorMessage = ""

        let teamIds = teams.map(\.id)
        guard !teamIds.isEmpty else {
            tasks = []
            isLoading = false
            return
        }

        Task {
            do {
                var fetchedTasks: [TrainingTask] = []
                let chunks = stride(from: 0, to: teamIds.count, by: 30).map {
                    Array(teamIds[$0..<min($0 + 30, teamIds.count)])
                }

                for chunk in chunks {
                    let snapshot = try await db.collection("tasks")
                        .whereField("teamId", in: chunk)
                        .getDocuments()

                    fetchedTasks += snapshot.documents
                        .compactMap { Self.taskFrom(doc: $0) }
                        .filter { task in
                            task.assignedPlayerId == nil || task.assignedPlayerId == playerId
                        }
                }

                tasks = fetchedTasks.sorted { $0.deadline < $1.deadline }
                isLoading = false
            } catch {
                tasks = []
                isLoading = false
                errorMessage = error.localizedDescription
            }
        }
    }

    func markTaskDone(taskId: String, playerId: String, completion: @escaping (String?) -> Void) {
        Task {
            do {
                try await db.collection("tasks").document(taskId).updateData([
                    "completedBy": FieldValue.arrayUnion([playerId])
                ])

                if let index = tasks.firstIndex(where: { $0.id == taskId }) {
                    let task = tasks[index]
                    var completedBy = task.completedBy
                    if !completedBy.contains(playerId) {
                        completedBy.append(playerId)
                    }
                    tasks[index] = TrainingTask(
                        id: task.id,
                        title: task.title,
                        videoURL: task.videoURL,
                        deadline: task.deadline,
                        teamId: task.teamId,
                        teamName: task.teamName,
                        coachId: task.coachId,
                        assignedPlayerId: task.assignedPlayerId,
                        assignedPlayerName: task.assignedPlayerName,
                        completedBy: completedBy
                    )
                }

                completion(nil)
            } catch {
                completion(error.localizedDescription)
            }
        }
    }

    private static func taskFrom(doc: QueryDocumentSnapshot) -> TrainingTask? {
        let data = doc.data()

        guard let timestamp = data["deadline"] as? Timestamp else {
            return nil
        }

        return TrainingTask(
            id: doc.documentID,
            title: data["title"] as? String ?? "",
            videoURL: data["videoURL"] as? String ?? "",
            deadline: timestamp.dateValue(),
            teamId: data["teamId"] as? String ?? "",
            teamName: data["teamName"] as? String ?? "",
            coachId: data["coachId"] as? String ?? "",
            assignedPlayerId: data["assignedPlayerId"] as? String,
            assignedPlayerName: data["assignedPlayerName"] as? String,
            completedBy: data["completedBy"] as? [String] ?? []
        )
    }

    private static func memberFrom(doc: QueryDocumentSnapshot) -> TeamMember? {
        let data = doc.data()
        return TeamMember(
            id: doc.documentID,
            teamId: data["teamId"] as? String ?? "",
            userId: data["userId"] as? String ?? "",
            userName: data["userName"] as? String ?? "",
            status: data["status"] as? String ?? ""
        )
    }
}
