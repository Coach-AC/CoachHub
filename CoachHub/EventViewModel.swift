//
//  EventViewModel.swift
//  CoachHub
//
//  Created by Air AC on 2026/5/26.
//

import Foundation
//  EventViewModel.swift
//  CoachHub

import Foundation
import FirebaseFirestore
import Combine

@MainActor
class EventViewModel: ObservableObject {
    @Published var events: [TeamEvent] = []
    @Published var responses: [EventResponse] = []
    @Published var isLoading = false
    @Published var errorMessage = ""

    private let db = Firestore.firestore()

    // MARK: - Coach: Create event
    func createEvent(
        title: String,
        eventType: String,
        description: String,
        location: String,
        date: Date,
        team: Team,
        coachId: String,
        invitedPlayerIds: [String],
        completion: @escaping (String?) -> Void
    ) {
        let data: [String: Any] = [
            "teamId":           team.id,
            "teamName":         team.name,
            "coachId":          coachId,
            "title":            title,
            "eventType":        eventType,
            "description":      description,
            "location":         location,
            "date":             Timestamp(date: date),
            "invitedPlayerIds": invitedPlayerIds,
            "createdAt":        Timestamp()
        ]
        Task {
            do {
                try await db.collection("events").addDocument(data: data)
                completion(nil)
            } catch {
                completion(error.localizedDescription)
            }
        }
    }

    // MARK: - Coach: Fetch events for a team
    func fetchTeamEvents(teamId: String) {
        isLoading = true
        errorMessage = ""
        Task {
            do {
                let snapshot = try await db.collection("events")
                    .whereField("teamId", isEqualTo: teamId)
                    .getDocuments()
                events = snapshot.documents
                    .compactMap { Self.eventFrom(doc: $0) }
                    .sorted { $0.date < $1.date }
                isLoading = false
            } catch {
                isLoading = false
                errorMessage = error.localizedDescription
            }
        }
    }

    // MARK: - Coach: Fetch responses for one event
    func fetchResponses(eventId: String) {
        isLoading = true
        errorMessage = ""
        Task {
            do {
                let snapshot = try await db.collection("eventResponses")
                    .whereField("eventId", isEqualTo: eventId)
                    .getDocuments()
                responses = snapshot.documents.compactMap { Self.responseFrom(doc: $0) }
                isLoading = false
            } catch {
                isLoading = false
                errorMessage = error.localizedDescription
            }
        }
    }

    // MARK: - Player: Fetch events they are invited to
    func fetchPlayerEvents(playerId: String, teams: [Team]) {
        isLoading = true
        errorMessage = ""
        let teamIds = teams.map(\.id)
        guard !teamIds.isEmpty else {
            events = []
            isLoading = false
            return
        }
        Task {
            do {
                var fetched: [TeamEvent] = []
                let chunks = stride(from: 0, to: teamIds.count, by: 30).map {
                    Array(teamIds[$0..<min($0 + 30, teamIds.count)])
                }
                for chunk in chunks {
                    let snapshot = try await db.collection("events")
                        .whereField("teamId", in: chunk)
                        .getDocuments()
                    fetched += snapshot.documents
                        .compactMap { Self.eventFrom(doc: $0) }
                        .filter { $0.invitedPlayerIds.contains(playerId) }
                }
                events = fetched.sorted { $0.date < $1.date }
                isLoading = false
            } catch {
                isLoading = false
                errorMessage = error.localizedDescription
            }
        }
    }

    // MARK: - Player: Submit or update response
    func respondToEvent(
        event: TeamEvent,
        playerId: String,
        playerName: String,
        status: String,
        declineReason: String = "",
        completion: @escaping (String?) -> Void
    ) {
        let docId = "\(event.id)_\(playerId)"
        let data: [String: Any] = [
            "eventId":       event.id,
            "playerId":      playerId,
            "playerName":    playerName,
            "status":        status,
            "declineReason": declineReason,
            "respondedAt":   Timestamp()
        ]
        Task {
            do {
                try await db.collection("eventResponses").document(docId).setData(data)
                completion(nil)
            } catch {
                completion(error.localizedDescription)
            }
        }
    }

    // MARK: - Player: Fetch their own responses (to know current status)
    func fetchPlayerResponses(playerId: String, eventIds: [String]) {
        guard !eventIds.isEmpty else { responses = []; return }
        Task {
            do {
                let chunks = stride(from: 0, to: eventIds.count, by: 30).map {
                    Array(eventIds[$0..<min($0 + 30, eventIds.count)])
                }
                var fetched: [EventResponse] = []
                for chunk in chunks {
                    let snapshot = try await db.collection("eventResponses")
                        .whereField("eventId", in: chunk)
                        .whereField("playerId", isEqualTo: playerId)
                        .getDocuments()
                    fetched += snapshot.documents.compactMap { Self.responseFrom(doc: $0) }
                }
                responses = fetched
            } catch {
                errorMessage = error.localizedDescription
            }
        }
    }

    // MARK: - Helpers
    private static func eventFrom(doc: QueryDocumentSnapshot) -> TeamEvent? {
        let data = doc.data()
        guard let datestamp = data["date"] as? Timestamp,
              let createdAt = data["createdAt"] as? Timestamp else { return nil }
        return TeamEvent(
            id:               doc.documentID,
            teamId:           data["teamId"]           as? String   ?? "",
            teamName:         data["teamName"]         as? String   ?? "",
            coachId:          data["coachId"]          as? String   ?? "",
            title:            data["title"]            as? String   ?? "",
            eventType:        data["eventType"]        as? String   ?? "activity",
            description:      data["description"]      as? String   ?? "",
            location:         data["location"]         as? String   ?? "",
            date:             datestamp.dateValue(),
            invitedPlayerIds: data["invitedPlayerIds"] as? [String] ?? [],
            createdAt:        createdAt.dateValue()
        )
    }

    private static func responseFrom(doc: QueryDocumentSnapshot) -> EventResponse? {
        let data = doc.data()
        guard let ts = data["respondedAt"] as? Timestamp else { return nil }
        return EventResponse(
            id:            doc.documentID,
            eventId:       data["eventId"]       as? String ?? "",
            playerId:      data["playerId"]       as? String ?? "",
            playerName:    data["playerName"]     as? String ?? "",
            status:        data["status"]         as? String ?? "",
            declineReason: data["declineReason"]  as? String ?? "",
            respondedAt:   ts.dateValue()
        )
    }
}
