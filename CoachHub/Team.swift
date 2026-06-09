//
//  Team.swift
//  CoachHub
//
//  Created by Air AC on 2026/5/19.
//
import Foundation

struct Team: Identifiable {
    let id: String
    let name: String
    let description: String
    let coachId: String
    let coachName: String
    let teamCode: String
    let logoURL: String
    let ageGroup: String
    let location: String
    let level: String
}
