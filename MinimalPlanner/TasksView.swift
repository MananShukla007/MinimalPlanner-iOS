//
//  TasksView.swift
//  MinimalPlanner
//
//  Created by Manan Shukla on 1/29/26.
//


//
//  TasksView.swift
//  MinimalPlanner
//
//  Beautiful task management with filters, priorities, and AI prioritization
//

import SwiftUI

struct TasksView: View {
    @EnvironmentObject var taskManager: TaskManager
    @EnvironmentObject var calendarManager: CalendarManager
    @EnvironmentObject var hapticManager: HapticManager
    
    @StateObject private var aiManager = AIAssistantManager.shared
    
    @State private var showingAddTask = false
    @State private var showingTaskDetail: TaskItem?
    @State private var showingAIPrioritization = false
    @State private var searchText = ""
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                filterSection
                
                if taskManager.filteredTasks.isEmpty {
                    emptyState
                } else {
                    taskList
                }
            }
            .background(AppTheme.background)
            .navigationTitle("Tasks")
            .navigationBarTitleDisplayMode(.large)
            .searchable(text: $searchText, prompt: "Search tasks")
            .onChange(of: searchText) { newValue in
                taskManager.searchText = newValue
            }
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    sortMenu
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    HStack(spacing: 16) {
                        if aiManager.isConfigured {
                            aiButton
                        }
                        addButton
                    }
                }
            }
        }
        .sheet(isPresented: $showingAddTask) {
            AddTaskSheet()
        }
        .sheet(item: $showingTaskDetail) { task in
            TaskDetailSheet(task: task)
        }
        .sheet(isPresented: $showingAIPrioritization) {
            AIPrioritizationSheet()
        }
    }
    
    private var sortMenu: some View {
        Menu {
            ForEach(TaskSortOption.allCases, id: \.self) { option in
                Button {
                    hapticManager.selection()
                    withAnimation { taskManager.sortOption = option }
                } label: {
                    Label(option.rawValue, systemImage: option.icon)
                    if taskManager.sortOption == option {
                        Image(systemName: "checkmark")
                    }
                }
            }
        } label: {
            Image(systemName: "arrow.up.arrow.down")
                .font(.system(size: 16, weight: .medium))
                .foregroundColor(AppTheme.primary)
        }
    }
    
    private var aiButton: some View {
        Button {
            hapticManager.aiSuggestion()
            Task {
                await aiManager.prioritizeTasks(tasks: taskManager.tasks, events: calendarManager.events)
                showingAIPrioritization = true
            }
        } label: {
            Image(systemName: "sparkles")
                .font(.system(size: 16, weight: .medium))
                .foregroundColor(AppTheme.primary)
        }
    }
    
    private var addButton: some View {
        Button {
            hapticManager.buttonTap()
            showingAddTask = true
        } label: {
            Image(systemName: "plus")
                .font(.system(size: 18, weight: .semibold))
                .foregroundColor(AppTheme.primary)
        }
    }
    
    private var filterSection: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: AppTheme.Spacing.sm) {
                ForEach(TaskFilter.allCases, id: \.self) { filter in
                    FilterChip(
                        title: filter.rawValue,
                        icon: filter.icon,
                        isSelected: taskManager.selectedFilter == filter,
                        count: countForFilter(filter)
                    ) {
                        hapticManager.selection()
                        withAnimation(AppTheme.Animation.spring) {
                            taskManager.selectedFilter = filter
                        }
                    }
                }
                
                Divider().frame(height: 24).padding(.horizontal, 4)
                
                ForEach(TaskCategory.allCases, id: \.self) { category in
                    CategoryChip(category: category, isSelected: taskManager.selectedCategory == category) {
                        hapticManager.selection()
                        withAnimation(AppTheme.Animation.spring) {
                            taskManager.selectedCategory = taskManager.selectedCategory == category ? nil : category
                        }
                    }
                }
            }
            .padding(.horizontal, AppTheme.Spacing.md)
            .padding(.vertical, AppTheme.Spacing.sm)
        }
        .background(AppTheme.cardBackground)
        .shadow(color: AppTheme.Shadow.light, radius: 4, x: 0, y: 2)
    }
    
    private var taskList: some View {
        ScrollView(showsIndicators: false) {
            LazyVStack(spacing: AppTheme.Spacing.sm) {
                ForEach(taskManager.filteredTasks) { task in
                    TaskCard(task: task) {
                        hapticManager.taskCompleted()
                        withAnimation(AppTheme.Animation.spring) { taskManager.toggleCompletion(task) }
                    } onTap: {
                        hapticManager.buttonTap()
                        showingTaskDetail = task
                    } onDelete: {
                        hapticManager.taskDeleted()
                        withAnimation(AppTheme.Animation.spring) { taskManager.deleteTask(task) }
                    }
                    .transition(.asymmetric(
                        insertion: .move(edge: .trailing).combined(with: .opacity),
                        removal: .move(edge: .leading).combined(with: .opacity)
                    ))
                }
            }
            .padding(.horizontal, AppTheme.Spacing.md)
            .padding(.top, AppTheme.Spacing.md)
            Spacer(minLength: 120)
        }
    }
    
    private var emptyState: some View {
        VStack(spacing: AppTheme.Spacing.lg) {
            Spacer()
            ZStack {
                Circle().fill(AppTheme.success.opacity(0.1)).frame(width: 120, height: 120)
                Image(systemName: "checkmark.seal.fill").font(.system(size: 48)).foregroundColor(AppTheme.success)
            }
            VStack(spacing: AppTheme.Spacing.sm) {
                Text("All caught up!").font(.headlineLarge()).foregroundColor(AppTheme.textPrimary)
                Text("No tasks match your filters").font(.bodyMedium()).foregroundColor(AppTheme.textSecondary)
            }
            Button {
                hapticManager.buttonTap()
                showingAddTask = true
            } label: {
                HStack {
                    Image(systemName: "plus.circle.fill")
                    Text("Add Task")
                }
                .font(.headlineSmall())
                .foregroundColor(.white)
                .padding(.horizontal, AppTheme.Spacing.lg)
                .padding(.vertical, AppTheme.Spacing.md)
                .background(AppTheme.primary)
                .cornerRadius(AppTheme.Radius.full)
            }
            .buttonStyle(ScaleButtonStyle())
            Spacer()
        }
        .padding()
    }
    
    private func countForFilter(_ filter: TaskFilter) -> Int {
        switch filter {
        case .all: return taskManager.tasks.filter { !$0.isCompleted }.count
        case .today: return taskManager.todayTasks.count
        case .upcoming: return taskManager.tasks.filter { $0.dueDate != nil && $0.dueDate! > Date() && !$0.isCompleted }.count
        case .overdue: return taskManager.overdueTasks.count
        case .completed: return taskManager.tasks.filter { $0.isCompleted }.count
        }
    }
}

// MARK: - Filter & Category Chips
struct FilterChip: View {
    let title: String
    let icon: String
    let isSelected: Bool
    let count: Int
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(systemName: icon).font(.system(size: 12))
                Text(title).font(.labelMedium())
                if count > 0 {
                    Text("\(count)")
                        .font(.labelSmall())
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(isSelected ? Color.white.opacity(0.3) : AppTheme.backgroundSecondary)
                        .cornerRadius(AppTheme.Radius.full)
                }
            }
            .foregroundColor(isSelected ? .white : AppTheme.textSecondary)
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .background(isSelected ? AppTheme.primary : AppTheme.backgroundSecondary)
            .cornerRadius(AppTheme.Radius.full)
        }
        .buttonStyle(.plain)
    }
}

struct CategoryChip: View {
    let category: TaskCategory
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: 4) {
                Image(systemName: category.icon).font(.system(size: 12))
                Text(category.rawValue).font(.labelMedium())
            }
            .foregroundColor(isSelected ? .white : category.color)
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(isSelected ? category.color : category.color.opacity(0.15))
            .cornerRadius(AppTheme.Radius.full)
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Task Card
struct TaskCard: View {
    let task: TaskItem
    let onToggle: () -> Void
    let onTap: () -> Void
    let onDelete: () -> Void
    
    var body: some View {
        HStack(spacing: AppTheme.Spacing.md) {
            Button(action: onToggle) {
                ZStack {
                    RoundedRectangle(cornerRadius: 6)
                        .stroke(task.priority.color, lineWidth: 2)
                        .frame(width: 24, height: 24)
                    
                    if task.isCompleted {
                        RoundedRectangle(cornerRadius: 6)
                            .fill(task.priority.color)
                            .frame(width: 24, height: 24)
                        Image(systemName: "checkmark")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(.white)
                    }
                }
            }
            .buttonStyle(ScaleButtonStyle())
            
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(task.title)
                        .font(.headlineSmall())
                        .foregroundColor(task.isCompleted ? AppTheme.textTertiary : AppTheme.textPrimary)
                        .strikethrough(task.isCompleted)
                        .lineLimit(2)
                    
                    if task.isAISuggested {
                        Image(systemName: "sparkles").font(.system(size: 10)).foregroundColor(AppTheme.primary)
                    }
                }
                
                HStack(spacing: AppTheme.Spacing.sm) {
                    HStack(spacing: 4) {
                        Image(systemName: task.category.icon).font(.system(size: 10))
                        Text(task.category.rawValue)
                    }
                    .font(.labelSmall())
                    .foregroundColor(task.category.color)
                    
                    if let dueDate = task.formattedDueDate {
                        HStack(spacing: 4) {
                            Image(systemName: "calendar").font(.system(size: 10))
                            Text(dueDate)
                        }
                        .font(.labelSmall())
                        .foregroundColor(task.isOverdue ? AppTheme.error : AppTheme.textSecondary)
                    }
                    
                    if !task.subtasks.isEmpty {
                        HStack(spacing: 4) {
                            Image(systemName: "checklist").font(.system(size: 10))
                            Text("\(task.subtasks.filter { $0.isCompleted }.count)/\(task.subtasks.count)")
                        }
                        .font(.labelSmall())
                        .foregroundColor(AppTheme.textTertiary)
                    }
                }
            }
            
            Spacer()
            
            if task.priority != .none && !task.isCompleted {
                Circle().fill(task.priority.color).frame(width: 8, height: 8)
            }
        }
        .padding(AppTheme.Spacing.md)
        .background(AppTheme.cardBackground)
        .cornerRadius(AppTheme.Radius.lg)
        .shadow(color: AppTheme.Shadow.light, radius: 6, x: 0, y: 2)
        .contentShape(Rectangle())
        .onTapGesture(perform: onTap)
        .swipeActions(edge: .trailing, allowsFullSwipe: true) {
            Button(role: .destructive, action: onDelete) {
                Label("Delete", systemImage: "trash")
            }
        }
    }
}

// MARK: - Add Task Sheet
struct AddTaskSheet: View {
    @EnvironmentObject var taskManager: TaskManager
    @EnvironmentObject var hapticManager: HapticManager
    @StateObject private var aiManager = AIAssistantManager.shared
    @Environment(\.dismiss) private var dismiss
    
    @State private var title = ""
    @State private var description = ""
    @State private var priority: TaskPriority = .none
    @State private var category: TaskCategory = .other
    @State private var hasDueDate = false
    @State private var dueDate = Date()
    @State private var hasDueTime = false
    @State private var dueTime = Date()
    @State private var useNaturalLanguage = false
    @State private var naturalInput = ""
    @State private var isParsing = false
    
    var body: some View {
        NavigationStack {
            Form {
                if aiManager.isConfigured {
                    Section {
                        Toggle("Use natural language", isOn: $useNaturalLanguage)
                        
                        if useNaturalLanguage {
                            TextField("e.g., Call mom tomorrow at 5pm", text: $naturalInput)
                            
                            if isParsing {
                                ProgressView()
                            }
                        }
                    }
                }
                
                if !useNaturalLanguage {
                    Section {
                        TextField("Task title", text: $title)
                        TextField("Description (optional)", text: $description, axis: .vertical)
                            .lineLimit(3...6)
                    }
                    
                    Section {
                        Picker("Priority", selection: $priority) {
                            ForEach(TaskPriority.allCases, id: \.self) { priority in
                                Label(priority.rawValue, systemImage: priority.icon)
                                    .tag(priority)
                            }
                        }
                        
                        Picker("Category", selection: $category) {
                            ForEach(TaskCategory.allCases, id: \.self) { category in
                                Label(category.rawValue, systemImage: category.icon)
                                    .tag(category)
                            }
                        }
                    }
                    
                    Section {
                        Toggle("Due date", isOn: $hasDueDate)
                        if hasDueDate {
                            DatePicker("Date", selection: $dueDate, displayedComponents: .date)
                            
                            Toggle("Due time", isOn: $hasDueTime)
                            if hasDueTime {
                                DatePicker("Time", selection: $dueTime, displayedComponents: .hourAndMinute)
                            }
                        }
                    }
                }
            }
            .navigationTitle("New Task")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Add") {
                        addTask()
                    }
                    .fontWeight(.semibold)
                    .disabled(useNaturalLanguage ? naturalInput.isEmpty : title.isEmpty)
                }
            }
        }
    }
    
    private func addTask() {
        hapticManager.taskCompleted()
        
        if useNaturalLanguage && aiManager.isConfigured {
            isParsing = true
            Task {
                if let parsed = await aiManager.parseNaturalLanguageTask(naturalInput) {
                    await MainActor.run {
                        taskManager.addFromParsedTask(parsed)
                        dismiss()
                    }
                } else {
                    await MainActor.run {
                        taskManager.addTask(title: naturalInput)
                        dismiss()
                    }
                }
            }
        } else {
            taskManager.addTask(
                title: title,
                description: description.isEmpty ? nil : description,
                priority: priority,
                category: category,
                dueDate: hasDueDate ? dueDate : nil,
                dueTime: hasDueTime ? dueTime : nil
            )
            dismiss()
        }
    }
}

// MARK: - Task Detail Sheet
struct TaskDetailSheet: View {
    let task: TaskItem
    @EnvironmentObject var taskManager: TaskManager
    @EnvironmentObject var hapticManager: HapticManager
    @Environment(\.dismiss) private var dismiss
    
    @State private var editedTask: TaskItem
    @State private var newSubtask = ""
    
    init(task: TaskItem) {
        self.task = task
        self._editedTask = State(initialValue: task)
    }
    
    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Title", text: $editedTask.title)
                    TextField("Description", text: Binding(
                        get: { editedTask.description ?? "" },
                        set: { editedTask.description = $0.isEmpty ? nil : $0 }
                    ), axis: .vertical)
                }
                
                Section {
                    Picker("Priority", selection: $editedTask.priority) {
                        ForEach(TaskPriority.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                    }
                    Picker("Category", selection: $editedTask.category) {
                        ForEach(TaskCategory.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                    }
                }
                
                Section("Subtasks") {
                    ForEach(editedTask.subtasks) { subtask in
                        HStack {
                            Button {
                                hapticManager.selection()
                                taskManager.toggleSubtask(editedTask, subtaskId: subtask.id)
                            } label: {
                                Image(systemName: subtask.isCompleted ? "checkmark.circle.fill" : "circle")
                                    .foregroundColor(subtask.isCompleted ? AppTheme.success : AppTheme.textTertiary)
                            }
                            Text(subtask.title)
                                .strikethrough(subtask.isCompleted)
                        }
                    }
                    
                    HStack {
                        TextField("Add subtask", text: $newSubtask)
                        Button {
                            guard !newSubtask.isEmpty else { return }
                            hapticManager.buttonTap()
                            taskManager.addSubtask(to: editedTask, title: newSubtask)
                            editedTask = taskManager.tasks.first { $0.id == editedTask.id } ?? editedTask
                            newSubtask = ""
                        } label: {
                            Image(systemName: "plus.circle.fill")
                                .foregroundColor(AppTheme.primary)
                        }
                    }
                }
                
                if let aiReason = editedTask.aiReason {
                    Section("AI Suggestion") {
                        Label(aiReason, systemImage: "sparkles")
                            .font(.bodySmall())
                            .foregroundColor(AppTheme.textSecondary)
                    }
                }
            }
            .navigationTitle("Task Details")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Save") {
                        hapticManager.noteSaved()
                        taskManager.updateTask(editedTask)
                        dismiss()
                    }
                    .fontWeight(.semibold)
                }
            }
        }
    }
}

// MARK: - AI Prioritization Sheet
struct AIPrioritizationSheet: View {
    @StateObject private var aiManager = AIAssistantManager.shared
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: AppTheme.Spacing.lg) {
                    if aiManager.isLoading {
                        ProgressView("Analyzing your tasks...")
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                    } else if aiManager.prioritizedTasks.isEmpty {
                        Text("No prioritization available")
                            .foregroundColor(AppTheme.textSecondary)
                    } else {
                        ForEach(Array(aiManager.prioritizedTasks.enumerated()), id: \.element.id) { index, task in
                            HStack(alignment: .top, spacing: AppTheme.Spacing.md) {
                                ZStack {
                                    Circle()
                                        .fill(AppTheme.primary)
                                        .frame(width: 32, height: 32)
                                    Text("\(index + 1)")
                                        .font(.headlineSmall())
                                        .foregroundColor(.white)
                                }
                                
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(task.taskTitle)
                                        .font(.headlineSmall())
                                        .foregroundColor(AppTheme.textPrimary)
                                    
                                    Text(task.reasoning)
                                        .font(.bodySmall())
                                        .foregroundColor(AppTheme.textSecondary)
                                    
                                    HStack {
                                        Label(task.suggestedTimeSlot, systemImage: "clock")
                                        Spacer()
                                        Text("Urgency: \(task.urgencyScore)/10")
                                    }
                                    .font(.labelSmall())
                                    .foregroundColor(AppTheme.textTertiary)
                                }
                            }
                            .padding()
                            .background(AppTheme.backgroundSecondary)
                            .cornerRadius(AppTheme.Radius.md)
                        }
                    }
                }
                .padding()
            }
            .navigationTitle("AI Task Priority")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}

#Preview {
    TasksView()
        .environmentObject(TaskManager())
        .environmentObject(CalendarManager())
        .environmentObject(HapticManager.shared)
}