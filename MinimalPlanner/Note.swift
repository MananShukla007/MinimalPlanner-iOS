//
//  Note.swift
//  MinimalPlanner
//
//  Created by Manan Shukla on 1/29/26.
//


//
//  Note.swift
//  MinimalPlanner
//
//  Note data model with folders and AI features
//

import Foundation
import SwiftUI

// MARK: - Note Model
struct Note: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var title: String
    var content: String
    var folder: NoteFolder = .general
    var createdAt: Date = Date()
    var updatedAt: Date = Date()
    var isPinned: Bool = false
    var color: NoteColor = .default
    var tags: [String] = []
    
    // AI Generated Content
    var aiSummary: String?
    var aiExtractedTasks: [String]?
    var aiKeyPoints: [String]?
    
    // Computed Properties
    var preview: String {
        let maxLength = 100
        if content.count <= maxLength {
            return content
        }
        return String(content.prefix(maxLength)) + "..."
    }
    
    var wordCount: Int {
        content.split(separator: " ").count
    }
    
    var formattedDate: String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .abbreviated
        return formatter.localizedString(for: updatedAt, relativeTo: Date())
    }
    
    var formattedFullDate: String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter.string(from: updatedAt)
    }
}

// MARK: - Note Folder
enum NoteFolder: String, Codable, CaseIterable {
    case general = "General"
    case work = "Work"
    case personal = "Personal"
    case ideas = "Ideas"
    case meetings = "Meetings"
    case journal = "Journal"
    
    var icon: String {
        switch self {
        case .general: return "folder"
        case .work: return "briefcase"
        case .personal: return "person"
        case .ideas: return "lightbulb"
        case .meetings: return "person.3"
        case .journal: return "book"
        }
    }
    
    var color: Color {
        switch self {
        case .general: return AppTheme.textSecondary
        case .work: return Color(hex: "6366F1")
        case .personal: return Color(hex: "EC4899")
        case .ideas: return Color(hex: "F59E0B")
        case .meetings: return Color(hex: "10B981")
        case .journal: return Color(hex: "8B5CF6")
        }
    }
}

// MARK: - Note Color
enum NoteColor: String, Codable, CaseIterable {
    case `default` = "Default"
    case red = "Red"
    case orange = "Orange"
    case yellow = "Yellow"
    case green = "Green"
    case blue = "Blue"
    case purple = "Purple"
    case pink = "Pink"
    
    var color: Color {
        switch self {
        case .default: return AppTheme.cardBackground
        case .red: return Color(hex: "FEE2E2")
        case .orange: return Color(hex: "FFEDD5")
        case .yellow: return Color(hex: "FEF3C7")
        case .green: return Color(hex: "D1FAE5")
        case .blue: return Color(hex: "DBEAFE")
        case .purple: return Color(hex: "EDE9FE")
        case .pink: return Color(hex: "FCE7F3")
        }
    }
    
    var accentColor: Color {
        switch self {
        case .default: return AppTheme.primary
        case .red: return Color(hex: "DC2626")
        case .orange: return Color(hex: "EA580C")
        case .yellow: return Color(hex: "CA8A04")
        case .green: return Color(hex: "16A34A")
        case .blue: return Color(hex: "2563EB")
        case .purple: return Color(hex: "7C3AED")
        case .pink: return Color(hex: "DB2777")
        }
    }
}

// MARK: - Sample Notes
extension Note {
    static let sampleNotes: [Note] = [
        Note(
            title: "Project Kickoff Meeting",
            content: """
            Attendees: John, Sarah, Mike, Lisa
            
            Key Discussion Points:
            - Timeline: 3 months for MVP
            - Budget: $50,000 allocated
            - Tech stack: Swift, Node.js, PostgreSQL
            
            Action Items:
            - John to create project timeline by Friday
            - Sarah to set up development environment
            - Mike to prepare design mockups
            - Lisa to coordinate with stakeholders
            
            Next meeting: Tuesday 2pm
            """,
            folder: .meetings,
            isPinned: true,
            color: .blue
        ),
        Note(
            title: "App Ideas Brainstorm",
            content: """
            1. AI-powered meal planner
            2. Habit tracker with social features
            3. Virtual plant care app
            4. Local event discovery
            5. Mindfulness reminder app
            
            Research needed:
            - Market analysis
            - Competitor review
            - User interviews
            """,
            folder: .ideas,
            color: .yellow,
            tags: ["startup", "apps", "brainstorm"]
        ),
        Note(
            title: "Weekly Reflection",
            content: """
            What went well:
            - Completed the presentation ahead of schedule
            - Had a great workout routine
            - Spent quality time with family
            
            What could be improved:
            - Need to wake up earlier
            - Should reduce screen time before bed
            - Drink more water
            
            Goals for next week:
            - Finish reading current book
            - Start learning Spanish
            - Cook at home more often
            """,
            folder: .journal,
            color: .purple
        )
    ]
}