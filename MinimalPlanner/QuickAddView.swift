//
//  QuickAddView.swift
//  MinimalPlanner
//
//  Created by Manan Shukla on 1/29/26.
//


//
//  QuickAddView.swift
//  MinimalPlanner
//
//  Universal quick add sheet for tasks, notes, and events
//

import SwiftUI


struct QuickAddView: View {
    @EnvironmentObject var taskManager: TaskManager
    @EnvironmentObject var notesManager: NotesManager
    @EnvironmentObject var calendarManager: CalendarManager
    @EnvironmentObject var hapticManager: HapticManager
    
    @StateObject private var aiManager = AIAssistantManager.shared
    
    @Environment(\.dismiss) private var dismiss
    
    @State private var selectedType: QuickAddType = .task
    @State private var inputText = ""
    @State private var isParsing = false
    @FocusState private var isFocused: Bool
    
    var body: some View {
        NavigationStack {
            VStack(spacing: AppTheme.Spacing.lg) {
                // Type Selector
                HStack(spacing: AppTheme.Spacing.sm) {
                    ForEach(QuickAddType.allCases, id: \.self) { type in
                        QuickAddTypeButton(
                            type: type,
                            isSelected: selectedType == type
                        ) {
                            hapticManager.selection()
                            withAnimation(AppTheme.Animation.spring) {
                                selectedType = type
                            }
                        }
                    }
                }
                .padding(.top, AppTheme.Spacing.sm)
                
                // Input Area
                VStack(alignment: .leading, spacing: AppTheme.Spacing.sm) {
                    if aiManager.isConfigured && selectedType == .task {
                        HStack {
                            Image(systemName: "sparkles")
                                .font(.system(size: 12))
                                .foregroundColor(AppTheme.primary)
                            Text("AI-powered: Try \"Call mom tomorrow at 5pm\"")
                                .font(.labelSmall())
                                .foregroundColor(AppTheme.textTertiary)
                        }
                    }
                    
                    TextField(placeholderText, text: $inputText, axis: .vertical)
                        .font(.bodyLarge())
                        .lineLimit(1...6)
                        .focused($isFocused)
                        .submitLabel(.done)
                        .onSubmit {
                            addItem()
                        }
                }
                .padding()
                .background(AppTheme.backgroundSecondary)
                .cornerRadius(AppTheme.Radius.lg)
                
                // Quick Suggestions (for tasks)
                if selectedType == .task && !aiManager.suggestedTasks.isEmpty {
                    VStack(alignment: .leading, spacing: AppTheme.Spacing.sm) {
                        Text("Suggestions")
                            .font(.labelMedium())
                            .foregroundColor(AppTheme.textSecondary)
                        
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: AppTheme.Spacing.sm) {
                                ForEach(aiManager.suggestedTasks.prefix(3)) { suggestion in
                                    SuggestionChip(title: suggestion.title) {
                                        hapticManager.taskCompleted()
                                        taskManager.addAISuggestedTask(from: suggestion)
                                        dismiss()
                                    }
                                }
                            }
                        }
                    }
                }
                
                Spacer()
                
                // Add Button
                Button {
                    addItem()
                } label: {
                    HStack {
                        if isParsing {
                            ProgressView()
                                .tint(.white)
                        } else {
                            Image(systemName: selectedType.icon)
                            Text("Add \(selectedType.rawValue)")
                        }
                    }
                    .font(.headlineSmall())
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, AppTheme.Spacing.md)
                    .background(
                        inputText.isEmpty
                        ? AppTheme.textTertiary
                        : AppTheme.primary
                    )
                    .cornerRadius(AppTheme.Radius.lg)
                }
                .disabled(inputText.isEmpty || isParsing)
                .buttonStyle(ScaleButtonStyle())
            }
            .padding(.horizontal, AppTheme.Spacing.md)
            .padding(.bottom, AppTheme.Spacing.lg)
            .navigationTitle("Quick Add")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
            }
            .onAppear {
                isFocused = true
            }
        }
    }
    
    private var placeholderText: String {
        switch selectedType {
        case .task:
            return aiManager.isConfigured 
                ? "What do you need to do?" 
                : "Add a new task..."
        case .note:
            return "What's on your mind?"
        case .event:
            return "Event title..."
        }
    }
    
    private func addItem() {
        guard !inputText.isEmpty else { return }
        
        hapticManager.taskCompleted()
        
        switch selectedType {
        case .task:
            if aiManager.isConfigured {
                isParsing = true
                Task {
                    if let parsed = await aiManager.parseNaturalLanguageTask(inputText) {
                        await MainActor.run {
                            taskManager.addFromParsedTask(parsed)
                            dismiss()
                        }
                    } else {
                        await MainActor.run {
                            taskManager.addTask(title: inputText)
                            dismiss()
                        }
                    }
                }
            } else {
                taskManager.addTask(title: inputText)
                dismiss()
            }
            
        case .note:
            notesManager.createQuickNote(content: inputText)
            dismiss()
            
        case .event:
            // For events, we need more info, so redirect to full form
            // For now, just dismiss
            dismiss()
        }
    }
}

// MARK: - Quick Add Type
enum QuickAddType: String, CaseIterable {
    case task = "Task"
    case note = "Note"
    case event = "Event"
    
    var icon: String {
        switch self {
        case .task: return "checkmark.circle"
        case .note: return "note.text"
        case .event: return "calendar"
        }
    }
    
    var color: Color {
        switch self {
        case .task: return AppTheme.success
        case .note: return AppTheme.info
        case .event: return AppTheme.warning
        }
    }
}

// MARK: - Quick Add Type Button
struct QuickAddTypeButton: View {
    let type: QuickAddType
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: AppTheme.Spacing.sm) {
                ZStack {
                    Circle()
                        .fill(isSelected ? type.color : type.color.opacity(0.15))
                        .frame(width: 48, height: 48)
                    
                    Image(systemName: type.icon)
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundColor(isSelected ? .white : type.color)
                }
                
                Text(type.rawValue)
                    .font(.labelMedium())
                    .foregroundColor(isSelected ? type.color : AppTheme.textSecondary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, AppTheme.Spacing.md)
            .background(isSelected ? type.color.opacity(0.1) : Color.clear)
            .cornerRadius(AppTheme.Radius.lg)
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Suggestion Chip
struct SuggestionChip: View {
    let title: String
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: 4) {
                Image(systemName: "sparkles")
                    .font(.system(size: 10))
                Text(title)
                    .font(.labelMedium())
                Image(systemName: "plus.circle.fill")
                    .font(.system(size: 12))
            }
            .foregroundColor(AppTheme.primary)
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(AppTheme.primary.opacity(0.1))
            .cornerRadius(AppTheme.Radius.full)
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    QuickAddView()
        .environmentObject(TaskManager())
        .environmentObject(NotesManager())
        .environmentObject(CalendarManager())
        .environmentObject(HapticManager.shared)
}
