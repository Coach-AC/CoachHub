//
//  TrainingTask.swift
//  CoachHub
//

import Foundation

struct TrainingTask: Identifiable {
    let id: String
    let title: String
    let videoURL: String
    let deadline: Date
    let teamId: String
    let teamName: String
    let coachId: String
    let assignedPlayerId: String?
    let assignedPlayerName: String?
    let completedBy: [String]

    func isCompleted(by playerId: String) -> Bool {
        completedBy.contains(playerId)
    }
}
