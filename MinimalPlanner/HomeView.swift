//
//  HomeView.swift
//  MinimalPlanner
//
//  Created by Manan Shukla on 1/29/26.
//


//
//  HomeView.swift
//  MinimalPlanner
//
//  Dashboard with AI Briefing, Today's Overview, and Quick Actions
//

import SwiftUI

struct HomeView: View {
    @EnvironmentObject var calendarManager: CalendarManager
    @EnvironmentObject var taskManager: TaskManager
    @EnvironmentObject var notesManager: NotesManager
    @EnvironmentObject var hapticManager: HapticManager
    
    @StateObject private var aiManager = AIAssistantManager.shared
    
    @State private var showingAIBriefing = false
    @State private var showingTaskSuggestions = false
    @State private var showingQuickNote = false
    @State private var greeting = ""
    @State private var isRefreshing = false
    
    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(spacing: AppTheme.Spacing.lg) {
                    // Header with greeting
                    headerSection
                    
                    // AI Briefing Card (if available)
                    if aiManager.isConfigured {
                        aiBriefingCard
                    }
                    
                    // Today's Stats
                    todayStatsSection
                    
                    // Upcoming Events
                    upcomingEventsSection
                    
                    // Today's Tasks
                    todayTasksSection
                    
                    // AI Task Suggestions
                    if aiManager.isConfigured && !aiManager.suggestedTasks.isEmpty {
                        aiSuggestionsSection
                    }
                    
                    // Quick Actions
                    quickActionsSection
                    
                    Spacer(minLength: 100)
                }
                .padding(.horizontal, AppTheme.Spacing.md)
                .padding(.top, AppTheme.Spacing.md)
            }
            .background(AppTheme.background)
            .refreshable {
                await refreshData()
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        hapticManager.buttonTap()
                        showingQuickNote = true
                    } label: {
                        Image(systemName: "square.and.pencil")
                            .font(.system(size: 18, weight: .medium))
                            .foregroundColor(AppTheme.primary)
                    }
                }
            }
        }
        .onAppear {
            updateGreeting()
            if aiManager.isConfigured {
                Task {
                    await loadAIContent()
                }
            }
        }
        .sheet(isPresented: $showingAIBriefing) {
            AIBriefingSheet()
        }
        .sheet(isPresented: $showingQuickNote) {
            QuickNoteSheet()
        }
    }
    
    // MARK: - Header Section
    private var headerSection: some View {
        VStack(alignment: .leading, spacing: AppTheme.Spacing.xs) {
            Text(greeting)
                .font(.displayMedium())
                .foregroundColor(AppTheme.textPrimary)
            
            Text(Date().formatted(date: .complete, time: .omitted))
                .font(.bodyMedium())
                .foregroundColor(AppTheme.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, AppTheme.Spacing.sm)
    }
    
    // MARK: - AI Briefing Card
    private var aiBriefingCard: some View {
        Button {
            hapticManager.buttonTap()
            if aiManager.dailyBriefing == nil {
                Task {
                    await aiManager.generateDailyBriefing(
                        events: calendarManager.events,
                        tasks: taskManager.tasks,
                        completedYesterday: taskManager.completedTodayTasks.count
                    )
                }
            }
            showingAIBriefing = true
        } label: {
            HStack(spacing: AppTheme.Spacing.md) {
                // AI Icon with glow
                ZStack {
                    Circle()
                        .fill(AppTheme.primaryGradient)
                        .frame(width: 48, height: 48)
                    
                    Image(systemName: "sparkles")
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundColor(.white)
                }
                
                VStack(alignment: .leading, spacing: 4) {
                    Text("AI Daily Briefing")
                        .font(.headlineSmall())
                        .foregroundColor(AppTheme.textPrimary)
                    
                    if let briefing = aiManager.dailyBriefing {
                        Text(briefing.summary.prefix(60) + "...")
                            .font(.bodySmall())
                            .foregroundColor(AppTheme.textSecondary)
                            .lineLimit(2)
                    } else {
                        Text("Tap to get your personalized briefing")
                            .font(.bodySmall())
                            .foregroundColor(AppTheme.textSecondary)
                    }
                }
                
                Spacer()
                
                Image(systemName: "chevron.right")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(AppTheme.textTertiary)
            }
            .padding(AppTheme.Spacing.md)
            .background(
                RoundedRectangle(cornerRadius: AppTheme.Radius.lg, style: .continuous)
                    .fill(AppTheme.cardBackground)
                    .shadow(color: AppTheme.Shadow.medium, radius: 12, x: 0, y: 4)
            )
            .overlay(
                RoundedRectangle(cornerRadius: AppTheme.Radius.lg, style: .continuous)
                    .stroke(
                        LinearGradient(
                            colors: [AppTheme.primary.opacity(0.3), AppTheme.primary.opacity(0.1)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 1
                    )
            )
        }
        .buttonStyle(ScaleButtonStyle())
    }
    
    // MARK: - Today Stats Section
    private var todayStatsSection: some View {
        HStack(spacing: AppTheme.Spacing.md) {
            StatCard(
                title: "Tasks",
                value: "\(taskManager.todayTasks.count)",
                subtitle: "due today",
                icon: "checkmark.circle",
                color: AppTheme.success
            )
            
            StatCard(
                title: "Events",
                value: "\(calendarManager.todayEvents().count)",
                subtitle: "scheduled",
                icon: "calendar",
                color: AppTheme.info
            )
            
            StatCard(
                title: "Overdue",
                value: "\(taskManager.overdueTasks.count)",
                subtitle: "tasks",
                icon: "exclamationmark.triangle",
                color: taskManager.overdueTasks.isEmpty ? AppTheme.textTertiary : AppTheme.error
            )
        }
    }
    
    // MARK: - Upcoming Events Section
    private var upcomingEventsSection: some View {
        VStack(alignment: .leading, spacing: AppTheme.Spacing.sm) {
            SectionHeader(title: "Upcoming Events", icon: "calendar")
            
            if calendarManager.todayEvents().isEmpty {
                EmptyStateCard(
                    message: "No events today",
                    icon: "calendar.badge.checkmark"
                )
            } else {
                ForEach(calendarManager.todayEvents().prefix(3)) { event in
                    EventRow(event: event)
                        .transition(.asymmetric(
                            insertion: .scale.combined(with: .opacity),
                            removal: .opacity
                        ))
                }
            }
        }
    }
    
    // MARK: - Today Tasks Section
    private var todayTasksSection: some View {
        VStack(alignment: .leading, spacing: AppTheme.Spacing.sm) {
            SectionHeader(title: "Today's Tasks", icon: "checkmark.circle")
            
            if taskManager.todayTasks.isEmpty {
                EmptyStateCard(
                    message: "All caught up!",
                    icon: "checkmark.seal.fill"
                )
            } else {
                ForEach(taskManager.todayTasks.prefix(5)) { task in
                    TaskRow(task: task) {
                        withAnimation(AppTheme.Animation.spring) {
                            hapticManager.taskCompleted()
                            taskManager.toggleCompletion(task)
                        }
                    }
                    .transition(.asymmetric(
                        insertion: .move(edge: .trailing).combined(with: .opacity),
                        removal: .move(edge: .leading).combined(with: .opacity)
                    ))
                }
            }
        }
    }
    
    // MARK: - AI Suggestions Section
    private var aiSuggestionsSection: some View {
        VStack(alignment: .leading, spacing: AppTheme.Spacing.sm) {
            HStack {
                SectionHeader(title: "AI Suggestions", icon: "sparkles")
                
                Spacer()
                
                Button("Refresh") {
                    hapticManager.buttonTap()
                    Task {
                        await aiManager.generateTaskSuggestions(
                            from: calendarManager.events,
                            existingTasks: taskManager.tasks
                        )
                    }
                }
                .font(.labelMedium())
                .foregroundColor(AppTheme.primary)
            }
            
            ForEach(aiManager.suggestedTasks.prefix(3)) { suggestion in
                SuggestionCard(suggestion: suggestion) {
                    hapticManager.taskCompleted()
                    withAnimation {
                        taskManager.addAISuggestedTask(from: suggestion)
                        aiManager.suggestedTasks.removeAll { $0.id == suggestion.id }
                    }
                }
            }
        }
    }
    
    // MARK: - Quick Actions Section
    private var quickActionsSection: some View {
        VStack(alignment: .leading, spacing: AppTheme.Spacing.sm) {
            SectionHeader(title: "Quick Actions", icon: "bolt")
            
            HStack(spacing: AppTheme.Spacing.md) {
                QuickActionButton(
                    title: "Add Task",
                    icon: "plus.circle",
                    color: AppTheme.success
                ) {
                    hapticManager.buttonTap()
                    // Navigate to add task
                }
                
                QuickActionButton(
                    title: "New Note",
                    icon: "square.and.pencil",
                    color: AppTheme.info
                ) {
                    hapticManager.buttonTap()
                    showingQuickNote = true
                }
                
                QuickActionButton(
                    title: "Focus Mode",
                    icon: "moon.fill",
                    color: AppTheme.primary
                ) {
                    hapticManager.buttonTap()
                    // Enable focus mode
                }
            }
        }
    }
    
    // MARK: - Helper Functions
    private func updateGreeting() {
        let hour = Calendar.current.component(.hour, from: Date())
        switch hour {
        case 0..<12:
            greeting = "Good Morning"
        case 12..<17:
            greeting = "Good Afternoon"
        default:
            greeting = "Good Evening"
        }
    }
    
    private func refreshData() async {
        isRefreshing = true
        hapticManager.pullToRefresh()
        
        calendarManager.fetchEvents()
        
        if aiManager.isConfigured {
            await loadAIContent()
        }
        
        try? await Task.sleep(nanoseconds: 500_000_000)
        isRefreshing = false
    }
    
    private func loadAIContent() async {
        await aiManager.generateDailyBriefing(
            events: calendarManager.events,
            tasks: taskManager.tasks,
            completedYesterday: taskManager.completedTodayTasks.count
        )
        
        await aiManager.generateTaskSuggestions(
            from: calendarManager.events,
            existingTasks: taskManager.tasks
        )
    }
}

// MARK: - Supporting Components
struct StatCard: View {
    let title: String
    let value: String
    let subtitle: String
    let icon: String
    let color: Color
    
    var body: some View {
        VStack(alignment: .leading, spacing: AppTheme.Spacing.xs) {
            HStack {
                Image(systemName: icon)
                    .font(.system(size: 14))
                    .foregroundColor(color)
                Spacer()
            }
            
            Text(value)
                .font(.displaySmall())
                .foregroundColor(AppTheme.textPrimary)
            
            Text(subtitle)
                .font(.labelSmall())
                .foregroundColor(AppTheme.textSecondary)
        }
        .padding(AppTheme.Spacing.md)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(AppTheme.cardBackground)
        .cornerRadius(AppTheme.Radius.md)
        .shadow(color: AppTheme.Shadow.light, radius: 6, x: 0, y: 2)
    }
}

struct SectionHeader: View {
    let title: String
    let icon: String
    
    var body: some View {
        HStack(spacing: AppTheme.Spacing.sm) {
            Image(systemName: icon)
                .font(.system(size: 14, weight: .semibold))
                .foregroundColor(AppTheme.primary)
            
            Text(title)
                .font(.headlineSmall())
                .foregroundColor(AppTheme.textPrimary)
        }
        .padding(.top, AppTheme.Spacing.sm)
    }
}

struct EmptyStateCard: View {
    let message: String
    let icon: String
    
    var body: some View {
        HStack(spacing: AppTheme.Spacing.md) {
            Image(systemName: icon)
                .font(.system(size: 24))
                .foregroundColor(AppTheme.success.opacity(0.6))
            
            Text(message)
                .font(.bodyMedium())
                .foregroundColor(AppTheme.textSecondary)
            
            Spacer()
        }
        .padding(AppTheme.Spacing.md)
        .background(AppTheme.success.opacity(0.08))
        .cornerRadius(AppTheme.Radius.md)
    }
}

struct QuickActionButton: View {
    let title: String
    let icon: String
    let color: Color
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: AppTheme.Spacing.sm) {
                ZStack {
                    Circle()
                        .fill(color.opacity(0.15))
                        .frame(width: 48, height: 48)
                    
                    Image(systemName: icon)
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundColor(color)
                }
                
                Text(title)
                    .font(.labelSmall())
                    .foregroundColor(AppTheme.textSecondary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, AppTheme.Spacing.md)
            .background(AppTheme.cardBackground)
            .cornerRadius(AppTheme.Radius.md)
            .shadow(color: AppTheme.Shadow.light, radius: 4, x: 0, y: 2)
        }
        .buttonStyle(ScaleButtonStyle())
    }
}

struct EventRow: View {
    let event: CalendarEvent
    
    var body: some View {
        HStack(spacing: AppTheme.Spacing.md) {
            // Time indicator
            RoundedRectangle(cornerRadius: 2)
                .fill(event.calendarColor)
                .frame(width: 4, height: 40)
            
            VStack(alignment: .leading, spacing: 2) {
                Text(event.title)
                    .font(.headlineSmall())
                    .foregroundColor(AppTheme.textPrimary)
                    .lineLimit(1)
                
                HStack(spacing: AppTheme.Spacing.xs) {
                    Text(event.timeRangeFormatted)
                        .font(.labelMedium())
                        .foregroundColor(AppTheme.textSecondary)
                    
                    if let location = event.location {
                        Text("•")
                            .foregroundColor(AppTheme.textTertiary)
                        Text(location)
                            .font(.labelMedium())
                            .foregroundColor(AppTheme.textSecondary)
                            .lineLimit(1)
                    }
                }
            }
            
            Spacer()
            
            if event.isHappeningNow {
                Text("NOW")
                    .font(.labelSmall())
                    .fontWeight(.bold)
                    .foregroundColor(.white)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(AppTheme.success)
                    .cornerRadius(AppTheme.Radius.sm)
            }
        }
        .padding(AppTheme.Spacing.md)
        .background(AppTheme.cardBackground)
        .cornerRadius(AppTheme.Radius.md)
        .shadow(color: AppTheme.Shadow.light, radius: 4, x: 0, y: 2)
    }
}

struct TaskRow: View {
    let task: TaskItem
    let onToggle: () -> Void
    
    @State private var isPressed = false
    
    var body: some View {
        HStack(spacing: AppTheme.Spacing.md) {
            // Checkbox
            Button(action: onToggle) {
                ZStack {
                    Circle()
                        .stroke(task.priority.color, lineWidth: 2)
                        .frame(width: 24, height: 24)
                    
                    if task.isCompleted {
                        Circle()
                            .fill(task.priority.color)
                            .frame(width: 24, height: 24)
                        
                        Image(systemName: "checkmark")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(.white)
                    }
                }
            }
            .buttonStyle(ScaleButtonStyle())
            
            VStack(alignment: .leading, spacing: 2) {
                Text(task.title)
                    .font(.headlineSmall())
                    .foregroundColor(task.isCompleted ? AppTheme.textTertiary : AppTheme.textPrimary)
                    .strikethrough(task.isCompleted)
                
                HStack(spacing: AppTheme.Spacing.xs) {
                    Image(systemName: task.category.icon)
                        .font(.system(size: 10))
                        .foregroundColor(task.category.color)
                    
                    Text(task.category.rawValue)
                        .font(.labelSmall())
                        .foregroundColor(AppTheme.textSecondary)
                    
                    if let time = task.formattedDueTime {
                        Text("• \(time)")
                            .font(.labelSmall())
                            .foregroundColor(AppTheme.textSecondary)
                    }
                }
            }
            
            Spacer()
            
            // Priority indicator
            if task.priority != .none {
                Circle()
                    .fill(task.priority.color)
                    .frame(width: 8, height: 8)
            }
        }
        .padding(AppTheme.Spacing.md)
        .background(AppTheme.cardBackground)
        .cornerRadius(AppTheme.Radius.md)
        .shadow(color: AppTheme.Shadow.light, radius: 4, x: 0, y: 2)
    }
}

struct SuggestionCard: View {
    let suggestion: TaskSuggestion
    let onAccept: () -> Void
    
    var body: some View {
        HStack(spacing: AppTheme.Spacing.md) {
            // AI indicator
            ZStack {
                Circle()
                    .fill(AppTheme.primary.opacity(0.1))
                    .frame(width: 36, height: 36)
                
                Image(systemName: "sparkles")
                    .font(.system(size: 14))
                    .foregroundColor(AppTheme.primary)
            }
            
            VStack(alignment: .leading, spacing: 2) {
                Text(suggestion.title)
                    .font(.headlineSmall())
                    .foregroundColor(AppTheme.textPrimary)
                    .lineLimit(1)
                
                Text(suggestion.reason)
                    .font(.labelSmall())
                    .foregroundColor(AppTheme.textSecondary)
                    .lineLimit(1)
            }
            
            Spacer()
            
            Button(action: onAccept) {
                Image(systemName: "plus.circle.fill")
                    .font(.system(size: 24))
                    .foregroundColor(AppTheme.success)
            }
            .buttonStyle(ScaleButtonStyle())
        }
        .padding(AppTheme.Spacing.md)
        .background(AppTheme.primary.opacity(0.05))
        .cornerRadius(AppTheme.Radius.md)
        .overlay(
            RoundedRectangle(cornerRadius: AppTheme.Radius.md)
                .stroke(AppTheme.primary.opacity(0.2), lineWidth: 1)
        )
    }
}

// MARK: - AI Briefing Sheet
struct AIBriefingSheet: View {
    @StateObject private var aiManager = AIAssistantManager.shared
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: AppTheme.Spacing.lg) {
                    if let briefing = aiManager.dailyBriefing {
                        // Greeting
                        Text(briefing.greeting)
                            .font(.displaySmall())
                            .foregroundColor(AppTheme.textPrimary)
                        
                        // Summary
                        VStack(alignment: .leading, spacing: AppTheme.Spacing.sm) {
                            Label("Today's Overview", systemImage: "sun.max")
                                .font(.headlineSmall())
                                .foregroundColor(AppTheme.primary)
                            
                            Text(briefing.summary)
                                .font(.bodyMedium())
                                .foregroundColor(AppTheme.textSecondary)
                        }
                        .padding()
                        .background(AppTheme.backgroundSecondary)
                        .cornerRadius(AppTheme.Radius.md)
                        
                        // Top Priority
                        VStack(alignment: .leading, spacing: AppTheme.Spacing.sm) {
                            Label("Top Priority", systemImage: "star.fill")
                                .font(.headlineSmall())
                                .foregroundColor(AppTheme.warning)
                            
                            Text(briefing.topPriority)
                                .font(.bodyMedium())
                                .foregroundColor(AppTheme.textSecondary)
                        }
                        .padding()
                        .background(AppTheme.warning.opacity(0.1))
                        .cornerRadius(AppTheme.Radius.md)
                        
                        // Focus Advice
                        VStack(alignment: .leading, spacing: AppTheme.Spacing.sm) {
                            Label("Focus Advice", systemImage: "lightbulb")
                                .font(.headlineSmall())
                                .foregroundColor(AppTheme.success)
                            
                            Text(briefing.focusAdvice)
                                .font(.bodyMedium())
                                .foregroundColor(AppTheme.textSecondary)
                        }
                        .padding()
                        .background(AppTheme.success.opacity(0.1))
                        .cornerRadius(AppTheme.Radius.md)
                        
                        // Busiest Period
                        if !briefing.busiestPeriod.isEmpty {
                            HStack {
                                Image(systemName: "clock")
                                    .foregroundColor(AppTheme.info)
                                Text("Busiest period: \(briefing.busiestPeriod)")
                                    .font(.bodyMedium())
                                    .foregroundColor(AppTheme.textSecondary)
                            }
                        }
                        
                        // Motivational Note
                        Text(briefing.motivationalNote)
                            .font(.bodyMedium())
                            .italic()
                            .foregroundColor(AppTheme.primary)
                            .padding()
                            .frame(maxWidth: .infinity)
                            .background(AppTheme.primary.opacity(0.08))
                            .cornerRadius(AppTheme.Radius.md)
                        
                    } else if aiManager.isLoading {
                        ProgressView("Generating your briefing...")
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                    } else {
                        Text("Unable to generate briefing")
                            .foregroundColor(AppTheme.textSecondary)
                    }
                }
                .padding()
            }
            .navigationTitle("Daily Briefing")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}

// MARK: - Quick Note Sheet
struct QuickNoteSheet: View {
    @EnvironmentObject var notesManager: NotesManager
    @EnvironmentObject var hapticManager: HapticManager
    @Environment(\.dismiss) private var dismiss
    
    @State private var noteContent = ""
    @FocusState private var isFocused: Bool
    
    var body: some View {
        NavigationStack {
            VStack {
                TextEditor(text: $noteContent)
                    .font(.bodyLarge())
                    .focused($isFocused)
                    .padding()
            }
            .navigationTitle("Quick Note")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Save") {
                        guard !noteContent.isEmpty else { return }
                        hapticManager.noteSaved()
                        notesManager.createQuickNote(content: noteContent)
                        dismiss()
                    }
                    .fontWeight(.semibold)
                    .disabled(noteContent.isEmpty)
                }
            }
            .onAppear {
                isFocused = true
            }
        }
    }
}

#Preview {
    HomeView()
        .environmentObject(CalendarManager())
        .environmentObject(TaskManager())
        .environmentObject(NotesManager())
        .environmentObject(HapticManager.shared)
}