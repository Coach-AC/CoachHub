//
//  PendingApprovalsView.swift
//  CoachHub
//
//  Created by Air AC on 2026/5/19.
//

import SwiftUI

struct PendingApprovalsView: View {
    let team: Team
    @ObservedObject var teamViewModel: TeamViewModel
    @Environment(\.dismiss) var dismiss

    var body: some View {
        NavigationView {
            Group {
                if teamViewModel.pendingMembers.isEmpty {
                    VStack(spacing: 16) {
                        Image(systemName: "checkmark.circle")
                            .font(.system(size: 50)).foregroundColor(.green)
                        Text("No pending requests").font(.title3).foregroundColor(.gray)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    List(teamViewModel.pendingMembers) { member in
                        HStack {
                            VStack(alignment: .leading) {
                                Text(member.userName).font(.headline)
                                Text("Wants to join \(team.name)").font(.caption).foregroundColor(.gray)
                            }
                            Spacer()
                            Button("Approve") {
                                teamViewModel.approveMember(docId: member.id) { error in
                                    if error == nil {
                                        teamViewModel.fetchPendingMembers(teamId: team.id)
                                    }
                                }
                            }
                            .padding(8).background(Color.green).foregroundColor(.white).cornerRadius(8)
                        }
                    }
                }
            }
            .navigationTitle("Pending — \(team.name)")
            .navigationBarItems(trailing: Button("Done") { dismiss() })
        }
    }
}
