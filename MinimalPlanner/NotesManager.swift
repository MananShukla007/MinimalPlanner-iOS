//
//  NotesManager.swift
//  MinimalPlanner
//
//  Created by Manan Shukla on 1/29/26.
//


//
//  NotesManager.swift
//  MinimalPlanner
//
//  Notes management with folders and AI features
//

import Foundation
import SwiftUI
import Combine

// MARK: - Notes Manager
class NotesManager: ObservableObject {
    @Published var notes: [Note] = []
    @Published var selectedFolder: NoteFolder?
    @Published var searchText: String = ""
    @Published var sortOption: NoteSortOption = .updatedDate
    
    private let saveKey = "saved_notes"
    private var cancellables = Set<AnyCancellable>()
    
    init() {
        loadNotes()
        setupAutoSave()
    }
    
    // MARK: - Filtered & Sorted Notes
    var filteredNotes: [Note] {
        var result = notes
        
        // Apply folder filter
        if let folder = selectedFolder {
            result = result.filter { $0.folder == folder }
        }
        
        // Apply search filter
        if !searchText.isEmpty {
            result = result.filter {
                $0.title.localizedCaseInsensitiveContains(searchText) ||
                $0.content.localizedCaseInsensitiveContains(searchText) ||
                $0.tags.contains { $0.localizedCaseInsensitiveContains(searchText) }
            }
        }
        
        // Apply sorting
        result = sortNotes(result)
        
        // Pin important notes to top
        let pinned = result.filter { $0.isPinned }
        let unpinned = result.filter { !$0.isPinned }
        
        return pinned + unpinned
    }
    
    private func sortNotes(_ notes: [Note]) -> [Note] {
        switch sortOption {
        case .updatedDate:
            return notes.sorted { $0.updatedAt > $1.updatedAt }
        case .createdDate:
            return notes.sorted { $0.createdAt > $1.createdAt }
        case .alphabetical:
            return notes.sorted { $0.title < $1.title }
        case .folder:
            return notes.sorted { $0.folder.rawValue < $1.folder.rawValue }
        }
    }
    
    // MARK: - Quick Access
    var recentNotes: [Note] {
        Array(notes.sorted { $0.updatedAt > $1.updatedAt }.prefix(5))
    }
    
    var pinnedNotes: [Note] {
        notes.filter { $0.isPinned }
    }
    
    func notes(in folder: NoteFolder) -> [Note] {
        notes.filter { $0.folder == folder }
    }
    
    // MARK: - Folder Stats
    func noteCount(in folder: NoteFolder) -> Int {
        notes.filter { $0.folder == folder }.count
    }
    
    var folderStats: [(folder: NoteFolder, count: Int)] {
        NoteFolder.allCases.map { folder in
            (folder: folder, count: noteCount(in: folder))
        }
    }
    
    // MARK: - CRUD Operations
    func addNote(_ note: Note) {
        notes.insert(note, at: 0)
        saveNotes()
    }
    
    func addNote(
        title: String,
        content: String,
        folder: NoteFolder = .general,
        color: NoteColor = .default,
        tags: [String] = []
    ) {
        let note = Note(
            title: title,
            content: content,
            folder: folder,
            color: color,
            tags: tags
        )
        addNote(note)
    }
    
    func createQuickNote(content: String) {
        let title = generateTitle(from: content)
        let note = Note(title: title, content: content)
        addNote(note)
    }
    
    private func generateTitle(from content: String) -> String {
        let firstLine = content.components(separatedBy: .newlines).first ?? content
        let truncated = String(firstLine.prefix(50))
        return truncated.isEmpty ? "Untitled Note" : truncated
    }
    
    func updateNote(_ note: Note) {
        if let index = notes.firstIndex(where: { $0.id == note.id }) {
            var updatedNote = note
            updatedNote.updatedAt = Date()
            notes[index] = updatedNote
            saveNotes()
        }
    }
    
    func deleteNote(_ note: Note) {
        notes.removeAll { $0.id == note.id }
        saveNotes()
    }
    
    func deleteNote(at offsets: IndexSet) {
        let notesToDelete = offsets.map { filteredNotes[$0] }
        notesToDelete.forEach { deleteNote($0) }
    }
    
    // MARK: - Note Actions
    func togglePin(_ note: Note) {
        if let index = notes.firstIndex(where: { $0.id == note.id }) {
            notes[index].isPinned.toggle()
            saveNotes()
        }
    }
    
    func moveToFolder(_ note: Note, folder: NoteFolder) {
        if let index = notes.firstIndex(where: { $0.id == note.id }) {
            notes[index].folder = folder
            notes[index].updatedAt = Date()
            saveNotes()
        }
    }
    
    func changeColor(_ note: Note, color: NoteColor) {
        if let index = notes.firstIndex(where: { $0.id == note.id }) {
            notes[index].color = color
            notes[index].updatedAt = Date()
            saveNotes()
        }
    }
    
    func addTag(_ note: Note, tag: String) {
        if let index = notes.firstIndex(where: { $0.id == note.id }) {
            if !notes[index].tags.contains(tag) {
                notes[index].tags.append(tag)
                notes[index].updatedAt = Date()
                saveNotes()
            }
        }
    }
    
    func removeTag(_ note: Note, tag: String) {
        if let index = notes.firstIndex(where: { $0.id == note.id }) {
            notes[index].tags.removeAll { $0 == tag }
            notes[index].updatedAt = Date()
            saveNotes()
        }
    }
    
    // MARK: - AI Integration
    func updateWithAISummary(_ note: Note, summary: NoteSummary) {
        if let index = notes.firstIndex(where: { $0.id == note.id }) {
            notes[index].aiSummary = summary.summary
            notes[index].aiKeyPoints = summary.keyPoints
            notes[index].aiExtractedTasks = summary.actionItems
            
            // Add suggested tags
            for tag in summary.suggestedTags {
                if !notes[index].tags.contains(tag) {
                    notes[index].tags.append(tag)
                }
            }
            
            notes[index].updatedAt = Date()
            saveNotes()
        }
    }
    
    // MARK: - Search & Tags
    var allTags: [String] {
        Array(Set(notes.flatMap { $0.tags })).sorted()
    }
    
    func notes(withTag tag: String) -> [Note] {
        notes.filter { $0.tags.contains(tag) }
    }
    
    // MARK: - Persistence
    private func setupAutoSave() {
        $notes
            .debounce(for: .seconds(1), scheduler: RunLoop.main)
            .sink { [weak self] _ in
                self?.saveNotes()
            }
            .store(in: &cancellables)
    }
    
    func saveNotes() {
        do {
            let data = try JSONEncoder().encode(notes)
            UserDefaults.standard.set(data, forKey: saveKey)
        } catch {
            print("Failed to save notes: \(error)")
        }
    }
    
    func loadNotes() {
        guard let data = UserDefaults.standard.data(forKey: saveKey) else {
            notes = Note.sampleNotes
            return
        }
        
        do {
            notes = try JSONDecoder().decode([Note].self, from: data)
        } catch {
            print("Failed to load notes: \(error)")
            notes = Note.sampleNotes
        }
    }
    
    // MARK: - Statistics
    var statistics: NoteStatistics {
        NoteStatistics(
            totalNotes: notes.count,
            pinnedCount: pinnedNotes.count,
            folderBreakdown: Dictionary(grouping: notes, by: { $0.folder }).mapValues { $0.count },
            totalWords: notes.reduce(0) { $0 + $1.wordCount },
            notesWithAISummary: notes.filter { $0.aiSummary != nil }.count
        )
    }
}

// MARK: - Note Sort Option
enum NoteSortOption: String, CaseIterable {
    case updatedDate = "Last Modified"
    case createdDate = "Created"
    case alphabetical = "A-Z"
    case folder = "Folder"
    
    var icon: String {
        switch self {
        case .updatedDate: return "clock.arrow.circlepath"
        case .createdDate: return "clock"
        case .alphabetical: return "textformat.abc"
        case .folder: return "folder"
        }
    }
}

// MARK: - Note Statistics
struct NoteStatistics {
    let totalNotes: Int
    let pinnedCount: Int
    let folderBreakdown: [NoteFolder: Int]
    let totalWords: Int
    let notesWithAISummary: Int
}