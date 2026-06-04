//
//  ContentView.swift
//  MinimalPlanner
//
//  Created by Manan Shukla on 1/29/26.
//


//
//  ContentView.swift
//  MinimalPlanner
//
//  Main navigation container with custom tab bar
//

import SwiftUI

struct ContentView: View {
    @State private var selectedTab: Tab = .home
    @State private var showingAddSheet = false
    @EnvironmentObject var hapticManager: HapticManager
    
    enum Tab: String, CaseIterable {
        case home = "house"
        case calendar = "calendar"
        case tasks = "checkmark.circle"
        case notes = "note.text"
        case settings = "gearshape"
        
        var title: String {
            switch self {
            case .home: return "Home"
            case .calendar: return "Calendar"
            case .tasks: return "Tasks"
            case .notes: return "Notes"
            case .settings: return "Settings"
            }
        }
    }
    
    var body: some View {
        ZStack(alignment: .bottom) {
            // Main Content
            TabView(selection: $selectedTab) {
                HomeView()
                    .tag(Tab.home)
                
                CalendarView()
                    .tag(Tab.calendar)
                
                TasksView()
                    .tag(Tab.tasks)
                
                NotesView()
                    .tag(Tab.notes)
                
                SettingsView()
                    .tag(Tab.settings)
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            
            // Custom Tab Bar
            CustomTabBar(selectedTab: $selectedTab, showingAddSheet: $showingAddSheet)
        }
        .ignoresSafeArea(.keyboard)
        .sheet(isPresented: $showingAddSheet) {
            QuickAddView()
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
        .onChange(of: selectedTab) { _ in
            hapticManager.impact(style: .light)
        }
    }
}

// MARK: - Custom Tab Bar
struct CustomTabBar: View {
    @Binding var selectedTab: ContentView.Tab
    @Binding var showingAddSheet: Bool
    @EnvironmentObject var hapticManager: HapticManager
    
    var body: some View {
        HStack(spacing: 0) {
            ForEach(Array(ContentView.Tab.allCases.enumerated()), id: \.element) { index, tab in
                if index == 2 {
                    // Center Add Button
                    AddButton {
                        hapticManager.impact(style: .medium)
                        showingAddSheet = true
                    }
                    .offset(y: -20)
                }
                
                TabBarButton(tab: tab, isSelected: selectedTab == tab) {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                        selectedTab = tab
                    }
                }
            }
        }
        .padding(.horizontal, 8)
        .padding(.top, 12)
        .padding(.bottom, 28)
        .background(
            TabBarBackground()
        )
    }
}

struct TabBarButton: View {
    let tab: ContentView.Tab
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: 4) {
                Image(systemName: tab.rawValue)
                    .font(.system(size: 22, weight: isSelected ? .semibold : .regular))
                    .symbolEffect(.bounce, value: isSelected)
                
                Text(tab.title)
                    .font(.system(size: 10, weight: .medium, design: .rounded))
            }
            .foregroundColor(isSelected ? AppTheme.primary : AppTheme.textSecondary)
            .frame(maxWidth: .infinity)
            .scaleEffect(isSelected ? 1.05 : 1.0)
            .animation(.spring(response: 0.3, dampingFraction: 0.7), value: isSelected)
        }
        .buttonStyle(.plain)
    }
}

struct AddButton: View {
    let action: () -> Void
    @State private var isPressed = false
    
    var body: some View {
        Button(action: action) {
            ZStack {
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [AppTheme.primary, AppTheme.primaryDark],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 56, height: 56)
                    .shadow(color: AppTheme.primary.opacity(0.4), radius: 12, x: 0, y: 6)
                
                Image(systemName: "plus")
                    .font(.system(size: 24, weight: .semibold))
                    .foregroundColor(.white)
                    .rotationEffect(.degrees(isPressed ? 45 : 0))
            }
        }
        .buttonStyle(ScaleButtonStyle())
        .frame(maxWidth: .infinity)
    }
}

struct TabBarBackground: View {
    var body: some View {
        RoundedRectangle(cornerRadius: 24, style: .continuous)
            .fill(.ultraThinMaterial)
            .overlay(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .stroke(Color.white.opacity(0.2), lineWidth: 1)
            )
            .shadow(color: .black.opacity(0.08), radius: 20, x: 0, y: -5)
            .ignoresSafeArea()
    }
}

// MARK: - Button Style
struct ScaleButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.9 : 1.0)
            .animation(.spring(response: 0.3, dampingFraction: 0.6), value: configuration.isPressed)
    }
}

#Preview {
    ContentView()
        .environmentObject(CalendarManager())
        .environmentObject(TaskManager())
        .environmentObject(NotesManager())
        .environmentObject(HapticManager.shared)
}