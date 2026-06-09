//  TeamEvent.swift
//  CoachHub

import Foundation

struct TeamEvent: Identifiable {
    let id: String
    let teamId: String
    let teamName: String
    let coachId: String
    let title: String
    let eventType: String      // "game" | "tournament" | "activity"
    let description: String
    let location: String
    let date: Date
    let invitedPlayerIds: [String]
    let createdAt: Date
}

struct EventResponse: Identifiable {
    let id: String             // eventId_playerId
    let eventId: String
    let playerId: String
    let playerName: String
    let status: String         // "going" | "declined"
    let declineReason: String
    let respondedAt: Date
}
