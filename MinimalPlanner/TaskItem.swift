//
//  TaskItem.swift
//  MinimalPlanner
//
//  Created by Manan Shukla on 1/29/26.
//


//
//  Task.swift
//  MinimalPlanner
//
//  Task data model with priority and categories
//

import Foundation
import SwiftUI

// MARK: - Task Model
struct TaskItem: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var title: String
    var description: String?
    var isCompleted: Bool = false
    var priority: TaskPriority = .none
    var category: TaskCategory = .other
    var dueDate: Date?
    var dueTime: Date?
    var reminder: Date?
    var createdAt: Date = Date()
    var completedAt: Date?
    var subtasks: [Subtask] = []
    var notes: String?
    var isAISuggested: Bool = false
    var aiReason: String?
    
    // Computed properties
    var isOverdue: Bool {
        guard let dueDate = dueDate, !isCompleted else { return false }
        return dueDate < Date()
    }
    
    var isDueToday: Bool {
        guard let dueDate = dueDate else { return false }
        return Calendar.current.isDateInToday(dueDate)
    }
    
    var isDueTomorrow: Bool {
        guard let dueDate = dueDate else { return false }
        return Calendar.current.isDateInTomorrow(dueDate)
    }
    
    var completionPercentage: Double {
        guard !subtasks.isEmpty else { return isCompleted ? 1.0 : 0.0 }
        let completed = subtasks.filter { $0.isCompleted }.count
        return Double(completed) / Double(subtasks.count)
    }
    
    var formattedDueDate: String? {
        guard let dueDate = dueDate else { return nil }
        
        if Calendar.current.isDateInToday(dueDate) {
            return "Today"
        } else if Calendar.current.isDateInTomorrow(dueDate) {
            return "Tomorrow"
        } else if Calendar.current.isDateInYesterday(dueDate) {
            return "Yesterday"
        } else {
            let formatter = DateFormatter()
            formatter.dateFormat = "MMM d"
            return formatter.string(from: dueDate)
        }
    }
    
    var formattedDueTime: String? {
        guard let dueTime = dueTime else { return nil }
        let formatter = DateFormatter()
        formatter.dateFormat = "h:mm a"
        return formatter.string(from: dueTime)
    }
}

// MARK: - Subtask
struct Subtask: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var title: String
    var isCompleted: Bool = false
}

// MARK: - Task Priority
enum TaskPriority: String, Codable, CaseIterable {
    case high = "High"
    case medium = "Medium"
    case low = "Low"
    case none = "None"
    
    var sortOrder: Int {
        switch self {
        case .high: return 0
        case .medium: return 1
        case .low: return 2
        case .none: return 3
        }
    }
    
    var icon: String {
        switch self {
        case .high: return "exclamationmark.3"
        case .medium: return "exclamationmark.2"
        case .low: return "exclamationmark"
        case .none: return "minus"
        }
    }
}

// MARK: - Task Category
enum TaskCategory: String, Codable, CaseIterable {
    case work = "Work"
    case personal = "Personal"
    case health = "Health"
    case finance = "Finance"
    case shopping = "Shopping"
    case other = "Other"
}

// MARK: - Task Filter
enum TaskFilter: String, CaseIterable {
    case all = "All"
    case today = "Today"
    case upcoming = "Upcoming"
    case overdue = "Overdue"
    case completed = "Completed"
    
    var icon: String {
        switch self {
        case .all: return "tray.full"
        case .today: return "sun.max"
        case .upcoming: return "calendar"
        case .overdue: return "exclamationmark.triangle"
        case .completed: return "checkmark.circle"
        }
    }
}

// MARK: - Sample Tasks for Preview
extension TaskItem {
    static let sampleTasks: [TaskItem] = [
        TaskItem(
            title: "Prepare Q4 Budget Presentation",
            description: "Create slides for the quarterly budget review meeting",
            priority: .high,
            category: .work,
            dueDate: Date(),
            subtasks: [
                Subtask(title: "Gather financial data", isCompleted: true),
                Subtask(title: "Create charts", isCompleted: false),
                Subtask(title: "Write executive summary", isCompleted: false)
            ]
        ),
        TaskItem(
            title: "Gym workout",
            description: "Leg day - squats, lunges, deadlifts",
            priority: .medium,
            category: .health,
            dueDate: Date()
        ),
        TaskItem(
            title: "Buy groceries",
            description: "Milk, eggs, bread, vegetables",
            priority: .low,
            category: .shopping,
            dueDate: Calendar.current.date(byAdding: .day, value: 1, to: Date())
        ),
        TaskItem(
            title: "Call mom",
            priority: .medium,
            category: .personal,
            dueDate: Date()
        ),
        TaskItem(
            title: "Pay electricity bill",
            priority: .high,
            category: .finance,
            dueDate: Calendar.current.date(byAdding: .day, value: 2, to: Date())
        )
    ]
}