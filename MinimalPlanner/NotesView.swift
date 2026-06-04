//
//  NotesView.swift
//  MinimalPlanner
//
//  Created by Manan Shukla on 1/29/26.
//


//
//  NotesView.swift
//  MinimalPlanner
//
//  Beautiful notes with folders, AI summarization, and smooth animations
//

import SwiftUI

struct NotesView: View {
    @EnvironmentObject var notesManager: NotesManager
    @EnvironmentObject var taskManager: TaskManager
    @EnvironmentObject var hapticManager: HapticManager
    
    @StateObject private var aiManager = AIAssistantManager.shared
    
    @State private var showingAddNote = false
    @State private var showingNoteDetail: Note?
    @State private var searchText = ""
    @State private var viewMode: NotesViewMode = .grid
    
    private let columns = [
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12)
    ]
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Folder tabs
                folderTabs
                
                // Notes content
                if notesManager.filteredNotes.isEmpty {
                    emptyState
                } else {
                    notesContent
                }
            }
            .background(AppTheme.background)
            .navigationTitle("Notes")
            .navigationBarTitleDisplayMode(.large)
            .searchable(text: $searchText, prompt: "Search notes")
            .onChange(of: searchText) { newValue in
                notesManager.searchText = newValue
            }
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button {
                        hapticManager.selection()
                        withAnimation(AppTheme.Animation.spring) {
                            viewMode = viewMode == .grid ? .list : .grid
                        }
                    } label: {
                        Image(systemName: viewMode == .grid ? "list.bullet" : "square.grid.2x2")
                            .font(.system(size: 16, weight: .medium))
                            .foregroundColor(AppTheme.primary)
                    }
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        hapticManager.buttonTap()
                        showingAddNote = true
                    } label: {
                        Image(systemName: "plus")
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundColor(AppTheme.primary)
                    }
                }
            }
        }
        .sheet(isPresented: $showingAddNote) {
            NoteEditorSheet(note: nil)
        }
        .sheet(item: $showingNoteDetail) { note in
            NoteEditorSheet(note: note)
        }
    }
    
    // MARK: - Folder Tabs
    private var folderTabs: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: AppTheme.Spacing.sm) {
                // All notes
                FolderTab(
                    title: "All",
                    icon: "tray.full",
                    count: notesManager.notes.count,
                    color: AppTheme.primary,
                    isSelected: notesManager.selectedFolder == nil
                ) {
                    hapticManager.selection()
                    withAnimation(AppTheme.Animation.spring) {
                        notesManager.selectedFolder = nil
                    }
                }
                
                ForEach(NoteFolder.allCases, id: \.self) { folder in
                    FolderTab(
                        title: folder.rawValue,
                        icon: folder.icon,
                        count: notesManager.noteCount(in: folder),
                        color: folder.color,
                        isSelected: notesManager.selectedFolder == folder
                    ) {
                        hapticManager.selection()
                        withAnimation(AppTheme.Animation.spring) {
                            notesManager.selectedFolder = folder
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
    
    // MARK: - Notes Content
    @ViewBuilder
    private var notesContent: some View {
        ScrollView(showsIndicators: false) {
            if viewMode == .grid {
                LazyVGrid(columns: columns, spacing: 12) {
                    ForEach(notesManager.filteredNotes) { note in
                        NoteCard(note: note) {
                            hapticManager.buttonTap()
                            showingNoteDetail = note
                        }
                        .transition(.scale.combined(with: .opacity))
                    }
                }
                .padding(.horizontal, AppTheme.Spacing.md)
                .padding(.top, AppTheme.Spacing.md)
            } else {
                LazyVStack(spacing: AppTheme.Spacing.sm) {
                    ForEach(notesManager.filteredNotes) { note in
                        NoteListRow(note: note) {
                            hapticManager.buttonTap()
                            showingNoteDetail = note
                        }
                        .transition(.move(edge: .trailing).combined(with: .opacity))
                    }
                }
                .padding(.horizontal, AppTheme.Spacing.md)
                .padding(.top, AppTheme.Spacing.md)
            }
            
            Spacer(minLength: 120)
        }
    }
    
    // MARK: - Empty State
    private var emptyState: some View {
        VStack(spacing: AppTheme.Spacing.lg) {
            Spacer()
            
            ZStack {
                Circle()
                    .fill(AppTheme.info.opacity(0.1))
                    .frame(width: 120, height: 120)
                
                Image(systemName: "note.text")
                    .font(.system(size: 48))
                    .foregroundColor(AppTheme.info)
            }
            
            VStack(spacing: AppTheme.Spacing.sm) {
                Text("No notes yet")
                    .font(.headlineLarge())
                    .foregroundColor(AppTheme.textPrimary)
                
                Text("Capture your thoughts and ideas")
                    .font(.bodyMedium())
                    .foregroundColor(AppTheme.textSecondary)
            }
            
            Button {
                hapticManager.buttonTap()
                showingAddNote = true
            } label: {
                HStack {
                    Image(systemName: "plus.circle.fill")
                    Text("Create Note")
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
}

// MARK: - View Mode
enum NotesViewMode {
    case grid
    case list
}

// MARK: - Folder Tab
struct FolderTab: View {
    let title: String
    let icon: String
    let count: Int
    let color: Color
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.system(size: 12))
                
                Text(title)
                    .font(.labelMedium())
                
                if count > 0 {
                    Text("\(count)")
                        .font(.labelSmall())
                        .foregroundColor(isSelected ? .white.opacity(0.8) : color)
                }
            }
            .foregroundColor(isSelected ? .white : color)
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .background(isSelected ? color : color.opacity(0.1))
            .cornerRadius(AppTheme.Radius.full)
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Note Card (Grid)
struct NoteCard: View {
    let note: Note
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: AppTheme.Spacing.sm) {
                // Header
                HStack {
                    if note.isPinned {
                        Image(systemName: "pin.fill")
                            .font(.system(size: 10))
                            .foregroundColor(AppTheme.warning)
                    }
                    
                    Spacer()
                    
                    if note.aiSummary != nil {
                        Image(systemName: "sparkles")
                            .font(.system(size: 10))
                            .foregroundColor(AppTheme.primary)
                    }
                    
                    Image(systemName: note.folder.icon)
                        .font(.system(size: 10))
                        .foregroundColor(note.folder.color)
                }
                
                // Title
                Text(note.title)
                    .font(.headlineSmall())
                    .foregroundColor(AppTheme.textPrimary)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
                
                // Preview
                Text(note.preview)
                    .font(.bodySmall())
                    .foregroundColor(AppTheme.textSecondary)
                    .lineLimit(4)
                    .multilineTextAlignment(.leading)
                
                Spacer()
                
                // Footer
                HStack {
                    Text(note.formattedDate)
                        .font(.labelSmall())
                        .foregroundColor(AppTheme.textTertiary)
                    
                    Spacer()
                    
                    if !note.tags.isEmpty {
                        Text("\(note.tags.count) tags")
                            .font(.labelSmall())
                            .foregroundColor(AppTheme.textTertiary)
                    }
                }
            }
            .padding(AppTheme.Spacing.md)
            .frame(maxWidth: .infinity, alignment: .leading)
            .frame(minHeight: 160)
            .background(note.color.color)
            .cornerRadius(AppTheme.Radius.lg)
            .shadow(color: AppTheme.Shadow.light, radius: 6, x: 0, y: 2)
        }
        .buttonStyle(ScaleButtonStyle())
    }
}

// MARK: - Note List Row
struct NoteListRow: View {
    let note: Note
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: AppTheme.Spacing.md) {
                // Color indicator
                RoundedRectangle(cornerRadius: 2)
                    .fill(note.color.accentColor)
                    .frame(width: 4, height: 50)
                
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        if note.isPinned {
                            Image(systemName: "pin.fill")
                                .font(.system(size: 10))
                                .foregroundColor(AppTheme.warning)
                        }
                        
                        Text(note.title)
                            .font(.headlineSmall())
                            .foregroundColor(AppTheme.textPrimary)
                            .lineLimit(1)
                        
                        if note.aiSummary != nil {
                            Image(systemName: "sparkles")
                                .font(.system(size: 10))
                                .foregroundColor(AppTheme.primary)
                        }
                    }
                    
                    Text(note.preview)
                        .font(.bodySmall())
                        .foregroundColor(AppTheme.textSecondary)
                        .lineLimit(1)
                    
                    HStack(spacing: AppTheme.Spacing.sm) {
                        Label(note.folder.rawValue, systemImage: note.folder.icon)
                            .font(.labelSmall())
                            .foregroundColor(note.folder.color)
                        
                        Text("•")
                            .foregroundColor(AppTheme.textTertiary)
                        
                        Text(note.formattedDate)
                            .font(.labelSmall())
                            .foregroundColor(AppTheme.textTertiary)
                    }
                }
                
                Spacer()
                
                Image(systemName: "chevron.right")
                    .font(.system(size: 12))
                    .foregroundColor(AppTheme.textTertiary)
            }
            .padding(AppTheme.Spacing.md)
            .background(AppTheme.cardBackground)
            .cornerRadius(AppTheme.Radius.md)
            .shadow(color: AppTheme.Shadow.light, radius: 4, x: 0, y: 2)
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Note Editor Sheet
struct NoteEditorSheet: View {
    let note: Note?
    
    @EnvironmentObject var notesManager: NotesManager
    @EnvironmentObject var taskManager: TaskManager
    @EnvironmentObject var hapticManager: HapticManager
    @StateObject private var aiManager = AIAssistantManager.shared
    @Environment(\.dismiss) private var dismiss
    
    @State private var title: String
    @State private var content: String
    @State private var folder: NoteFolder
    @State private var color: NoteColor
    @State private var tags: [String]
    @State private var newTag = ""
    @State private var showingAISummary = false
    @State private var aiSummary: NoteSummary?
    @State private var isGeneratingSummary = false
    
    init(note: Note?) {
        self.note = note
        _title = State(initialValue: note?.title ?? "")
        _content = State(initialValue: note?.content ?? "")
        _folder = State(initialValue: note?.folder ?? .general)
        _color = State(initialValue: note?.color ?? .default)
        _tags = State(initialValue: note?.tags ?? [])
    }
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: AppTheme.Spacing.lg) {
                    // Title
                    TextField("Note title", text: $title)
                        .font(.displaySmall())
                        .foregroundColor(AppTheme.textPrimary)
                    
                    Divider()
                    
                    // Content
                    TextEditor(text: $content)
                        .font(.bodyLarge())
                        .frame(minHeight: 200)
                        .scrollContentBackground(.hidden)
                    
                    Divider()
                    
                    // Folder & Color
                    HStack {
                        Menu {
                            ForEach(NoteFolder.allCases, id: \.self) { f in
                                Button {
                                    folder = f
                                } label: {
                                    Label(f.rawValue, systemImage: f.icon)
                                }
                            }
                        } label: {
                            Label(folder.rawValue, systemImage: folder.icon)
                                .font(.labelMedium())
                                .foregroundColor(folder.color)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 8)
                                .background(folder.color.opacity(0.1))
                                .cornerRadius(AppTheme.Radius.full)
                        }
                        
                        Spacer()
                        
                        Menu {
                            ForEach(NoteColor.allCases, id: \.self) { c in
                                Button {
                                    color = c
                                } label: {
                                    Label(c.rawValue, systemImage: "circle.fill")
                                        .foregroundColor(c.accentColor)
                                }
                            }
                        } label: {
                            Circle()
                                .fill(color.accentColor)
                                .frame(width: 24, height: 24)
                        }
                    }
                    
                    // Tags
                    VStack(alignment: .leading, spacing: AppTheme.Spacing.sm) {
                        Text("Tags")
                            .font(.labelMedium())
                            .foregroundColor(AppTheme.textSecondary)
                        
                        FlowLayout(spacing: 8) {
                            ForEach(tags, id: \.self) { tag in
                                TagChip(tag: tag) {
                                    tags.removeAll { $0 == tag }
                                }
                            }
                            
                            HStack(spacing: 4) {
                                TextField("Add tag", text: $newTag)
                                    .font(.labelMedium())
                                    .frame(width: 80)
                                
                                Button {
                                    guard !newTag.isEmpty else { return }
                                    tags.append(newTag)
                                    newTag = ""
                                } label: {
                                    Image(systemName: "plus.circle.fill")
                                        .foregroundColor(AppTheme.primary)
                                }
                            }
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(AppTheme.backgroundSecondary)
                            .cornerRadius(AppTheme.Radius.full)
                        }
                    }
                    
                    // AI Summary Section
                    if aiManager.isConfigured && !content.isEmpty {
                        Divider()
                        
                        VStack(alignment: .leading, spacing: AppTheme.Spacing.sm) {
                            HStack {
                                Label("AI Summary", systemImage: "sparkles")
                                    .font(.headlineSmall())
                                    .foregroundColor(AppTheme.primary)
                                
                                Spacer()
                                
                                Button {
                                    generateSummary()
                                } label: {
                                    if isGeneratingSummary {
                                        ProgressView()
                                    } else {
                                        Text(aiSummary == nil ? "Generate" : "Refresh")
                                            .font(.labelMedium())
                                            .foregroundColor(AppTheme.primary)
                                    }
                                }
                                .disabled(isGeneratingSummary)
                            }
                            
                            if let summary = aiSummary {
                                VStack(alignment: .leading, spacing: AppTheme.Spacing.md) {
                                    // Summary
                                    Text(summary.summary)
                                        .font(.bodyMedium())
                                        .foregroundColor(AppTheme.textSecondary)
                                    
                                    // Key Points
                                    if !summary.keyPoints.isEmpty {
                                        VStack(alignment: .leading, spacing: 4) {
                                            Text("Key Points")
                                                .font(.labelMedium())
                                                .foregroundColor(AppTheme.textPrimary)
                                            
                                            ForEach(summary.keyPoints, id: \.self) { point in
                                                HStack(alignment: .top, spacing: 8) {
                                                    Circle()
                                                        .fill(AppTheme.primary)
                                                        .frame(width: 6, height: 6)
                                                        .padding(.top, 6)
                                                    Text(point)
                                                        .font(.bodySmall())
                                                        .foregroundColor(AppTheme.textSecondary)
                                                }
                                            }
                                        }
                                    }
                                    
                                    // Action Items
                                    if !summary.actionItems.isEmpty {
                                        VStack(alignment: .leading, spacing: 4) {
                                            HStack {
                                                Text("Action Items")
                                                    .font(.labelMedium())
                                                    .foregroundColor(AppTheme.textPrimary)
                                                
                                                Spacer()
                                                
                                                Button {
                                                    addActionItemsAsTasks(summary.actionItems)
                                                } label: {
                                                    Text("Add as Tasks")
                                                        .font(.labelSmall())
                                                        .foregroundColor(AppTheme.success)
                                                }
                                            }
                                            
                                            ForEach(summary.actionItems, id: \.self) { item in
                                                HStack(alignment: .top, spacing: 8) {
                                                    Image(systemName: "checkmark.circle")
                                                        .font(.system(size: 12))
                                                        .foregroundColor(AppTheme.success)
                                                    Text(item)
                                                        .font(.bodySmall())
                                                        .foregroundColor(AppTheme.textSecondary)
                                                }
                                            }
                                        }
                                    }
                                }
                                .padding()
                                .background(AppTheme.primary.opacity(0.05))
                                .cornerRadius(AppTheme.Radius.md)
                            }
                        }
                    }
                }
                .padding()
            }
            .background(color.color)
            .navigationTitle(note == nil ? "New Note" : "Edit Note")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") { dismiss() }
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    HStack {
                        if note != nil {
                            Button {
                                hapticManager.taskDeleted()
                                notesManager.deleteNote(note!)
                                dismiss()
                            } label: {
                                Image(systemName: "trash")
                                    .foregroundColor(AppTheme.error)
                            }
                        }
                        
                        Button("Save") {
                            saveNote()
                        }
                        .fontWeight(.semibold)
                        .disabled(title.isEmpty)
                    }
                }
            }
        }
    }
    
    private func saveNote() {
        hapticManager.noteSaved()
        
        if var existingNote = note {
            existingNote.title = title
            existingNote.content = content
            existingNote.folder = folder
            existingNote.color = color
            existingNote.tags = tags
            
            if let summary = aiSummary {
                existingNote.aiSummary = summary.summary
                existingNote.aiKeyPoints = summary.keyPoints
                existingNote.aiExtractedTasks = summary.actionItems
            }
            
            notesManager.updateNote(existingNote)
        } else {
            var newNote = Note(title: title, content: content, folder: folder, color: color, tags: tags)
            
            if let summary = aiSummary {
                newNote.aiSummary = summary.summary
                newNote.aiKeyPoints = summary.keyPoints
                newNote.aiExtractedTasks = summary.actionItems
            }
            
            notesManager.addNote(newNote)
        }
        
        dismiss()
    }
    
    private func generateSummary() {
        isGeneratingSummary = true
        hapticManager.aiSuggestion()
        
        let tempNote = Note(title: title, content: content)
        
        Task {
            if let summary = await aiManager.summarizeNote(tempNote) {
                await MainActor.run {
                    aiSummary = summary
                    isGeneratingSummary = false
                }
            } else {
                await MainActor.run {
                    isGeneratingSummary = false
                }
            }
        }
    }
    
    private func addActionItemsAsTasks(_ items: [String]) {
        hapticManager.taskCompleted()
        for item in items {
            taskManager.addTask(title: item, category: .work)
        }
    }
}

// MARK: - Tag Chip
struct TagChip: View {
    let tag: String
    let onRemove: () -> Void
    
    var body: some View {
        HStack(spacing: 4) {
            Text("#\(tag)")
                .font(.labelSmall())
                .foregroundColor(AppTheme.primary)
            
            Button(action: onRemove) {
                Image(systemName: "xmark.circle.fill")
                    .font(.system(size: 12))
                    .foregroundColor(AppTheme.textTertiary)
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(AppTheme.primary.opacity(0.1))
        .cornerRadius(AppTheme.Radius.full)
    }
}

// MARK: - Flow Layout
struct FlowLayout: Layout {
    var spacing: CGFloat = 8
    
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let result = FlowResult(in: proposal.width ?? 0, subviews: subviews, spacing: spacing)
        return result.size
    }
    
    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let result = FlowResult(in: bounds.width, subviews: subviews, spacing: spacing)
        for (index, frame) in result.frames.enumerated() {
            let point = CGPoint(x: bounds.minX + frame.minX, y: bounds.minY + frame.minY)
            subviews[index].place(at: point, proposal: .init(frame.size))
        }
    }
    
    struct FlowResult {
        var size: CGSize = .zero
        var frames: [CGRect] = []
        
        init(in maxWidth: CGFloat, subviews: Subviews, spacing: CGFloat) {
            var x: CGFloat = 0
            var y: CGFloat = 0
            var rowHeight: CGFloat = 0
            
            for subview in subviews {
                let size = subview.sizeThatFits(.unspecified)
                
                if x + size.width > maxWidth && x > 0 {
                    x = 0
                    y += rowHeight + spacing
                    rowHeight = 0
                }
                
                frames.append(CGRect(origin: CGPoint(x: x, y: y), size: size))
                rowHeight = max(rowHeight, size.height)
                x += size.width + spacing
            }
            
            self.size = CGSize(width: maxWidth, height: y + rowHeight)
        }
    }
}

#Preview {
    NotesView()
        .environmentObject(NotesManager())
        .environmentObject(TaskManager())
        .environmentObject(HapticManager.shared)
}