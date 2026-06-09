//
//  PlayerEventRo.swift
//  CoachHub
//
//  Created by Air AC on 2026/5/28.
//

import Foundation
//  PlayerEventRow.swift
//  CoachHub

import SwiftUI

struct PlayerEventRow: View {
    let event: TeamEvent
    let playerId: String
    let playerName: String
    @ObservedObject var eventViewModel: EventViewModel

    @State private var showDeclineSheet = false
    @State private var declineReason = ""
    @State private var isSubmitting = false
    @State private var errorMessage = ""

    private var myResponse: EventResponse? {
        eventViewModel.responses.first { $0.eventId == event.id && $0.playerId == playerId }
    }

    private var eventTypeIcon: String {
        switch event.eventType {
        case "game":       return "sportscourt.fill"
        case "tournament": return "trophy.fill"
        default:           return "figure.run"
        }
    }
    private var eventTypeColor: Color {
        switch event.eventType {
        case "game":       return .blue
        case "tournament": return .orange
        default:           return .green
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: eventTypeIcon).foregroundColor(eventTypeColor)
                VStack(alignment: .leading, spacing: 2) {
                    Text(event.title).font(.headline)
                    Text(event.teamName).font(.caption).foregroundColor(.gray)
                }
                Spacer()
                responseBadge
            }

            Label(event.date.formatted(date: .abbreviated, time: .shortened),
                  systemImage: "calendar")
                .font(.caption).foregroundColor(.gray)

            Label(event.location, systemImage: "mappin.circle")
                .font(.caption).foregroundColor(.gray)

            if !event.description.isEmpty {
                Text(event.description)
                    .font(.caption).foregroundColor(.secondary)
                    .lineLimit(2)
            }

            if !errorMessage.isEmpty {
                Text(errorMessage).font(.caption).foregroundColor(.red)
            }

            // Action buttons
            if isSubmitting {
                ProgressView().frame(maxWidth: .infinity)
            } else {
                HStack(spacing: 12) {
                    Button(myResponse?.status == "going" ? "✓ Going" : "Going") {
                        respond(status: "going")
                    }
                    .font(.caption)
                    .padding(.horizontal, 14).padding(.vertical, 8)
                    .background(myResponse?.status == "going" ? Color.green : Color.green.opacity(0.15))
                    .foregroundColor(myResponse?.status == "going" ? .white : .green)
                    .cornerRadius(8)

                    Button(myResponse?.status == "declined" ? "✗ Declined" : "Decline") {
                        showDeclineSheet = true
                    }
                    .font(.caption)
                    .padding(.horizontal, 14).padding(.vertical, 8)
                    .background(myResponse?.status == "declined" ? Color.red : Color.red.opacity(0.15))
                    .foregroundColor(myResponse?.status == "declined" ? .white : .red)
                    .cornerRadius(8)
                }
            }
        }
        .padding(.vertical, 6)
        .sheet(isPresented: $showDeclineSheet) {
            DeclineReasonSheet(
                eventTitle:    event.title,
                declineReason: $declineReason,
                onSubmit: {
                    showDeclineSheet = false
                    respond(status: "declined", reason: declineReason)
                    declineReason = ""
                },
                onCancel: {
                    showDeclineSheet = false
                    declineReason = ""
                }
            )
        }
        .onAppear {
            eventViewModel.fetchPlayerResponses(
                playerId:  playerId,
                eventIds:  [event.id]
            )
        }
    }

    @ViewBuilder
    private var responsebadge: some View {
        if let r = myResponse {
            Text(r.status == "going" ? "Going" : "Declined")
                .font(.caption2).bold()
                .padding(.horizontal, 8).padding(.vertical, 4)
                .background(r.status == "going" ? Color.green.opacity(0.15) : Color.red.opacity(0.15))
                .foregroundColor(r.status == "going" ? .green : .red)
                .cornerRadius(6)
        }
    }

    // Fix capitalisation — Swift is case-sensitive
    private var responseBadge: some View { responsebadge }

    private func respond(status: String, reason: String = "") {
        isSubmitting = true
        errorMessage = ""
        eventViewModel.respondToEvent(
            event:         event,
            playerId:      playerId,
            playerName:    playerName,
            status:        status,
            declineReason: reason
        ) { error in
            isSubmitting = false
            if let error { errorMessage = error }
            else {
                eventViewModel.fetchPlayerResponses(
                    playerId: playerId,
                    eventIds: [event.id]
                )
            }
        }
    }
}

struct DeclineReasonSheet: View {
    let eventTitle: String
    @Binding var declineReason: String
    let onSubmit: () -> Void
    let onCancel: () -> Void
    @FocusState private var focused: Bool

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 16) {
                Text("Why can't you make it to \(eventTitle)?")
                    .font(.headline)

                TextEditor(text: $declineReason)
                    .frame(minHeight: 120)
                    .padding(8)
                    .background(Color(.systemGray6))
                    .cornerRadius(10)
                    .focused($focused)

                if declineReason.trimmingCharacters(in: .whitespaces).isEmpty {
                    Text("A reason is required to decline.")
                        .font(.caption).foregroundColor(.orange)
                }

                Spacer()
            }
            .padding()
            .onAppear { focused = true }
            .navigationTitle("Decline Event")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") { onCancel() }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Submit") { onSubmit() }
                        .disabled(declineReason.trimmingCharacters(in: .whitespaces).isEmpty)
                        .bold()
                }
            }
        }
    }
}
