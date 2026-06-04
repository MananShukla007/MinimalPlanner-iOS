//
//  CalendarView.swift
//  MinimalPlanner
//
//  Created by Manan Shukla on 1/29/26.
//


//
//  CalendarView.swift
//  MinimalPlanner
//
//  Beautiful calendar with day/week/month views and smooth animations
//

import SwiftUI

struct CalendarView: View {
    @EnvironmentObject var calendarManager: CalendarManager
    @EnvironmentObject var hapticManager: HapticManager
    
    @State private var showingEventDetail: CalendarEvent?
    @State private var showingAddEvent = false
    @State private var dragOffset: CGFloat = 0
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Navigation Header
                calendarHeader
                
                // View Mode Picker
                viewModePicker
                
                // Calendar Content
                switch calendarManager.viewMode {
                case .day:
                    DayView()
                case .week:
                    WeekView()
                case .month:
                    MonthView()
                }
            }
            .background(AppTheme.background)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button {
                        hapticManager.buttonTap()
                        calendarManager.goToToday()
                    } label: {
                        Text("Today")
                            .font(.labelLarge())
                            .foregroundColor(AppTheme.primary)
                    }
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        hapticManager.buttonTap()
                        showingAddEvent = true
                    } label: {
                        Image(systemName: "plus")
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundColor(AppTheme.primary)
                    }
                }
            }
        }
        .sheet(item: $showingEventDetail) { event in
            EventDetailSheet(event: event)
        }
        .sheet(isPresented: $showingAddEvent) {
            AddEventSheet()
        }
    }
    
    // MARK: - Calendar Header
    private var calendarHeader: some View {
        HStack {
            Button {
                hapticManager.calendarDayChange()
                withAnimation(AppTheme.Animation.spring) {
                    calendarManager.goToPrevious()
                }
            } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(AppTheme.primary)
                    .frame(width: 44, height: 44)
            }
            
            Spacer()
            
            VStack(spacing: 2) {
                Text(calendarManager.selectedDate.monthYearString)
                    .font(.headlineLarge())
                    .foregroundColor(AppTheme.textPrimary)
                
                if calendarManager.viewMode == .week {
                    let dates = calendarManager.weekDates()
                    if let first = dates.first, let last = dates.last {
                        Text("\(first.shortDateString) - \(last.shortDateString)")
                            .font(.labelMedium())
                            .foregroundColor(AppTheme.textSecondary)
                    }
                }
            }
            .contentTransition(.numericText())
            
            Spacer()
            
            Button {
                hapticManager.calendarDayChange()
                withAnimation(AppTheme.Animation.spring) {
                    calendarManager.goToNext()
                }
            } label: {
                Image(systemName: "chevron.right")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(AppTheme.primary)
                    .frame(width: 44, height: 44)
            }
        }
        .padding(.horizontal, AppTheme.Spacing.md)
        .padding(.vertical, AppTheme.Spacing.sm)
    }
    
    // MARK: - View Mode Picker
    private var viewModePicker: some View {
        HStack(spacing: 4) {
            ForEach(CalendarViewMode.allCases, id: \.self) { mode in
                Button {
                    hapticManager.selection()
                    withAnimation(AppTheme.Animation.spring) {
                        calendarManager.viewMode = mode
                        calendarManager.fetchEvents()
                    }
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: mode.icon)
                            .font(.system(size: 12))
                        Text(mode.rawValue)
                            .font(.labelMedium())
                    }
                    .foregroundColor(calendarManager.viewMode == mode ? .white : AppTheme.textSecondary)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .background(
                        calendarManager.viewMode == mode
                        ? AppTheme.primary
                        : Color.clear
                    )
                    .cornerRadius(AppTheme.Radius.full)
                }
            }
        }
        .padding(4)
        .background(AppTheme.backgroundSecondary)
        .cornerRadius(AppTheme.Radius.full)
        .padding(.horizontal, AppTheme.Spacing.md)
        .padding(.bottom, AppTheme.Spacing.sm)
    }
}

// MARK: - Week View
struct WeekView: View {
    @EnvironmentObject var calendarManager: CalendarManager
    @EnvironmentObject var hapticManager: HapticManager
    
    var body: some View {
        VStack(spacing: 0) {
            // Week day strip
            weekDayStrip
            
            // Events for selected day
            ScrollView(showsIndicators: false) {
                LazyVStack(spacing: AppTheme.Spacing.sm) {
                    let dayEvents = calendarManager.events(for: calendarManager.selectedDate)
                    
                    if dayEvents.isEmpty {
                        emptyState
                    } else {
                        ForEach(dayEvents) { event in
                            WeekEventCard(event: event)
                                .transition(.asymmetric(
                                    insertion: .move(edge: .trailing).combined(with: .opacity),
                                    removal: .move(edge: .leading).combined(with: .opacity)
                                ))
                        }
                    }
                }
                .padding(.horizontal, AppTheme.Spacing.md)
                .padding(.vertical, AppTheme.Spacing.md)
                
                Spacer(minLength: 120)
            }
        }
    }
    
    private var weekDayStrip: some View {
        HStack(spacing: 0) {
            ForEach(calendarManager.weekDates(), id: \.self) { date in
                WeekDayCell(
                    date: date,
                    isSelected: Calendar.current.isDate(date, inSameDayAs: calendarManager.selectedDate),
                    hasEvents: calendarManager.hasEvents(on: date)
                ) {
                    hapticManager.calendarDayChange()
                    withAnimation(AppTheme.Animation.spring) {
                        calendarManager.selectDate(date)
                    }
                }
            }
        }
        .padding(.horizontal, AppTheme.Spacing.sm)
        .padding(.vertical, AppTheme.Spacing.sm)
        .background(AppTheme.cardBackground)
        .shadow(color: AppTheme.Shadow.light, radius: 4, x: 0, y: 2)
    }
    
    private var emptyState: some View {
        VStack(spacing: AppTheme.Spacing.md) {
            Image(systemName: "calendar.badge.checkmark")
                .font(.system(size: 48))
                .foregroundColor(AppTheme.textTertiary)
            
            Text("No events")
                .font(.headlineSmall())
                .foregroundColor(AppTheme.textSecondary)
            
            Text("Your schedule is clear for this day")
                .font(.bodySmall())
                .foregroundColor(AppTheme.textTertiary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, AppTheme.Spacing.xxl)
    }
}

struct WeekDayCell: View {
    let date: Date
    let isSelected: Bool
    let hasEvents: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: 6) {
                Text(date.dayOfWeek)
                    .font(.labelSmall())
                    .foregroundColor(isSelected ? .white : AppTheme.textSecondary)
                
                Text(date.dayNumber)
                    .font(.headlineMedium())
                    .foregroundColor(isSelected ? .white : (date.isToday ? AppTheme.primary : AppTheme.textPrimary))
                
                // Event indicator
                Circle()
                    .fill(hasEvents ? (isSelected ? .white : AppTheme.primary) : Color.clear)
                    .frame(width: 6, height: 6)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, AppTheme.Spacing.sm)
            .background(
                isSelected
                ? AppTheme.primary
                : (date.isToday ? AppTheme.primary.opacity(0.1) : Color.clear)
            )
            .cornerRadius(AppTheme.Radius.md)
        }
        .buttonStyle(.plain)
    }
}

struct WeekEventCard: View {
    let event: CalendarEvent
    @State private var isPressed = false
    
    var body: some View {
        HStack(spacing: AppTheme.Spacing.md) {
            // Time column
            VStack(alignment: .trailing, spacing: 2) {
                Text(event.startTimeFormatted)
                    .font(.labelLarge())
                    .foregroundColor(AppTheme.textPrimary)
                
                Text(event.durationFormatted)
                    .font(.labelSmall())
                    .foregroundColor(AppTheme.textTertiary)
            }
            .frame(width: 70, alignment: .trailing)
            
            // Color bar
            RoundedRectangle(cornerRadius: 2)
                .fill(event.calendarColor)
                .frame(width: 4)
            
            // Event details
            VStack(alignment: .leading, spacing: 4) {
                Text(event.title)
                    .font(.headlineSmall())
                    .foregroundColor(AppTheme.textPrimary)
                    .lineLimit(2)
                
                if let location = event.location {
                    HStack(spacing: 4) {
                        Image(systemName: "location.fill")
                            .font(.system(size: 10))
                        Text(location)
                            .lineLimit(1)
                    }
                    .font(.labelSmall())
                    .foregroundColor(AppTheme.textSecondary)
                }
                
                if !event.attendees.isEmpty {
                    HStack(spacing: 4) {
                        Image(systemName: "person.2.fill")
                            .font(.system(size: 10))
                        Text("\(event.attendees.count) attendees")
                    }
                    .font(.labelSmall())
                    .foregroundColor(AppTheme.textSecondary)
                }
            }
            
            Spacer()
            
            // Status indicator
            if event.isHappeningNow {
                Text("NOW")
                    .font(.labelSmall())
                    .fontWeight(.bold)
                    .foregroundColor(.white)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(AppTheme.success)
                    .cornerRadius(AppTheme.Radius.sm)
            } else if event.isRecurring {
                Image(systemName: "repeat")
                    .font(.system(size: 12))
                    .foregroundColor(AppTheme.textTertiary)
            }
        }
        .padding(AppTheme.Spacing.md)
        .background(AppTheme.cardBackground)
        .cornerRadius(AppTheme.Radius.lg)
        .shadow(color: AppTheme.Shadow.light, radius: 6, x: 0, y: 2)
        .overlay(
            RoundedRectangle(cornerRadius: AppTheme.Radius.lg)
                .stroke(event.isHappeningNow ? AppTheme.success : Color.clear, lineWidth: 2)
        )
        .scaleEffect(isPressed ? 0.98 : 1.0)
        .animation(.spring(response: 0.3, dampingFraction: 0.7), value: isPressed)
    }
}

// MARK: - Day View
struct DayView: View {
    @EnvironmentObject var calendarManager: CalendarManager
    
    var body: some View {
        ScrollView(showsIndicators: false) {
            LazyVStack(spacing: 0) {
                ForEach(0..<24, id: \.self) { hour in
                    DayTimeSlot(hour: hour, events: eventsForHour(hour))
                }
            }
            .padding(.horizontal, AppTheme.Spacing.md)
            
            Spacer(minLength: 120)
        }
    }
    
    private func eventsForHour(_ hour: Int) -> [CalendarEvent] {
        calendarManager.events(for: calendarManager.selectedDate).filter { event in
            let eventHour = Calendar.current.component(.hour, from: event.startDate)
            return eventHour == hour
        }
    }
}

struct DayTimeSlot: View {
    let hour: Int
    let events: [CalendarEvent]
    
    var body: some View {
        HStack(alignment: .top, spacing: AppTheme.Spacing.md) {
            // Time label
            Text(formattedHour)
                .font(.labelSmall())
                .foregroundColor(AppTheme.textTertiary)
                .frame(width: 50, alignment: .trailing)
            
            // Divider and events
            VStack(alignment: .leading, spacing: 4) {
                Divider()
                
                ForEach(events) { event in
                    DayEventChip(event: event)
                }
            }
        }
        .frame(minHeight: 60)
    }
    
    private var formattedHour: String {
        let date = Calendar.current.date(bySettingHour: hour, minute: 0, second: 0, of: Date()) ?? Date()
        let formatter = DateFormatter()
        formatter.dateFormat = "h a"
        return formatter.string(from: date)
    }
}

struct DayEventChip: View {
    let event: CalendarEvent
    
    var body: some View {
        HStack(spacing: AppTheme.Spacing.sm) {
            RoundedRectangle(cornerRadius: 2)
                .fill(event.calendarColor)
                .frame(width: 3)
            
            VStack(alignment: .leading, spacing: 2) {
                Text(event.title)
                    .font(.labelMedium())
                    .foregroundColor(AppTheme.textPrimary)
                    .lineLimit(1)
                
                Text(event.timeRangeFormatted)
                    .font(.labelSmall())
                    .foregroundColor(AppTheme.textSecondary)
            }
            
            Spacer()
        }
        .padding(AppTheme.Spacing.sm)
        .background(event.calendarColor.opacity(0.15))
        .cornerRadius(AppTheme.Radius.sm)
    }
}

// MARK: - Month View
struct MonthView: View {
    @EnvironmentObject var calendarManager: CalendarManager
    @EnvironmentObject var hapticManager: HapticManager
    
    let weekdays = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"]
    
    var body: some View {
        VStack(spacing: 0) {
            // Weekday headers
            HStack(spacing: 0) {
                ForEach(weekdays, id: \.self) { day in
                    Text(day)
                        .font(.labelSmall())
                        .foregroundColor(AppTheme.textSecondary)
                        .frame(maxWidth: .infinity)
                }
            }
            .padding(.vertical, AppTheme.Spacing.sm)
            
            // Calendar grid
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 7), spacing: 4) {
                ForEach(calendarManager.monthDates().flatMap { $0 }, id: \.self) { date in
                    if let date = date {
                        MonthDayCell(
                            date: date,
                            isSelected: Calendar.current.isDate(date, inSameDayAs: calendarManager.selectedDate),
                            eventCount: calendarManager.eventCount(on: date)
                        ) {
                            hapticManager.calendarDayChange()
                            withAnimation(AppTheme.Animation.spring) {
                                calendarManager.selectDate(date)
                            }
                        }
                    } else {
                        Color.clear
                            .aspectRatio(1, contentMode: .fill)
                    }
                }
            }
            .padding(.horizontal, AppTheme.Spacing.sm)
            
            Divider()
                .padding(.vertical, AppTheme.Spacing.sm)
            
            // Selected day events
            ScrollView(showsIndicators: false) {
                LazyVStack(spacing: AppTheme.Spacing.sm) {
                    let dayEvents = calendarManager.events(for: calendarManager.selectedDate)
                    
                    if dayEvents.isEmpty {
                        Text("No events on \(calendarManager.selectedDate.shortDateString)")
                            .font(.bodyMedium())
                            .foregroundColor(AppTheme.textSecondary)
                            .padding(.vertical, AppTheme.Spacing.lg)
                    } else {
                        ForEach(dayEvents) { event in
                            CompactEventRow(event: event)
                        }
                    }
                }
                .padding(.horizontal, AppTheme.Spacing.md)
                
                Spacer(minLength: 120)
            }
        }
    }
}

struct MonthDayCell: View {
    let date: Date
    let isSelected: Bool
    let eventCount: Int
    let action: () -> Void
    
    private var isToday: Bool {
        Calendar.current.isDateInToday(date)
    }
    
    private var isCurrentMonth: Bool {
        Calendar.current.isDate(date, equalTo: Date(), toGranularity: .month)
    }
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: 2) {
                Text(date.dayNumber)
                    .font(.bodyMedium())
                    .fontWeight(isToday ? .bold : .regular)
                    .foregroundColor(
                        isSelected ? .white :
                            (isToday ? AppTheme.primary :
                                (isCurrentMonth ? AppTheme.textPrimary : AppTheme.textTertiary))
                    )
                
                // Event dots
                HStack(spacing: 2) {
                    ForEach(0..<min(eventCount, 3), id: \.self) { _ in
                        Circle()
                            .fill(isSelected ? .white : AppTheme.primary)
                            .frame(width: 4, height: 4)
                    }
                }
                .frame(height: 4)
            }
            .frame(maxWidth: .infinity)
            .aspectRatio(1, contentMode: .fill)
            .background(
                isSelected
                ? AppTheme.primary
                : (isToday ? AppTheme.primary.opacity(0.1) : Color.clear)
            )
            .cornerRadius(AppTheme.Radius.sm)
        }
        .buttonStyle(.plain)
    }
}

struct CompactEventRow: View {
    let event: CalendarEvent
    
    var body: some View {
        HStack(spacing: AppTheme.Spacing.sm) {
            Circle()
                .fill(event.calendarColor)
                .frame(width: 10, height: 10)
            
            Text(event.startTimeFormatted)
                .font(.labelMedium())
                .foregroundColor(AppTheme.textSecondary)
                .frame(width: 60, alignment: .leading)
            
            Text(event.title)
                .font(.bodyMedium())
                .foregroundColor(AppTheme.textPrimary)
                .lineLimit(1)
            
            Spacer()
        }
        .padding(AppTheme.Spacing.sm)
        .background(AppTheme.cardBackground)
        .cornerRadius(AppTheme.Radius.sm)
    }
}

// MARK: - Event Detail Sheet
struct EventDetailSheet: View {
    let event: CalendarEvent
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: AppTheme.Spacing.lg) {
                    // Title and calendar
                    VStack(alignment: .leading, spacing: AppTheme.Spacing.sm) {
                        HStack {
                            Circle()
                                .fill(event.calendarColor)
                                .frame(width: 12, height: 12)
                            Text(event.calendarName)
                                .font(.labelMedium())
                                .foregroundColor(AppTheme.textSecondary)
                        }
                        
                        Text(event.title)
                            .font(.displaySmall())
                            .foregroundColor(AppTheme.textPrimary)
                    }
                    
                    Divider()
                    
                    // Time
                    DetailRow(icon: "clock", title: "Time") {
                        Text(event.timeRangeFormatted)
                        if event.isRecurring, let rule = event.recurrenceRule {
                            Text(rule)
                                .font(.labelSmall())
                                .foregroundColor(AppTheme.textTertiary)
                        }
                    }
                    
                    // Location
                    if let location = event.location {
                        DetailRow(icon: "location", title: "Location") {
                            Text(location)
                        }
                    }
                    
                    // Attendees
                    if !event.attendees.isEmpty {
                        DetailRow(icon: "person.2", title: "Attendees") {
                            ForEach(event.attendees, id: \.self) { attendee in
                                Text(attendee)
                            }
                        }
                    }
                    
                    // Notes
                    if let notes = event.notes {
                        DetailRow(icon: "note.text", title: "Notes") {
                            Text(notes)
                        }
                    }
                }
                .padding()
            }
            .navigationTitle("Event Details")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}

struct DetailRow<Content: View>: View {
    let icon: String
    let title: String
    @ViewBuilder let content: Content
    
    var body: some View {
        HStack(alignment: .top, spacing: AppTheme.Spacing.md) {
            Image(systemName: icon)
                .font(.system(size: 16))
                .foregroundColor(AppTheme.primary)
                .frame(width: 24)
            
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.labelMedium())
                    .foregroundColor(AppTheme.textSecondary)
                
                content
                    .font(.bodyMedium())
                    .foregroundColor(AppTheme.textPrimary)
            }
            
            Spacer()
        }
    }
}

// MARK: - Add Event Sheet
struct AddEventSheet: View {
    @EnvironmentObject var calendarManager: CalendarManager
    @EnvironmentObject var hapticManager: HapticManager
    @Environment(\.dismiss) private var dismiss
    
    @State private var title = ""
    @State private var location = ""
    @State private var notes = ""
    @State private var startDate = Date()
    @State private var endDate = Date().addingTimeInterval(3600)
    @State private var isAllDay = false
    
    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Event title", text: $title)
                    TextField("Location", text: $location)
                }
                
                Section {
                    Toggle("All-day", isOn: $isAllDay)
                    
                    DatePicker("Starts", selection: $startDate, displayedComponents: isAllDay ? .date : [.date, .hourAndMinute])
                    
                    DatePicker("Ends", selection: $endDate, displayedComponents: isAllDay ? .date : [.date, .hourAndMinute])
                }
                
                Section("Notes") {
                    TextEditor(text: $notes)
                        .frame(minHeight: 100)
                }
            }
            .navigationTitle("New Event")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Add") {
                        hapticManager.noteSaved()
                        Task {
                            await calendarManager.createEvent(
                                title: title,
                                startDate: startDate,
                                endDate: endDate,
                                location: location.isEmpty ? nil : location,
                                notes: notes.isEmpty ? nil : notes,
                                isAllDay: isAllDay
                            )
                            dismiss()
                        }
                    }
                    .fontWeight(.semibold)
                    .disabled(title.isEmpty)
                }
            }
        }
    }
}

#Preview {
    CalendarView()
        .environmentObject(CalendarManager())
        .environmentObject(HapticManager.shared)
}