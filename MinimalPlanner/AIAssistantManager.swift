//
//  AIAssistantManager.swift
//  MinimalPlanner
//
//  Created by Manan Shukla on 1/29/26.
//


//
//  AIAssistantManager.swift
//  MinimalPlanner
//
//  OpenAI-powered AI assistant for smart features
//

import Foundation
import SwiftUI
import Combine

// MARK: - AI Assistant Manager
class AIAssistantManager: ObservableObject {
    static let shared = AIAssistantManager()
    
    // IMPORTANT: Replace with your actual OpenAI API key
    private var apiKey: String = "" // Add your OpenAI API key here or load from Keychain
    private let baseURL = "https://api.openai.com/v1/chat/completions"
    private let model = "gpt-4o-mini" // Cost-effective and fast
    
    @Published var isLoading: Bool = false
    @Published var dailyBriefing: DailyBriefing?
    @Published var weeklyReview: WeeklyReview?
    @Published var suggestedTasks: [TaskSuggestion] = []
    @Published var prioritizedTasks: [PrioritizedTask] = []
    @Published var lastError: String?
    
    // MARK: - Configuration
    func configure(apiKey: String) {
        self.apiKey = apiKey
        UserDefaults.standard.set(apiKey, forKey: "openai_api_key")
    }
    
    func loadAPIKey() {
        if let savedKey = UserDefaults.standard.string(forKey: "openai_api_key") {
            self.apiKey = savedKey
        }
    }
    
    var isConfigured: Bool {
        return !apiKey.isEmpty && apiKey != "YOUR_OPENAI_API_KEY_HERE"
    }
    
    // MARK: - 1. Daily AI Briefing
    func generateDailyBriefing(
        events: [CalendarEvent],
        tasks: [TaskItem],
        completedYesterday: Int
    ) async {
        await MainActor.run { isLoading = true }
        
        let todayEvents = events.filter { Calendar.current.isDateInToday($0.startDate) }
        let todayTasks = tasks.filter { $0.isDueToday && !$0.isCompleted }
        let overdueTasks = tasks.filter { $0.isOverdue }
        
        let prompt = """
        You are a helpful personal assistant. Generate a friendly, concise morning briefing.
        
        Today's Schedule:
        - Events: \(todayEvents.map { "\($0.title) at \($0.startTimeFormatted)" }.joined(separator: ", "))
        - Tasks due today: \(todayTasks.map { $0.title }.joined(separator: ", "))
        - Overdue tasks: \(overdueTasks.count)
        - Tasks completed yesterday: \(completedYesterday)
        
        Current time: \(formattedCurrentTime())
        
        Provide a JSON response with this exact structure:
        {
            "greeting": "A warm, personalized greeting based on time of day",
            "summary": "Brief overview of the day (2-3 sentences)",
            "focusAdvice": "One key piece of advice for being productive today",
            "busiestPeriod": "When they'll be busiest (e.g., '2-4pm')",
            "topPriority": "The most important thing to focus on",
            "motivationalNote": "A brief encouraging message"
        }
        
        Keep each field concise (max 2 sentences). Be warm and supportive.
        """
        
        do {
            let response = try await sendRequest(prompt: prompt)
            if let briefing = parseDailyBriefing(from: response) {
                await MainActor.run {
                    self.dailyBriefing = briefing
                    self.isLoading = false
                }
            }
        } catch {
            await MainActor.run {
                self.lastError = error.localizedDescription
                self.isLoading = false
            }
        }
    }
    
    // MARK: - 2. Smart Task Suggestions
    func generateTaskSuggestions(
        from events: [CalendarEvent],
        existingTasks: [TaskItem]
    ) async {
        await MainActor.run { isLoading = true }
        
        let upcomingEvents = events.filter { $0.startDate > Date() }
            .prefix(10)
            .map { event in
                "- \(event.title) on \(formatDate(event.startDate))\(event.location != nil ? " at \(event.location!)" : "")"
            }
            .joined(separator: "\n")
        
        let existingTaskTitles = existingTasks.map { $0.title }.joined(separator: ", ")
        
        let prompt = """
        You are a smart personal assistant. Based on the user's upcoming calendar events, suggest helpful preparation tasks.
        
        Upcoming Events:
        \(upcomingEvents)
        
        Existing Tasks (don't duplicate these):
        \(existingTaskTitles)
        
        Generate 3-5 helpful task suggestions. Return JSON array:
        [
            {
                "title": "Task title (action-oriented, concise)",
                "reason": "Why this task is helpful (1 sentence)",
                "relatedEvent": "Name of related calendar event",
                "priority": "high/medium/low",
                "suggestedDueDate": "today/tomorrow/this week",
                "category": "work/personal/health/finance/shopping/other"
            }
        ]
        
        Focus on practical, actionable tasks that help prepare for events.
        """
        
        do {
            let response = try await sendRequest(prompt: prompt)
            if let suggestions = parseTaskSuggestions(from: response) {
                await MainActor.run {
                    self.suggestedTasks = suggestions
                    self.isLoading = false
                }
            }
        } catch {
            await MainActor.run {
                self.lastError = error.localizedDescription
                self.isLoading = false
            }
        }
    }
    
    // MARK: - 3. Intelligent Task Prioritization
    func prioritizeTasks(
        tasks: [TaskItem],
        events: [CalendarEvent]
    ) async {
        await MainActor.run { isLoading = true }
        
        let incompleteTasks = tasks.filter { !$0.isCompleted }
        let taskDetails = incompleteTasks.map { task in
            """
            - "\(task.title)" | Priority: \(task.priority.rawValue) | Due: \(task.formattedDueDate ?? "No date") | Category: \(task.category.rawValue)
            """
        }.joined(separator: "\n")
        
        let todayEvents = events.filter { Calendar.current.isDateInToday($0.startDate) }
        let eventDetails = todayEvents.map { "- \($0.title) at \($0.startTimeFormatted)" }.joined(separator: "\n")
        
        let prompt = """
        You are a productivity expert. Analyze these tasks and create an optimal order to complete them today.
        
        Tasks:
        \(taskDetails)
        
        Today's Calendar:
        \(eventDetails)
        
        Current time: \(formattedCurrentTime())
        
        Return a JSON array with the optimal task order:
        [
            {
                "taskTitle": "Exact task title from list",
                "rank": 1,
                "reasoning": "Brief reason for this ranking (1 sentence)",
                "suggestedTimeSlot": "Best time to work on this (e.g., '9-10am' or 'After lunch')",
                "urgencyScore": 1-10
            }
        ]
        
        Consider: deadlines, task dependencies, calendar gaps, energy levels throughout day.
        """
        
        do {
            let response = try await sendRequest(prompt: prompt)
            if let prioritized = parsePrioritizedTasks(from: response) {
                await MainActor.run {
                    self.prioritizedTasks = prioritized
                    self.isLoading = false
                }
            }
        } catch {
            await MainActor.run {
                self.lastError = error.localizedDescription
                self.isLoading = false
            }
        }
    }
    
    // MARK: - 4. Smart Note Summarization
    func summarizeNote(_ note: Note) async -> NoteSummary? {
        let prompt = """
        Analyze this note and provide a structured summary.
        
        Note Title: \(note.title)
        Note Content:
        \(note.content)
        
        Return JSON:
        {
            "summary": "2-3 sentence summary of the main points",
            "keyPoints": ["Key point 1", "Key point 2", "Key point 3"],
            "actionItems": ["Action item 1", "Action item 2"],
            "suggestedTags": ["tag1", "tag2"]
        }
        
        Extract any action items or to-dos mentioned. Keep summary concise.
        """
        
        do {
            let response = try await sendRequest(prompt: prompt)
            return parseNoteSummary(from: response)
        } catch {
            await MainActor.run {
                self.lastError = error.localizedDescription
            }
            return nil
        }
    }
    
    // MARK: - 5. Weekly Review
    func generateWeeklyReview(
        completedTasks: [TaskItem],
        incompleteTasks: [TaskItem],
        totalEvents: Int,
        productivityByDay: [String: Int]
    ) async {
        await MainActor.run { isLoading = true }
        
        let completedCount = completedTasks.count
        let incompleteCount = incompleteTasks.count
        let completionRate = completedCount + incompleteCount > 0 
            ? Int((Double(completedCount) / Double(completedCount + incompleteCount)) * 100) 
            : 0
        
        let categoryBreakdown = Dictionary(grouping: completedTasks, by: { $0.category })
            .mapValues { $0.count }
            .map { "\($0.key.rawValue): \($0.value)" }
            .joined(separator: ", ")
        
        let productivityStr = productivityByDay.map { "\($0.key): \($0.value) tasks" }.joined(separator: ", ")
        
        let prompt = """
        Generate an insightful weekly productivity review.
        
        This Week's Stats:
        - Tasks completed: \(completedCount)
        - Tasks incomplete: \(incompleteCount)
        - Completion rate: \(completionRate)%
        - Total calendar events: \(totalEvents)
        - Category breakdown: \(categoryBreakdown)
        - Daily productivity: \(productivityStr)
        
        Return JSON:
        {
            "headline": "Catchy summary of the week (e.g., 'Productive Week!')",
            "completionMessage": "Comment on the completion rate",
            "mostProductiveDay": "Which day was most productive and why that might be",
            "topCategory": "Most active category this week",
            "insight": "One data-driven insight about their patterns",
            "suggestionForNextWeek": "One actionable suggestion to improve",
            "encouragement": "Personalized encouraging message"
        }
        """
        
        do {
            let response = try await sendRequest(prompt: prompt)
            if let review = parseWeeklyReview(from: response) {
                await MainActor.run {
                    self.weeklyReview = review
                    self.isLoading = false
                }
            }
        } catch {
            await MainActor.run {
                self.lastError = error.localizedDescription
                self.isLoading = false
            }
        }
    }
    
    // MARK: - Natural Language Task Parsing
    func parseNaturalLanguageTask(_ input: String) async -> ParsedTask? {
        let prompt = """
        Parse this natural language input into a structured task.
        
        Input: "\(input)"
        Current date: \(formatDate(Date()))
        
        Return JSON:
        {
            "title": "Clean, action-oriented task title",
            "dueDate": "ISO date string or null",
            "dueTime": "HH:mm format or null",
            "priority": "high/medium/low/none",
            "category": "work/personal/health/finance/shopping/other",
            "notes": "Any additional details extracted, or null"
        }
        
        Examples:
        - "remind me to call mom tomorrow at 5pm" → title: "Call mom", dueDate: tomorrow, dueTime: "17:00"
        - "buy groceries this weekend" → title: "Buy groceries", dueDate: saturday
        - "urgent: finish report by friday" → title: "Finish report", priority: high, dueDate: friday
        """
        
        do {
            let response = try await sendRequest(prompt: prompt)
            return parseParsedTask(from: response)
        } catch {
            return nil
        }
    }
    
    // MARK: - API Request
    private func sendRequest(prompt: String) async throws -> String {
        guard isConfigured else {
            throw AIError.notConfigured
        }
        
        guard let url = URL(string: baseURL) else {
            throw AIError.invalidURL
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.addValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.addValue("application/json", forHTTPHeaderField: "Content-Type")
        
        let body: [String: Any] = [
            "model": model,
            "messages": [
                ["role": "system", "content": "You are a helpful personal assistant. Always respond with valid JSON only, no markdown or explanation."],
                ["role": "user", "content": prompt]
            ],
            "temperature": 0.7,
            "max_tokens": 1000
        ]
        
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        
        let (data, response) = try await URLSession.shared.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse else {
            throw AIError.invalidResponse
        }
        
        guard httpResponse.statusCode == 200 else {
            throw AIError.apiError(statusCode: httpResponse.statusCode)
        }
        
        guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              let choices = json["choices"] as? [[String: Any]],
              let firstChoice = choices.first,
              let message = firstChoice["message"] as? [String: Any],
              let content = message["content"] as? String else {
            throw AIError.parsingError
        }
        
        return content
    }
    
    // MARK: - Parsing Helpers
    private func parseDailyBriefing(from json: String) -> DailyBriefing? {
        guard let data = json.data(using: .utf8),
              let dict = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            return nil
        }
        
        return DailyBriefing(
            greeting: dict["greeting"] as? String ?? "Good morning!",
            summary: dict["summary"] as? String ?? "",
            focusAdvice: dict["focusAdvice"] as? String ?? "",
            busiestPeriod: dict["busiestPeriod"] as? String ?? "",
            topPriority: dict["topPriority"] as? String ?? "",
            motivationalNote: dict["motivationalNote"] as? String ?? ""
        )
    }
    
    private func parseTaskSuggestions(from json: String) -> [TaskSuggestion]? {
        guard let data = json.data(using: .utf8),
              let array = try? JSONSerialization.jsonObject(with: data) as? [[String: Any]] else {
            return nil
        }
        
        return array.compactMap { dict in
            guard let title = dict["title"] as? String else { return nil }
            return TaskSuggestion(
                title: title,
                reason: dict["reason"] as? String ?? "",
                relatedEvent: dict["relatedEvent"] as? String,
                priority: TaskPriority(rawValue: (dict["priority"] as? String ?? "").capitalized) ?? .medium,
                suggestedDueDate: dict["suggestedDueDate"] as? String ?? "today",
                category: TaskCategory(rawValue: (dict["category"] as? String ?? "").capitalized) ?? .other
            )
        }
    }
    
    private func parsePrioritizedTasks(from json: String) -> [PrioritizedTask]? {
        guard let data = json.data(using: .utf8),
              let array = try? JSONSerialization.jsonObject(with: data) as? [[String: Any]] else {
            return nil
        }
        
        return array.compactMap { dict in
            guard let title = dict["taskTitle"] as? String else { return nil }
            return PrioritizedTask(
                taskTitle: title,
                rank: dict["rank"] as? Int ?? 0,
                reasoning: dict["reasoning"] as? String ?? "",
                suggestedTimeSlot: dict["suggestedTimeSlot"] as? String ?? "",
                urgencyScore: dict["urgencyScore"] as? Int ?? 5
            )
        }.sorted { $0.rank < $1.rank }
    }
    
    private func parseNoteSummary(from json: String) -> NoteSummary? {
        guard let data = json.data(using: .utf8),
              let dict = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            return nil
        }
        
        return NoteSummary(
            summary: dict["summary"] as? String ?? "",
            keyPoints: dict["keyPoints"] as? [String] ?? [],
            actionItems: dict["actionItems"] as? [String] ?? [],
            suggestedTags: dict["suggestedTags"] as? [String] ?? []
        )
    }
    
    private func parseWeeklyReview(from json: String) -> WeeklyReview? {
        guard let data = json.data(using: .utf8),
              let dict = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            return nil
        }
        
        return WeeklyReview(
            headline: dict["headline"] as? String ?? "",
            completionMessage: dict["completionMessage"] as? String ?? "",
            mostProductiveDay: dict["mostProductiveDay"] as? String ?? "",
            topCategory: dict["topCategory"] as? String ?? "",
            insight: dict["insight"] as? String ?? "",
            suggestionForNextWeek: dict["suggestionForNextWeek"] as? String ?? "",
            encouragement: dict["encouragement"] as? String ?? ""
        )
    }
    
    private func parseParsedTask(from json: String) -> ParsedTask? {
        guard let data = json.data(using: .utf8),
              let dict = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            return nil
        }
        
        var dueDate: Date?
        if let dueDateStr = dict["dueDate"] as? String {
            let formatter = ISO8601DateFormatter()
            dueDate = formatter.date(from: dueDateStr)
        }
        
        var dueTime: Date?
        if let dueTimeStr = dict["dueTime"] as? String {
            let formatter = DateFormatter()
            formatter.dateFormat = "HH:mm"
            dueTime = formatter.date(from: dueTimeStr)
        }
        
        return ParsedTask(
            title: dict["title"] as? String ?? "",
            dueDate: dueDate,
            dueTime: dueTime,
            priority: TaskPriority(rawValue: (dict["priority"] as? String ?? "").capitalized) ?? .none,
            category: TaskCategory(rawValue: (dict["category"] as? String ?? "").capitalized) ?? .other,
            notes: dict["notes"] as? String
        )
    }
    
    // MARK: - Utility Functions
    private func formattedCurrentTime() -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "h:mm a, EEEE, MMMM d"
        return formatter.string(from: Date())
    }
    
    private func formatDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "EEEE, MMMM d 'at' h:mm a"
        return formatter.string(from: date)
    }
}

// MARK: - AI Data Models
struct DailyBriefing: Codable {
    let greeting: String
    let summary: String
    let focusAdvice: String
    let busiestPeriod: String
    let topPriority: String
    let motivationalNote: String
}

struct TaskSuggestion: Identifiable, Codable {
    var id = UUID()
    let title: String
    let reason: String
    let relatedEvent: String?
    let priority: TaskPriority
    let suggestedDueDate: String
    let category: TaskCategory
}

struct PrioritizedTask: Identifiable, Codable {
    var id = UUID()
    let taskTitle: String
    let rank: Int
    let reasoning: String
    let suggestedTimeSlot: String
    let urgencyScore: Int
}

struct NoteSummary: Codable {
    let summary: String
    let keyPoints: [String]
    let actionItems: [String]
    let suggestedTags: [String]
}

struct WeeklyReview: Codable {
    let headline: String
    let completionMessage: String
    let mostProductiveDay: String
    let topCategory: String
    let insight: String
    let suggestionForNextWeek: String
    let encouragement: String
}

struct ParsedTask: Codable {
    let title: String
    let dueDate: Date?
    let dueTime: Date?
    let priority: TaskPriority
    let category: TaskCategory
    let notes: String?
}

// MARK: - AI Errors
enum AIError: LocalizedError {
    case notConfigured
    case invalidURL
    case invalidResponse
    case apiError(statusCode: Int)
    case parsingError
    
    var errorDescription: String? {
        switch self {
        case .notConfigured:
            return "OpenAI API key not configured. Please add your API key in Settings."
        case .invalidURL:
            return "Invalid API URL"
        case .invalidResponse:
            return "Invalid response from server"
        case .apiError(let statusCode):
            return "API error: \(statusCode)"
        case .parsingError:
            return "Failed to parse response"
        }
    }
}
