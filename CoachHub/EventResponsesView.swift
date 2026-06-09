//
//  EventResponsesView.swift
//  CoachHub
//
//  Created by Air AC on 2026/5/26.
//

import Foundation
//  EventResponsesView.swift
//  CoachHub

import SwiftUI

struct EventResponsesView: View {
    let event: TeamEvent
    @ObservedObject var eventViewModel: EventViewModel
    @Environment(\.dismiss) var dismiss

    private var going: [EventResponse] {
        eventViewModel.responses.filter { $0.status == "going" }
    }
    private var declined: [EventResponse] {
        eventViewModel.responses.filter { $0.status == "declined" }
    }
    private var respondedIds: Set<String> {
        Set(eventViewModel.responses.map(\.playerId))
    }
    private var pendingCount: Int {
        event.invitedPlayerIds.filter { !respondedIds.contains($0) }.count
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    HStack(spacing: 0) {
                        statCell(count: going.count,   label: "Going",   color: .green)
                        Divider()
                        statCell(count: declined.count, label: "Declined", color: .red)
                        Divider()
                        statCell(count: pendingCount,  label: "Pending",  color: .orange)
                    }
                    .frame(height: 70)
                }
                .listRowInsets(EdgeInsets())

                if !going.isEmpty {
                    Section("Going (\(going.count))") {
                        ForEach(going) { r in
                            HStack {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundColor(.green)
                                Text(r.playerName)
                            }
                        }
                    }
                }

                if !declined.isEmpty {
                    Section("Declined (\(declined.count))") {
                        ForEach(declined) { r in
                            VStack(alignment: .leading, spacing: 4) {
                                HStack {
                                    Image(systemName: "xmark.circle.fill")
                                        .foregroundColor(.red)
                                    Text(r.playerName).font(.headline)
                                }
                                if !r.declineReason.isEmpty {
                                    Text("Reason: \(r.declineReason)")
                                        .font(.caption).foregroundColor(.gray)
                                        .padding(.leading, 24)
                                }
                            }
                            .padding(.vertical, 2)
                        }
                    }
                }

                if pendingCount > 0 {
                    Section("No response yet (\(pendingCount))") {
                        Text("\(pendingCount) player(s) haven't responded")
                            .font(.caption).foregroundColor(.gray)
                    }
                }
            }
            .navigationTitle(event.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
            .onAppear { eventViewModel.fetchResponses(eventId: event.id) }
        }
    }

    private func statCell(count: Int, label: String, color: Color) -> some View {
        VStack(spacing: 4) {
            Text("\(count)").font(.title2).bold().foregroundColor(color)
            Text(label).font(.caption).foregroundColor(.gray)
        }
        .frame(maxWidth: .infinity)
    }
}
