//
//  TaskManager.swift
//  MinimalPlanner
//
//  Created by Manan Shukla on 1/29/26.
//


//
//  TaskManager.swift
//  MinimalPlanner
//
//  Task management with persistence and statistics
//

import Foundation
import SwiftUI
import Combine

// MARK: - Task Manager
class TaskManager: ObservableObject {
    @Published var tasks: [TaskItem] = []
    @Published var selectedFilter: TaskFilter = .all
    @Published var selectedCategory: TaskCategory?
    @Published var searchText: String = ""
    @Published var sortOption: TaskSortOption = .dueDate
    
    private let saveKey = "saved_tasks"
    private var cancellables = Set<AnyCancellable>()
    
    init() {
        loadTasks()
        setupAutoSave()
    }
    
    // MARK: - Filtered & Sorted Tasks
    var filteredTasks: [TaskItem] {
        var result = tasks
        
        // Apply category filter
        if let category = selectedCategory {
            result = result.filter { $0.category == category }
        }
        
        // Apply status filter
        switch selectedFilter {
        case .all:
            result = result.filter { !$0.isCompleted }
        case .today:
            result = result.filter { $0.isDueToday && !$0.isCompleted }
        case .upcoming:
            result = result.filter { 
                guard let dueDate = $0.dueDate else { return false }
                return dueDate > Date() && !$0.isCompleted
            }
        case .overdue:
            result = result.filter { $0.isOverdue }
        case .completed:
            result = result.filter { $0.isCompleted }
        }
        
        // Apply search filter
        if !searchText.isEmpty {
            result = result.filter { 
                $0.title.localizedCaseInsensitiveContains(searchText) ||
                ($0.description?.localizedCaseInsensitiveContains(searchText) ?? false)
            }
        }
        
        // Apply sorting
        return sortTasks(result)
    }
    
    private func sortTasks(_ tasks: [TaskItem]) -> [TaskItem] {
        switch sortOption {
        case .dueDate:
            return tasks.sorted { task1, task2 in
                guard let date1 = task1.dueDate else { return false }
                guard let date2 = task2.dueDate else { return true }
                return date1 < date2
            }
        case .priority:
            return tasks.sorted { $0.priority.sortOrder < $1.priority.sortOrder }
        case .alphabetical:
            return tasks.sorted { $0.title < $1.title }
        case .createdDate:
            return tasks.sorted { $0.createdAt > $1.createdAt }
        case .category:
            return tasks.sorted { $0.category.rawValue < $1.category.rawValue }
        }
    }
    
    // MARK: - Today's Tasks
    var todayTasks: [TaskItem] {
        tasks.filter { $0.isDueToday && !$0.isCompleted }
            .sorted { $0.priority.sortOrder < $1.priority.sortOrder }
    }
    
    var overdueTasks: [TaskItem] {
        tasks.filter { $0.isOverdue }
    }
    
    var completedTodayTasks: [TaskItem] {
        let calendar = Calendar.current
        return tasks.filter { task in
            guard let completedAt = task.completedAt else { return false }
            return calendar.isDateInToday(completedAt)
        }
    }
    
    // MARK: - CRUD Operations
    func addTask(_ task: TaskItem) {
        tasks.insert(task, at: 0)
        saveTasks()
    }
    
    func addTask(
        title: String,
        description: String? = nil,
        priority: TaskPriority = .none,
        category: TaskCategory = .other,
        dueDate: Date? = nil,
        dueTime: Date? = nil
    ) {
        let task = TaskItem(
            title: title,
            description: description,
            priority: priority,
            category: category,
            dueDate: dueDate,
            dueTime: dueTime
        )
        addTask(task)
    }
    
    func updateTask(_ task: TaskItem) {
        if let index = tasks.firstIndex(where: { $0.id == task.id }) {
            var updatedTask = task
            updatedTask.createdAt = tasks[index].createdAt
            tasks[index] = updatedTask
            saveTasks()
        }
    }
    
    func deleteTask(_ task: TaskItem) {
        tasks.removeAll { $0.id == task.id }
        saveTasks()
    }
    
    func deleteTask(at offsets: IndexSet) {
        let tasksToDelete = offsets.map { filteredTasks[$0] }
        tasksToDelete.forEach { deleteTask($0) }
    }
    
    // MARK: - Task Completion
    func toggleCompletion(_ task: TaskItem) {
        if let index = tasks.firstIndex(where: { $0.id == task.id }) {
            tasks[index].isCompleted.toggle()
            tasks[index].completedAt = tasks[index].isCompleted ? Date() : nil
            
            if tasks[index].isCompleted {
                tasks[index].subtasks = tasks[index].subtasks.map { subtask in
                    var updated = subtask
                    updated.isCompleted = true
                    return updated
                }
            }
            
            saveTasks()
        }
    }
    
    func toggleSubtask(_ task: TaskItem, subtaskId: UUID) {
        if let taskIndex = tasks.firstIndex(where: { $0.id == task.id }),
           let subtaskIndex = tasks[taskIndex].subtasks.firstIndex(where: { $0.id == subtaskId }) {
            tasks[taskIndex].subtasks[subtaskIndex].isCompleted.toggle()
            saveTasks()
        }
    }
    
    // MARK: - Subtask Management
    func addSubtask(to task: TaskItem, title: String) {
        if let index = tasks.firstIndex(where: { $0.id == task.id }) {
            let subtask = Subtask(title: title)
            tasks[index].subtasks.append(subtask)
            saveTasks()
        }
    }
    
    func removeSubtask(from task: TaskItem, subtaskId: UUID) {
        if let index = tasks.firstIndex(where: { $0.id == task.id }) {
            tasks[index].subtasks.removeAll { $0.id == subtaskId }
            saveTasks()
        }
    }
    
    // MARK: - Batch Operations
    func completeAllToday() {
        let todayIds = todayTasks.map { $0.id }
        for i in tasks.indices {
            if todayIds.contains(tasks[i].id) {
                tasks[i].isCompleted = true
                tasks[i].completedAt = Date()
            }
        }
        saveTasks()
    }
    
    func deleteCompleted() {
        tasks.removeAll { $0.isCompleted }
        saveTasks()
    }
    
    // MARK: - Statistics
    var statistics: TaskStatistics {
        let total = tasks.count
        let completed = tasks.filter { $0.isCompleted }.count
        let pending = total - completed
        let overdue = overdueTasks.count
        let dueToday = todayTasks.count
        let completedToday = completedTodayTasks.count
        
        let categoryBreakdown = Dictionary(grouping: tasks, by: { $0.category })
            .mapValues { $0.count }
        
        let priorityBreakdown = Dictionary(grouping: tasks.filter { !$0.isCompleted }, by: { $0.priority })
            .mapValues { $0.count }
        
        let weeklyCompletion = calculateWeeklyCompletion()
        
        return TaskStatistics(
            total: total,
            completed: completed,
            pending: pending,
            overdue: overdue,
            dueToday: dueToday,
            completedToday: completedToday,
            completionRate: total > 0 ? Double(completed) / Double(total) : 0,
            categoryBreakdown: categoryBreakdown,
            priorityBreakdown: priorityBreakdown,
            weeklyCompletion: weeklyCompletion
        )
    }
    
    private func calculateWeeklyCompletion() -> [String: Int] {
        let calendar = Calendar.current
        var result: [String: Int] = [:]
        let formatter = DateFormatter()
        formatter.dateFormat = "EEE"
        
        for dayOffset in 0..<7 {
            guard let date = calendar.date(byAdding: .day, value: -dayOffset, to: Date()) else { continue }
            let dayName = formatter.string(from: date)
            
            let completedOnDay = tasks.filter { task in
                guard let completedAt = task.completedAt else { return false }
                return calendar.isDate(completedAt, inSameDayAs: date)
            }.count
            
            result[dayName] = completedOnDay
        }
        
        return result
    }
    
    // MARK: - Persistence
    private func setupAutoSave() {
        $tasks
            .debounce(for: .seconds(1), scheduler: RunLoop.main)
            .sink { [weak self] _ in
                self?.saveTasks()
            }
            .store(in: &cancellables)
    }
    
    func saveTasks() {
        do {
            let data = try JSONEncoder().encode(tasks)
            UserDefaults.standard.set(data, forKey: saveKey)
        } catch {
            print("Failed to save tasks: \(error)")
        }
    }
    
    func loadTasks() {
        guard let data = UserDefaults.standard.data(forKey: saveKey) else {
            tasks = TaskItem.sampleTasks
            return
        }
        
        do {
            tasks = try JSONDecoder().decode([TaskItem].self, from: data)
        } catch {
            print("Failed to load tasks: \(error)")
            tasks = TaskItem.sampleTasks
        }
    }
    
    // MARK: - AI Integration Helpers
    func addAISuggestedTask(from suggestion: TaskSuggestion) {
        var task = TaskItem(
            title: suggestion.title,
            priority: suggestion.priority,
            category: suggestion.category,
            isAISuggested: true,
            aiReason: suggestion.reason
        )
        
        let calendar = Calendar.current
        switch suggestion.suggestedDueDate.lowercased() {
        case "today":
            task.dueDate = Date()
        case "tomorrow":
            task.dueDate = calendar.date(byAdding: .day, value: 1, to: Date())
        case "this week":
            task.dueDate = calendar.date(byAdding: .day, value: 3, to: Date())
        default:
            break
        }
        
        addTask(task)
    }
    
    func addFromParsedTask(_ parsed: ParsedTask) {
        let task = TaskItem(
            title: parsed.title,
            description: parsed.notes,
            priority: parsed.priority,
            category: parsed.category,
            dueDate: parsed.dueDate,
            dueTime: parsed.dueTime
        )
        addTask(task)
    }
}

// MARK: - Task Sort Option
enum TaskSortOption: String, CaseIterable {
    case dueDate = "Due Date"
    case priority = "Priority"
    case alphabetical = "A-Z"
    case createdDate = "Created"
    case category = "Category"
    
    var icon: String {
        switch self {
        case .dueDate: return "calendar"
        case .priority: return "exclamationmark.triangle"
        case .alphabetical: return "textformat.abc"
        case .createdDate: return "clock"
        case .category: return "folder"
        }
    }
}

// MARK: - Task Statistics
struct TaskStatistics {
    let total: Int
    let completed: Int
    let pending: Int
    let overdue: Int
    let dueToday: Int
    let completedToday: Int
    let completionRate: Double
    let categoryBreakdown: [TaskCategory: Int]
    let priorityBreakdown: [TaskPriority: Int]
    let weeklyCompletion: [String: Int]
    
    var completionPercentage: Int {
        Int(completionRate * 100)
    }
}