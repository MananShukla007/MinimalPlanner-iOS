//
//  SettingsView.swift
//  MinimalPlanner
//
//  Created by Manan Shukla on 1/29/26.
//


//
//  SettingsView.swift
//  MinimalPlanner
//
//  App settings, AI configuration, and Weekly Review
//

import SwiftUI
import EventKit
import Combine

struct SettingsView: View {
    @EnvironmentObject var calendarManager: CalendarManager
    @EnvironmentObject var taskManager: TaskManager
    @EnvironmentObject var hapticManager: HapticManager
    
    @StateObject private var aiManager = AIAssistantManager.shared
    
    @State private var showingWeeklyReview = false
    @State private var showingAPIKeySheet = false
    @State private var showingCalendarSettings = false
    @State private var showingAbout = false
    
    var body: some View {
        NavigationStack {
            List {
                // AI Settings
                Section {
                    HStack {
                        SettingsIcon(icon: "sparkles", color: .purple)
                        
                        VStack(alignment: .leading, spacing: 2) {
                            Text("AI Assistant")
                                .font(.headlineSmall())
                            Text(aiManager.isConfigured ? "Connected" : "Not configured")
                                .font(.labelSmall())
                                .foregroundColor(aiManager.isConfigured ? AppTheme.success : AppTheme.textTertiary)
                        }
                        
                        Spacer()
                        
                        if aiManager.isConfigured {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundColor(AppTheme.success)
                        }
                    }
                    .contentShape(Rectangle())
                    .onTapGesture {
                        hapticManager.buttonTap()
                        showingAPIKeySheet = true
                    }
                    
                    if aiManager.isConfigured {
                        Button {
                            hapticManager.aiSuggestion()
                            showingWeeklyReview = true
                            Task {
                                await generateWeeklyReview()
                            }
                        } label: {
                            HStack {
                                SettingsIcon(icon: "chart.bar.fill", color: .orange)
                                Text("Weekly Review")
                                    .font(.headlineSmall())
                                    .foregroundColor(AppTheme.textPrimary)
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .font(.system(size: 12))
                                    .foregroundColor(AppTheme.textTertiary)
                            }
                        }
                    }
                } header: {
                    Text("AI Features")
                }
                
                // Calendar Settings
                Section {
                    Button {
                        hapticManager.buttonTap()
                        showingCalendarSettings = true
                    } label: {
                        HStack {
                            SettingsIcon(icon: "calendar", color: .blue)
                            Text("Calendars")
                                .font(.headlineSmall())
                                .foregroundColor(AppTheme.textPrimary)
                            Spacer()
                            Text("\(calendarManager.selectedCalendars.count) selected")
                                .font(.labelSmall())
                                .foregroundColor(AppTheme.textTertiary)
                            Image(systemName: "chevron.right")
                                .font(.system(size: 12))
                                .foregroundColor(AppTheme.textTertiary)
                        }
                    }
                    
                    if calendarManager.authorizationStatus != .authorized && calendarManager.authorizationStatus != .fullAccess {
                        Button {
                            hapticManager.buttonTap()
                            Task {
                                await calendarManager.requestAccess()
                            }
                        } label: {
                            HStack {
                                SettingsIcon(icon: "lock.open", color: .green)
                                Text("Grant Calendar Access")
                                    .font(.headlineSmall())
                                    .foregroundColor(AppTheme.textPrimary)
                            }
                        }
                    }
                } header: {
                    Text("Calendar")
                }
                
                // Preferences
                Section {
                    Toggle(isOn: $hapticManager.isHapticsEnabled) {
                        HStack {
                            SettingsIcon(icon: "iphone.radiowaves.left.and.right", color: .pink)
                            Text("Haptic Feedback")
                                .font(.headlineSmall())
                        }
                    }
                    .onChange(of: hapticManager.isHapticsEnabled) { _ in
                        hapticManager.selection()
                    }
                } header: {
                    Text("Preferences")
                }
                
                // Data Management
                Section {
                    Button {
                        hapticManager.buttonTap()
                        taskManager.deleteCompleted()
                    } label: {
                        HStack {
                            SettingsIcon(icon: "trash", color: .red)
                            Text("Clear Completed Tasks")
                                .font(.headlineSmall())
                                .foregroundColor(AppTheme.textPrimary)
                        }
                    }
                } header: {
                    Text("Data")
                }
                
                // Stats Overview
                Section {
                    StatsRow(title: "Total Tasks", value: "\(taskManager.statistics.total)")
                    StatsRow(title: "Completed", value: "\(taskManager.statistics.completed)")
                    StatsRow(title: "Completion Rate", value: "\(taskManager.statistics.completionPercentage)%")
                    StatsRow(title: "Total Notes", value: "\(notesManager.statistics.totalNotes)")
                } header: {
                    Text("Statistics")
                }
                
                // About
                Section {
                    Button {
                        hapticManager.buttonTap()
                        showingAbout = true
                    } label: {
                        HStack {
                            SettingsIcon(icon: "info.circle", color: .gray)
                            Text("About")
                                .font(.headlineSmall())
                                .foregroundColor(AppTheme.textPrimary)
                            Spacer()
                            Text("v1.0.0")
                                .font(.labelSmall())
                                .foregroundColor(AppTheme.textTertiary)
                        }
                    }
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.large)
        }
        .sheet(isPresented: $showingAPIKeySheet) {
            APIKeySheet()
        }
        .sheet(isPresented: $showingWeeklyReview) {
            WeeklyReviewSheet()
        }
        .sheet(isPresented: $showingCalendarSettings) {
            CalendarSettingsSheet()
        }
        .sheet(isPresented: $showingAbout) {
            AboutSheet()
        }
    }
    
    @EnvironmentObject var notesManager: NotesManager
    
    private func generateWeeklyReview() async {
        let completedTasks = taskManager.tasks.filter { $0.isCompleted }
        let incompleteTasks = taskManager.tasks.filter { !$0.isCompleted }
        let totalEvents = calendarManager.events.count
        let productivityByDay = taskManager.statistics.weeklyCompletion
        
        await aiManager.generateWeeklyReview(
            completedTasks: completedTasks,
            incompleteTasks: incompleteTasks,
            totalEvents: totalEvents,
            productivityByDay: productivityByDay
        )
    }
}

// MARK: - Settings Icon
struct SettingsIcon: View {
    let icon: String
    let color: Color
    
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 6)
                .fill(color.opacity(0.15))
                .frame(width: 28, height: 28)
            
            Image(systemName: icon)
                .font(.system(size: 14))
                .foregroundColor(color)
        }
    }
}

// MARK: - Stats Row
struct StatsRow: View {
    let title: String
    let value: String
    
    var body: some View {
        HStack {
            Text(title)
                .font(.bodyMedium())
                .foregroundColor(AppTheme.textSecondary)
            Spacer()
            Text(value)
                .font(.headlineSmall())
                .foregroundColor(AppTheme.textPrimary)
        }
    }
}

// MARK: - API Key Sheet
struct APIKeySheet: View {
    @StateObject private var aiManager = AIAssistantManager.shared
    @EnvironmentObject var hapticManager: HapticManager
    @Environment(\.dismiss) private var dismiss
    
    @State private var apiKey = ""
    @State private var showingKey = false
    
    var body: some View {
        NavigationStack {
            Form {
                Section {
                    VStack(alignment: .leading, spacing: AppTheme.Spacing.md) {
                        HStack {
                            if showingKey {
                                TextField("OpenAI API Key", text: $apiKey)
                                    .font(.system(.body, design: .monospaced))
                            } else {
                                SecureField("OpenAI API Key", text: $apiKey)
                            }
                            
                            Button {
                                showingKey.toggle()
                            } label: {
                                Image(systemName: showingKey ? "eye.slash" : "eye")
                                    .foregroundColor(AppTheme.textTertiary)
                            }
                        }
                        
                        Text("Your API key is stored securely on your device and never shared.")
                            .font(.labelSmall())
                            .foregroundColor(AppTheme.textTertiary)
                    }
                } header: {
                    Text("OpenAI Configuration")
                } footer: {
                    Text("Get your API key from platform.openai.com")
                }
                
                Section {
                    VStack(alignment: .leading, spacing: AppTheme.Spacing.sm) {
                        FeatureRow(icon: "sun.max.fill", title: "Daily AI Briefing", description: "Personalized morning overview")
                        FeatureRow(icon: "sparkles", title: "Smart Suggestions", description: "AI-generated task recommendations")
                        FeatureRow(icon: "arrow.up.arrow.down", title: "Task Prioritization", description: "Intelligent task ordering")
                        FeatureRow(icon: "doc.text.fill", title: "Note Summarization", description: "Auto-summarize and extract action items")
                        FeatureRow(icon: "chart.bar.fill", title: "Weekly Review", description: "AI-powered productivity insights")
                    }
                } header: {
                    Text("AI Features Included")
                }
            }
            .navigationTitle("AI Assistant")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Save") {
                        hapticManager.noteSaved()
                        aiManager.configure(apiKey: apiKey)
                        dismiss()
                    }
                    .fontWeight(.semibold)
                    .disabled(apiKey.isEmpty)
                }
            }
            .onAppear {
                if aiManager.isConfigured {
                    apiKey = UserDefaults.standard.string(forKey: "openai_api_key") ?? ""
                }
            }
        }
    }
}

struct FeatureRow: View {
    let icon: String
    let title: String
    let description: String
    
    var body: some View {
        HStack(spacing: AppTheme.Spacing.md) {
            Image(systemName: icon)
                .font(.system(size: 16))
                .foregroundColor(AppTheme.primary)
                .frame(width: 24)
            
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.headlineSmall())
                    .foregroundColor(AppTheme.textPrimary)
                Text(description)
                    .font(.labelSmall())
                    .foregroundColor(AppTheme.textSecondary)
            }
        }
        .padding(.vertical, 4)
    }
}

// MARK: - Weekly Review Sheet
struct WeeklyReviewSheet: View {
    @StateObject private var aiManager = AIAssistantManager.shared
    @EnvironmentObject var taskManager: TaskManager
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: AppTheme.Spacing.lg) {
                    if aiManager.isLoading {
                        VStack(spacing: AppTheme.Spacing.md) {
                            ProgressView()
                            Text("Analyzing your week...")
                                .font(.bodyMedium())
                                .foregroundColor(AppTheme.textSecondary)
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .padding(.top, 100)
                    } else if let review = aiManager.weeklyReview {
                        // Headline
                        VStack(spacing: AppTheme.Spacing.sm) {
                            Image(systemName: "chart.bar.fill")
                                .font(.system(size: 40))
                                .foregroundColor(AppTheme.primary)
                            
                            Text(review.headline)
                                .font(.displaySmall())
                                .foregroundColor(AppTheme.textPrimary)
                                .multilineTextAlignment(.center)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, AppTheme.Spacing.lg)
                        
                        // Stats Cards
                        HStack(spacing: AppTheme.Spacing.md) {
                            ReviewStatCard(
                                title: "Completed",
                                value: "\(taskManager.statistics.completed)",
                                icon: "checkmark.circle.fill",
                                color: AppTheme.success
                            )
                            
                            ReviewStatCard(
                                title: "Completion",
                                value: "\(taskManager.statistics.completionPercentage)%",
                                icon: "chart.pie.fill",
                                color: AppTheme.info
                            )
                        }
                        
                        // Completion Message
                        ReviewCard(title: "Performance", icon: "star.fill", color: AppTheme.warning) {
                            Text(review.completionMessage)
                                .font(.bodyMedium())
                                .foregroundColor(AppTheme.textSecondary)
                        }
                        
                        // Most Productive Day
                        ReviewCard(title: "Best Day", icon: "calendar", color: AppTheme.success) {
                            Text(review.mostProductiveDay)
                                .font(.bodyMedium())
                                .foregroundColor(AppTheme.textSecondary)
                        }
                        
                        // Insight
                        ReviewCard(title: "Insight", icon: "lightbulb.fill", color: AppTheme.info) {
                            Text(review.insight)
                                .font(.bodyMedium())
                                .foregroundColor(AppTheme.textSecondary)
                        }
                        
                        // Suggestion
                        ReviewCard(title: "For Next Week", icon: "arrow.right.circle.fill", color: AppTheme.primary) {
                            Text(review.suggestionForNextWeek)
                                .font(.bodyMedium())
                                .foregroundColor(AppTheme.textSecondary)
                        }
                        
                        // Encouragement
                        Text(review.encouragement)
                            .font(.bodyLarge())
                            .italic()
                            .foregroundColor(AppTheme.primary)
                            .multilineTextAlignment(.center)
                            .padding()
                            .frame(maxWidth: .infinity)
                            .background(AppTheme.primary.opacity(0.08))
                            .cornerRadius(AppTheme.Radius.md)
                        
                    } else {
                        Text("Unable to generate review")
                            .foregroundColor(AppTheme.textSecondary)
                    }
                }
                .padding()
            }
            .navigationTitle("Weekly Review")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}

struct ReviewStatCard: View {
    let title: String
    let value: String
    let icon: String
    let color: Color
    
    var body: some View {
        VStack(spacing: AppTheme.Spacing.sm) {
            Image(systemName: icon)
                .font(.system(size: 24))
                .foregroundColor(color)
            
            Text(value)
                .font(.displaySmall())
                .foregroundColor(AppTheme.textPrimary)
            
            Text(title)
                .font(.labelSmall())
                .foregroundColor(AppTheme.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(color.opacity(0.1))
        .cornerRadius(AppTheme.Radius.lg)
    }
}

struct ReviewCard<Content: View>: View {
    let title: String
    let icon: String
    let color: Color
    @ViewBuilder let content: Content
    
    var body: some View {
        VStack(alignment: .leading, spacing: AppTheme.Spacing.sm) {
            HStack {
                Image(systemName: icon)
                    .foregroundColor(color)
                Text(title)
                    .font(.headlineSmall())
                    .foregroundColor(AppTheme.textPrimary)
            }
            
            content
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(AppTheme.cardBackground)
        .cornerRadius(AppTheme.Radius.md)
        .shadow(color: AppTheme.Shadow.light, radius: 4, x: 0, y: 2)
    }
}

// MARK: - Calendar Settings Sheet
struct CalendarSettingsSheet: View {
    @EnvironmentObject var calendarManager: CalendarManager
    @EnvironmentObject var hapticManager: HapticManager
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationStack {
            List {
                ForEach(calendarManager.calendars, id: \.calendarIdentifier) { calendar in
                    Button {
                        hapticManager.selection()
                        calendarManager.toggleCalendar(calendar.calendarIdentifier)
                    } label: {
                        HStack {
                            Circle()
                                .fill(Color(cgColor: calendar.cgColor))
                                .frame(width: 12, height: 12)
                            
                            Text(calendar.title)
                                .font(.bodyMedium())
                                .foregroundColor(AppTheme.textPrimary)
                            
                            Spacer()
                            
                            if calendarManager.selectedCalendars.contains(calendar.calendarIdentifier) {
                                Image(systemName: "checkmark")
                                    .foregroundColor(AppTheme.primary)
                            }
                        }
                    }
                }
            }
            .navigationTitle("Calendars")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}

// MARK: - About Sheet
struct AboutSheet: View {
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationStack {
            VStack(spacing: AppTheme.Spacing.xl) {
                Spacer()
                
                // App Icon
                ZStack {
                    RoundedRectangle(cornerRadius: 24)
                        .fill(AppTheme.primaryGradient)
                        .frame(width: 100, height: 100)
                    
                    Image(systemName: "checkmark.circle")
                        .font(.system(size: 48, weight: .semibold))
                        .foregroundColor(.white)
                }
                
                VStack(spacing: AppTheme.Spacing.sm) {
                    Text("Minimal Planner")
                        .font(.displayMedium())
                        .foregroundColor(AppTheme.textPrimary)
                    
                    Text("Your AI-Powered Personal Assistant")
                        .font(.bodyMedium())
                        .foregroundColor(AppTheme.textSecondary)
                    
                    Text("Version 1.0.0")
                        .font(.labelSmall())
                        .foregroundColor(AppTheme.textTertiary)
                }
                
                VStack(spacing: AppTheme.Spacing.md) {
                    FeatureItem(icon: "calendar", text: "Calendar Integration")
                    FeatureItem(icon: "checkmark.circle", text: "Smart Task Management")
                    FeatureItem(icon: "note.text", text: "Quick Notes")
                    FeatureItem(icon: "sparkles", text: "AI-Powered Features")
                }
                .padding()
                .background(AppTheme.backgroundSecondary)
                .cornerRadius(AppTheme.Radius.lg)
                
                Spacer()
                
                Text("Made with ❤️")
                    .font(.labelMedium())
                    .foregroundColor(AppTheme.textTertiary)
            }
            .padding()
            .navigationTitle("About")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}

struct FeatureItem: View {
    let icon: String
    let text: String
    
    var body: some View {
        HStack(spacing: AppTheme.Spacing.md) {
            Image(systemName: icon)
                .font(.system(size: 16))
                .foregroundColor(AppTheme.primary)
                .frame(width: 24)
            
            Text(text)
                .font(.bodyMedium())
                .foregroundColor(AppTheme.textPrimary)
            
            Spacer()
        }
    }
}

#Preview {
    SettingsView()
        .environmentObject(CalendarManager())
        .environmentObject(TaskManager())
        .environmentObject(NotesManager())
        .environmentObject(HapticManager.shared)
}
