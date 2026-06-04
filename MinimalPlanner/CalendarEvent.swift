//
//  CalendarEvent.swift
//  MinimalPlanner
//
//  Created by Manan Shukla on 1/29/26.
//


//
//  CalendarEvent.swift
//  MinimalPlanner
//
//  Calendar event model for Outlook/Calendar integration
//

import Foundation
import SwiftUI
import EventKit

// MARK: - Calendar Event Model
struct CalendarEvent: Identifiable, Equatable {
    var id: String
    var title: String
    var location: String?
    var notes: String?
    var startDate: Date
    var endDate: Date
    var isAllDay: Bool
    var calendarColor: Color
    var calendarName: String
    var attendees: [String]
    var isRecurring: Bool
    var recurrenceRule: String?
    var url: URL?
    var organizer: String?
    
    // Source tracking
    var sourceType: EventSource
    var ekEvent: EKEvent?
    
    // Computed Properties
    var duration: TimeInterval {
        endDate.timeIntervalSince(startDate)
    }
    
    var durationFormatted: String {
        let hours = Int(duration) / 3600
        let minutes = (Int(duration) % 3600) / 60
        
        if hours > 0 && minutes > 0 {
            return "\(hours)h \(minutes)m"
        } else if hours > 0 {
            return "\(hours)h"
        } else {
            return "\(minutes)m"
        }
    }
    
    var timeRangeFormatted: String {
        if isAllDay {
            return "All Day"
        }
        
        let formatter = DateFormatter()
        formatter.dateFormat = "h:mm a"
        
        let start = formatter.string(from: startDate)
        let end = formatter.string(from: endDate)
        
        return "\(start) - \(end)"
    }
    
    var startTimeFormatted: String {
        if isAllDay {
            return "All Day"
        }
        let formatter = DateFormatter()
        formatter.dateFormat = "h:mm a"
        return formatter.string(from: startDate)
    }
    
    var isHappeningNow: Bool {
        let now = Date()
        return now >= startDate && now <= endDate
    }
    
    var isUpcoming: Bool {
        return startDate > Date()
    }
    
    var isPast: Bool {
        return endDate < Date()
    }
    
    var minutesUntilStart: Int {
        let interval = startDate.timeIntervalSince(Date())
        return max(0, Int(interval / 60))
    }
    
    // Initialize from EKEvent
    init(from ekEvent: EKEvent) {
        self.id = ekEvent.eventIdentifier ?? UUID().uuidString
        self.title = ekEvent.title ?? "Untitled Event"
        self.location = ekEvent.location
        self.notes = ekEvent.notes
        self.startDate = ekEvent.startDate
        self.endDate = ekEvent.endDate
        self.isAllDay = ekEvent.isAllDay
        self.calendarColor = Color(cgColor: ekEvent.calendar.cgColor)
        self.calendarName = ekEvent.calendar.title
        self.isRecurring = ekEvent.hasRecurrenceRules
        self.url = ekEvent.url
        self.organizer = ekEvent.organizer?.name
        self.sourceType = .native
        self.ekEvent = ekEvent
        
        // Extract attendees
        self.attendees = ekEvent.attendees?.compactMap { $0.name } ?? []
        
        // Format recurrence rule
        if let rule = ekEvent.recurrenceRules?.first {
            self.recurrenceRule = formatRecurrenceRule(rule)
        } else {
            self.recurrenceRule = nil
        }
    }
    
    // Manual initializer
    init(
        id: String = UUID().uuidString,
        title: String,
        location: String? = nil,
        notes: String? = nil,
        startDate: Date,
        endDate: Date,
        isAllDay: Bool = false,
        calendarColor: Color = AppTheme.primary,
        calendarName: String = "Default",
        attendees: [String] = [],
        isRecurring: Bool = false,
        recurrenceRule: String? = nil,
        url: URL? = nil,
        organizer: String? = nil,
        sourceType: EventSource = .native
    ) {
        self.id = id
        self.title = title
        self.location = location
        self.notes = notes
        self.startDate = startDate
        self.endDate = endDate
        self.isAllDay = isAllDay
        self.calendarColor = calendarColor
        self.calendarName = calendarName
        self.attendees = attendees
        self.isRecurring = isRecurring
        self.recurrenceRule = recurrenceRule
        self.url = url
        self.organizer = organizer
        self.sourceType = sourceType
        self.ekEvent = nil
    }
}

// MARK: - Event Source
enum EventSource: String, Codable {
    case native = "Native"
    case outlook = "Outlook"
    case google = "Google"
    case manual = "Manual"
}

// MARK: - Helper Functions
private func formatRecurrenceRule(_ rule: EKRecurrenceRule) -> String {
    switch rule.frequency {
    case .daily:
        return rule.interval == 1 ? "Daily" : "Every \(rule.interval) days"
    case .weekly:
        return rule.interval == 1 ? "Weekly" : "Every \(rule.interval) weeks"
    case .monthly:
        return rule.interval == 1 ? "Monthly" : "Every \(rule.interval) months"
    case .yearly:
        return rule.interval == 1 ? "Yearly" : "Every \(rule.interval) years"
    @unknown default:
        return "Recurring"
    }
}

// MARK: - Day Events Container
struct DayEvents: Identifiable {
    var id: Date { date }
    var date: Date
    var events: [CalendarEvent]
    
    var sortedEvents: [CalendarEvent] {
        events.sorted { $0.startDate < $1.startDate }
    }
    
    var allDayEvents: [CalendarEvent] {
        events.filter { $0.isAllDay }
    }
    
    var timedEvents: [CalendarEvent] {
        events.filter { !$0.isAllDay }.sorted { $0.startDate < $1.startDate }
    }
}

// MARK: - Sample Events
extension CalendarEvent {
    static let sampleEvents: [CalendarEvent] = [
        CalendarEvent(
            title: "Team Standup",
            location: "Zoom Meeting",
            startDate: Calendar.current.date(bySettingHour: 9, minute: 0, second: 0, of: Date())!,
            endDate: Calendar.current.date(bySettingHour: 9, minute: 30, second: 0, of: Date())!,
            calendarColor: Color(hex: "6366F1"),
            calendarName: "Work",
            isRecurring: true,
            recurrenceRule: "Daily"
        ),
        CalendarEvent(
            title: "Q4 Budget Review",
            location: "Conference Room A",
            notes: "Bring laptop and financial reports",
            startDate: Calendar.current.date(bySettingHour: 14, minute: 0, second: 0, of: Date())!,
            endDate: Calendar.current.date(bySettingHour: 15, minute: 30, second: 0, of: Date())!,
            calendarColor: Color(hex: "EC4899"),
            calendarName: "Work",
            attendees: ["John Smith", "Sarah Johnson", "Mike Wilson"]
        ),
        CalendarEvent(
            title: "Gym Session",
            location: "Fitness Center",
            startDate: Calendar.current.date(bySettingHour: 18, minute: 0, second: 0, of: Date())!,
            endDate: Calendar.current.date(bySettingHour: 19, minute: 0, second: 0, of: Date())!,
            calendarColor: Color(hex: "10B981"),
            calendarName: "Personal",
            isRecurring: true,
            recurrenceRule: "Weekly"
        ),
        CalendarEvent(
            title: "Mom's Birthday",
            startDate: Calendar.current.date(byAdding: .day, value: 2, to: Date())!,
            endDate: Calendar.current.date(byAdding: .day, value: 2, to: Date())!,
            isAllDay: true,
            calendarColor: Color(hex: "F59E0B"),
            calendarName: "Family"
        )
    ]
}