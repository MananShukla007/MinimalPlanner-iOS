//
//  MinimalPlannerApp.swift
//  MinimalPlanner
//
//  Your Personal Assistant for Organized Living
//

import SwiftUI

@main
struct MinimalPlannerApp: App {
    @StateObject private var calendarManager = CalendarManager()
    @StateObject private var taskManager = TaskManager()
    @StateObject private var notesManager = NotesManager()
    @StateObject private var hapticManager = HapticManager.shared
    
    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(calendarManager)
                .environmentObject(taskManager)
                .environmentObject(notesManager)
                .environmentObject(hapticManager)
                .preferredColorScheme(.light)
        }
    }
}
