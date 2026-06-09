//
//  CoachEventsView.swift
//  CoachHub
//
//  Created by Air AC on 2026/5/26.
//

import Foundation
//  CoachEventsView.swift
//  CoachHub

import SwiftUI
import FirebaseFirestore

struct CoachEventsView: View {
    let team: Team
    @ObservedObject var eventViewModel: EventViewModel
    @State private var showCreateEvent = false
    @State private var selectedEvent: TeamEvent? = nil

    var body: some View {
        NavigationStack {
            Group {
                if eventViewModel.isLoading {
                    ProgressView("Loading events...")
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else if eventViewModel.events.isEmpty {
                    VStack(spacing: 12) {
                        Image(systemName: "calendar.badge.plus")
                            .font(.system(size: 50)).foregroundColor(.gray)
                        Text("No events yet")
                            .font(.title3).foregroundColor(.gray)
                        Text("Tap + to publish an event for this team")
                            .font(.caption).foregroundColor(.gray)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    List(eventViewModel.events) { event in
                        CoachEventCard(event: event, eventViewModel: eventViewModel)
                    }
                }
            }
            .navigationTitle("Events — \(team.name)")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button { showCreateEvent = true } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .sheet(isPresented: $showCreateEvent, onDismiss: {
                eventViewModel.fetchTeamEvents(teamId: team.id)
            }) {
                // Presented from CoachDashboardView which passes the needed VMs
            }
            .onAppear { eventViewModel.fetchTeamEvents(teamId: team.id) }
        }
    }
}

struct CoachEventCard: View {
    let event: TeamEvent
    @ObservedObject var eventViewModel: EventViewModel
    @State private var showResponses = false
    @State private var goingCount = 0
    @State private var declinedCount = 0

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
                Image(systemName: eventTypeIcon)
                    .foregroundColor(eventTypeColor)
                Text(event.title).font(.headline)
                Spacer()
                Text(event.eventType.capitalized)
                    .font(.caption)
                    .padding(.horizontal, 8).padding(.vertical, 4)
                    .background(eventTypeColor.opacity(0.15))
                    .foregroundColor(eventTypeColor)
                    .cornerRadius(6)
            }

            Label(event.date.formatted(date: .abbreviated, time: .shortened),
                  systemImage: "calendar")
                .font(.caption).foregroundColor(.gray)

            Label(event.location, systemImage: "mappin.circle")
                .font(.caption).foregroundColor(.gray)

            // Response summary
            HStack(spacing: 16) {
                Label("\(goingCount) going", systemImage: "checkmark.circle.fill")
                    .font(.caption).foregroundColor(.green)
                Label("\(declinedCount) declined", systemImage: "xmark.circle.fill")
                    .font(.caption).foregroundColor(.red)
                let pending = event.invitedPlayerIds.count - goingCount - declinedCount
                if pending > 0 {
                    Label("\(pending) pending", systemImage: "clock")
                        .font(.caption).foregroundColor(.orange)
                }
                Spacer()
                Button("Responses") { showResponses = true }
                    .font(.caption)
                    .padding(.horizontal, 10).padding(.vertical, 6)
                    .background(Color.blue.opacity(0.1))
                    .foregroundColor(.blue).cornerRadius(6)
            }
        }
        .padding(.vertical, 6)
        .sheet(isPresented: $showResponses, onDismiss: {
            loadCounts()
        }) {
            EventResponsesView(event: event, eventViewModel: eventViewModel)
        }
        .onAppear { loadCounts() }
    }

    private func loadCounts() {
        Task {
            let snapshot = try? await Firestore.firestore()
                .collection("eventResponses")
                .whereField("eventId", isEqualTo: event.id)
                .getDocuments()
            guard let docs = snapshot?.documents else { return }
            goingCount   = docs.filter { $0.data()["status"] as? String == "going"    }.count
            declinedCount = docs.filter { $0.data()["status"] as? String == "declined" }.count
        }
    }
}
