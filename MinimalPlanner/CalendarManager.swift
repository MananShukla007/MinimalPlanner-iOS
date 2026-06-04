//
//  CalendarManager.swift
//  MinimalPlanner
//
//  Calendar integration with iOS EventKit (syncs with Outlook, Google, etc.)
//

import Foundation
import EventKit
import Combine
import SwiftUI

// MARK: - Calendar Manager
class CalendarManager: ObservableObject {
    private let eventStore = EKEventStore()
    
    @Published var events: [CalendarEvent] = []
    @Published var calendars: [EKCalendar] = []
    @Published var selectedCalendars: Set<String> = []
    @Published var authorizationStatus: EKAuthorizationStatus = .notDetermined
    @Published var isLoading: Bool = false
    @Published var error: String?
    
    // Date range for fetching
    @Published var selectedDate: Date = Date()
    @Published var viewMode: CalendarViewMode = .week
    
    init() {
        checkAuthorization()
    }
    
    // MARK: - Authorization
    func checkAuthorization() {
        let status = EKEventStore.authorizationStatus(for: .event)
        DispatchQueue.main.async {
            self.authorizationStatus = status
        }
        
        if status == .authorized || status == .fullAccess {
            loadCalendars()
            fetchEvents()
        }
    }
    
    func requestAccess() async -> Bool {
        do {
            // iOS 17+ uses new API
            if #available(iOS 17.0, *) {
                let granted = try await eventStore.requestFullAccessToEvents()
                await MainActor.run {
                    self.authorizationStatus = granted ? .fullAccess : .denied
                    if granted {
                        self.loadCalendars()
                        self.fetchEvents()
                    }
                }
                return granted
            } else {
                // Fallback for older iOS
                let granted = try await eventStore.requestAccess(to: .event)
                await MainActor.run {
                    self.authorizationStatus = granted ? .authorized : .denied
                    if granted {
                        self.loadCalendars()
                        self.fetchEvents()
                    }
                }
                return granted
            }
        } catch {
            await MainActor.run {
                self.error = error.localizedDescription
            }
            return false
        }
    }
    
    // MARK: - Load Calendars
    func loadCalendars() {
        let allCalendars = eventStore.calendars(for: .event)
        DispatchQueue.main.async {
            self.calendars = allCalendars
            // Select all calendars by default
            if self.selectedCalendars.isEmpty {
                self.selectedCalendars = Set(allCalendars.map { $0.calendarIdentifier })
            }
        }
    }
    
    // MARK: - Fetch Events
    func fetchEvents() {
        guard authorizationStatus == .authorized || authorizationStatus == .fullAccess else { return }
        
        isLoading = true
        
        let calendar = Calendar.current
        var startDate: Date
        var endDate: Date
        
        switch viewMode {
        case .day:
            startDate = calendar.startOfDay(for: selectedDate)
            endDate = calendar.date(byAdding: .day, value: 1, to: startDate) ?? startDate
        case .week:
            let weekStart = calendar.date(from: calendar.dateComponents([.yearForWeekOfYear, .weekOfYear], from: selectedDate)) ?? selectedDate
            startDate = weekStart
            endDate = calendar.date(byAdding: .day, value: 7, to: weekStart) ?? weekStart
        case .month:
            let monthStart = calendar.date(from: calendar.dateComponents([.year, .month], from: selectedDate)) ?? selectedDate
            startDate = monthStart
            endDate = calendar.date(byAdding: .month, value: 1, to: monthStart) ?? monthStart
        }
        
        let selectedCals = calendars.filter { selectedCalendars.contains($0.calendarIdentifier) }
        
        guard !selectedCals.isEmpty else {
            DispatchQueue.main.async {
                self.events = []
                self.isLoading = false
            }
            return
        }
        
        let predicate = eventStore.predicateForEvents(withStart: startDate, end: endDate, calendars: selectedCals)
        let ekEvents = eventStore.events(matching: predicate)
        
        let calendarEvents = ekEvents.map { CalendarEvent(from: $0) }
        
        DispatchQueue.main.async {
            self.events = calendarEvents.sorted { $0.startDate < $1.startDate }
            self.isLoading = false
        }
    }
    
    // MARK: - Get Events for Date
    func events(for date: Date) -> [CalendarEvent] {
        let calendar = Calendar.current
        return events.filter { calendar.isDate($0.startDate, inSameDayAs: date) }
    }
    
    func todayEvents() -> [CalendarEvent] {
        events(for: Date())
    }
    
    func upcomingEvents(limit: Int = 5) -> [CalendarEvent] {
        let now = Date()
        return events
            .filter { $0.startDate > now }
            .sorted { $0.startDate < $1.startDate }
            .prefix(limit)
            .map { $0 }
    }
    
    // MARK: - Create Event
    func createEvent(
        title: String,
        startDate: Date,
        endDate: Date,
        location: String? = nil,
        notes: String? = nil,
        isAllDay: Bool = false,
        calendar: EKCalendar? = nil
    ) async -> Bool {
        guard authorizationStatus == .authorized || authorizationStatus == .fullAccess else {
            return false
        }
        
        let event = EKEvent(eventStore: eventStore)
        event.title = title
        event.startDate = startDate
        event.endDate = endDate
        event.location = location
        event.notes = notes
        event.isAllDay = isAllDay
        event.calendar = calendar ?? eventStore.defaultCalendarForNewEvents
        
        do {
            try eventStore.save(event, span: .thisEvent)
            await MainActor.run {
                self.fetchEvents()
            }
            return true
        } catch {
            await MainActor.run {
                self.error = error.localizedDescription
            }
            return false
        }
    }
    
    // MARK: - Delete Event
    func deleteEvent(_ event: CalendarEvent) async -> Bool {
        guard let ekEvent = event.ekEvent else { return false }
        
        do {
            try eventStore.remove(ekEvent, span: .thisEvent)
            await MainActor.run {
                self.fetchEvents()
            }
            return true
        } catch {
            await MainActor.run {
                self.error = error.localizedDescription
            }
            return false
        }
    }
    
    // MARK: - Toggle Calendar Selection
    func toggleCalendar(_ calendarId: String) {
        if selectedCalendars.contains(calendarId) {
            selectedCalendars.remove(calendarId)
        } else {
            selectedCalendars.insert(calendarId)
        }
        fetchEvents()
    }
    
    // MARK: - Navigation
    func goToToday() {
        selectedDate = Date()
        fetchEvents()
    }
    
    func goToPrevious() {
        let calendar = Calendar.current
        switch viewMode {
        case .day:
            selectedDate = calendar.date(byAdding: .day, value: -1, to: selectedDate) ?? selectedDate
        case .week:
            selectedDate = calendar.date(byAdding: .weekOfYear, value: -1, to: selectedDate) ?? selectedDate
        case .month:
            selectedDate = calendar.date(byAdding: .month, value: -1, to: selectedDate) ?? selectedDate
        }
        fetchEvents()
    }
    
    func goToNext() {
        let calendar = Calendar.current
        switch viewMode {
        case .day:
            selectedDate = calendar.date(byAdding: .day, value: 1, to: selectedDate) ?? selectedDate
        case .week:
            selectedDate = calendar.date(byAdding: .weekOfYear, value: 1, to: selectedDate) ?? selectedDate
        case .month:
            selectedDate = calendar.date(byAdding: .month, value: 1, to: selectedDate) ?? selectedDate
        }
        fetchEvents()
    }
    
    func selectDate(_ date: Date) {
        selectedDate = date
        fetchEvents()
    }
    
    // MARK: - Helper Methods
    func hasEvents(on date: Date) -> Bool {
        !events(for: date).isEmpty
    }
    
    func eventCount(on date: Date) -> Int {
        events(for: date).count
    }
    
    // Week dates for week view
    func weekDates() -> [Date] {
        let calendar = Calendar.current
        let weekStart = calendar.date(from: calendar.dateComponents([.yearForWeekOfYear, .weekOfYear], from: selectedDate)) ?? selectedDate
        
        return (0..<7).compactMap { dayOffset in
            calendar.date(byAdding: .day, value: dayOffset, to: weekStart)
        }
    }
    
    // Month dates for month view
    func monthDates() -> [[Date?]] {
        let calendar = Calendar.current
        
        guard let monthStart = calendar.date(from: calendar.dateComponents([.year, .month], from: selectedDate)),
              let monthRange = calendar.range(of: .day, in: .month, for: selectedDate) else {
            return []
        }
        
        let firstWeekday = calendar.component(.weekday, from: monthStart)
        let offsetDays = (firstWeekday - calendar.firstWeekday + 7) % 7
        
        var dates: [Date?] = Array(repeating: nil, count: offsetDays)
        
        for day in monthRange {
            if let date = calendar.date(byAdding: .day, value: day - 1, to: monthStart) {
                dates.append(date)
            }
        }
        
        // Pad to complete weeks
        while dates.count % 7 != 0 {
            dates.append(nil)
        }
        
        // Split into weeks
        return stride(from: 0, to: dates.count, by: 7).map {
            Array(dates[$0..<min($0 + 7, dates.count)])
        }
    }
}

// MARK: - Calendar View Mode
enum CalendarViewMode: String, CaseIterable {
    case day = "Day"
    case week = "Week"
    case month = "Month"
    
    var icon: String {
        switch self {
        case .day: return "sun.max"
        case .week: return "calendar.day.timeline.left"
        case .month: return "calendar"
        }
    }
}

// MARK: - Date Extensions
extension Date {
    var startOfDay: Date {
        Calendar.current.startOfDay(for: self)
    }
    
    var endOfDay: Date {
        Calendar.current.date(bySettingHour: 23, minute: 59, second: 59, of: self) ?? self
    }
    
    var isToday: Bool {
        Calendar.current.isDateInToday(self)
    }
    
    var isTomorrow: Bool {
        Calendar.current.isDateInTomorrow(self)
    }
    
    var isThisWeek: Bool {
        Calendar.current.isDate(self, equalTo: Date(), toGranularity: .weekOfYear)
    }
    
    var dayOfWeek: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "EEE"
        return formatter.string(from: self)
    }
    
    var dayNumber: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "d"
        return formatter.string(from: self)
    }
    
    var monthYearString: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMMM yyyy"
        return formatter.string(from: self)
    }
    
    var shortDateString: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMM d"
        return formatter.string(from: self)
    }
}
