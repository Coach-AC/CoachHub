//
//  PendingApprovalsView.swift
//  CoachHub
//
//  FIXES APPLIED:
//  #13 Added a "Reject" button alongside "Approve" — coaches can now deny bad requests
//      instead of having them pile up indefinitely
//

import SwiftUI

struct PendingApprovalsView: View {
    let team: Team
    @ObservedObject var teamViewModel: TeamViewModel
    @Environment(\.dismiss) var dismiss

    var body: some View {
        NavigationStack {
            Group {
                if teamViewModel.pendingMembers.isEmpty {
                    VStack(spacing: 16) {
                        Image(systemName: "checkmark.circle")
                            .font(.system(size: 50)).foregroundColor(.green)
                        Text("No pending requests")
                            .font(.title3).foregroundColor(.gray)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    List(teamViewModel.pendingMembers) { member in
                        HStack(spacing: 12) {
                            VStack(alignment: .leading) {
                                Text(member.userName).font(.headline)
                                Text("Wants to join \(team.name)")
                                    .font(.caption).foregroundColor(.gray)
                            }
                            Spacer()

                            // FIX #13: Reject button — removes the pending request
                            Button("Reject") {
                                teamViewModel.rejectMember(docId: member.id) { _ in
                                    teamViewModel.fetchPendingMembers(teamId: team.id)
                                }
                            }
                            .padding(8)
                            .background(Color.red.opacity(0.15))
                            .foregroundColor(.red)
                            .cornerRadius(8)

                            Button("Approve") {
                                teamViewModel.approveMember(docId: member.id) { _ in
                                    teamViewModel.fetchPendingMembers(teamId: team.id)
                                }
                            }
                            .padding(8)
                            .background(Color.green)
                            .foregroundColor(.white)
                            .cornerRadius(8)
                        }
                        .padding(.vertical, 4)
                    }
                }
            }
            .navigationTitle("Pending — \(team.name)")
            .navigationBarItems(trailing: Button("Done") { dismiss() })
        }
    }
}
