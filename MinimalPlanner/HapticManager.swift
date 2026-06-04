//
//  HapticManager.swift
//  MinimalPlanner
//
//  Comprehensive haptic feedback system for delightful interactions
//

import SwiftUI
import CoreHaptics
import Combine

// MARK: - Haptic Manager
class HapticManager: ObservableObject {
    static let shared = HapticManager()
    
    private var engine: CHHapticEngine?
    @Published var isHapticsEnabled: Bool = true
    
    private init() {
        prepareHaptics()
    }
    
    // MARK: - Engine Setup
    private func prepareHaptics() {
        guard CHHapticEngine.capabilitiesForHardware().supportsHaptics else { return }
        
        do {
            engine = try CHHapticEngine()
            try engine?.start()
            
            // Handle engine reset
            engine?.resetHandler = { [weak self] in
                do {
                    try self?.engine?.start()
                } catch {
                    print("Failed to restart haptic engine: \(error)")
                }
            }
            
            // Handle engine stopped
            engine?.stoppedHandler = { reason in
                print("Haptic engine stopped: \(reason)")
            }
        } catch {
            print("Failed to create haptic engine: \(error)")
        }
    }
    
    // MARK: - Simple Haptics
    
    /// Light impact - for subtle feedback
    func impact(style: UIImpactFeedbackGenerator.FeedbackStyle) {
        guard isHapticsEnabled else { return }
        let generator = UIImpactFeedbackGenerator(style: style)
        generator.impactOccurred()
    }
    
    /// Selection feedback - for picker/selection changes
    func selection() {
        guard isHapticsEnabled else { return }
        let generator = UISelectionFeedbackGenerator()
        generator.selectionChanged()
    }
    
    /// Notification feedback - for success/warning/error
    func notification(type: UINotificationFeedbackGenerator.FeedbackType) {
        guard isHapticsEnabled else { return }
        let generator = UINotificationFeedbackGenerator()
        generator.notificationOccurred(type)
    }
    
    // MARK: - Custom Haptic Patterns
    
    /// Task completed - satisfying completion feel
    func taskCompleted() {
        guard isHapticsEnabled, CHHapticEngine.capabilitiesForHardware().supportsHaptics else {
            notification(type: .success)
            return
        }
        
        do {
            let pattern = try taskCompletedPattern()
            let player = try engine?.makePlayer(with: pattern)
            try player?.start(atTime: CHHapticTimeImmediate)
        } catch {
            notification(type: .success)
        }
    }
    
    private func taskCompletedPattern() throws -> CHHapticPattern {
        // Rising success pattern
        let events: [CHHapticEvent] = [
            CHHapticEvent(
                eventType: .hapticTransient,
                parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.5),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.3)
                ],
                relativeTime: 0
            ),
            CHHapticEvent(
                eventType: .hapticTransient,
                parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.8),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.5)
                ],
                relativeTime: 0.1
            ),
            CHHapticEvent(
                eventType: .hapticContinuous,
                parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.6),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.2)
                ],
                relativeTime: 0.15,
                duration: 0.2
            )
        ]
        
        return try CHHapticPattern(events: events, parameters: [])
    }
    
    /// Task deleted - quick dismissive feel
    func taskDeleted() {
        guard isHapticsEnabled, CHHapticEngine.capabilitiesForHardware().supportsHaptics else {
            notification(type: .warning)
            return
        }
        
        do {
            let pattern = try taskDeletedPattern()
            let player = try engine?.makePlayer(with: pattern)
            try player?.start(atTime: CHHapticTimeImmediate)
        } catch {
            notification(type: .warning)
        }
    }
    
    private func taskDeletedPattern() throws -> CHHapticPattern {
        let events: [CHHapticEvent] = [
            CHHapticEvent(
                eventType: .hapticTransient,
                parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.7),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.8)
                ],
                relativeTime: 0
            ),
            CHHapticEvent(
                eventType: .hapticTransient,
                parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.4),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.5)
                ],
                relativeTime: 0.08
            )
        ]
        
        return try CHHapticPattern(events: events, parameters: [])
    }
    
    /// Pull to refresh feedback
    func pullToRefresh() {
        guard isHapticsEnabled, CHHapticEngine.capabilitiesForHardware().supportsHaptics else {
            impact(style: .medium)
            return
        }
        
        do {
            let pattern = try pullToRefreshPattern()
            let player = try engine?.makePlayer(with: pattern)
            try player?.start(atTime: CHHapticTimeImmediate)
        } catch {
            impact(style: .medium)
        }
    }
    
    private func pullToRefreshPattern() throws -> CHHapticPattern {
        let events: [CHHapticEvent] = [
            CHHapticEvent(
                eventType: .hapticContinuous,
                parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.4),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.2)
                ],
                relativeTime: 0,
                duration: 0.15
            ),
            CHHapticEvent(
                eventType: .hapticTransient,
                parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.9),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.6)
                ],
                relativeTime: 0.15
            )
        ]
        
        return try CHHapticPattern(events: events, parameters: [])
    }
    
    /// Swipe action feedback
    func swipeAction() {
        guard isHapticsEnabled else { return }
        impact(style: .light)
    }
    
    /// Button tap feedback
    func buttonTap() {
        guard isHapticsEnabled else { return }
        impact(style: .light)
    }
    
    /// Long press trigger
    func longPress() {
        guard isHapticsEnabled, CHHapticEngine.capabilitiesForHardware().supportsHaptics else {
            impact(style: .heavy)
            return
        }
        
        do {
            let pattern = try longPressPattern()
            let player = try engine?.makePlayer(with: pattern)
            try player?.start(atTime: CHHapticTimeImmediate)
        } catch {
            impact(style: .heavy)
        }
    }
    
    private func longPressPattern() throws -> CHHapticPattern {
        let events: [CHHapticEvent] = [
            CHHapticEvent(
                eventType: .hapticContinuous,
                parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.3),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.1)
                ],
                relativeTime: 0,
                duration: 0.3
            ),
            CHHapticEvent(
                eventType: .hapticTransient,
                parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: 1.0),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.5)
                ],
                relativeTime: 0.3
            )
        ]
        
        return try CHHapticPattern(events: events, parameters: [])
    }
    
    /// Error feedback
    func error() {
        guard isHapticsEnabled, CHHapticEngine.capabilitiesForHardware().supportsHaptics else {
            notification(type: .error)
            return
        }
        
        do {
            let pattern = try errorPattern()
            let player = try engine?.makePlayer(with: pattern)
            try player?.start(atTime: CHHapticTimeImmediate)
        } catch {
            notification(type: .error)
        }
    }
    
    private func errorPattern() throws -> CHHapticPattern {
        let events: [CHHapticEvent] = [
            CHHapticEvent(
                eventType: .hapticTransient,
                parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: 1.0),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: 1.0)
                ],
                relativeTime: 0
            ),
            CHHapticEvent(
                eventType: .hapticTransient,
                parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.8),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.8)
                ],
                relativeTime: 0.1
            ),
            CHHapticEvent(
                eventType: .hapticTransient,
                parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.5),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.6)
                ],
                relativeTime: 0.2
            )
        ]
        
        return try CHHapticPattern(events: events, parameters: [])
    }
    
    /// Calendar day change
    func calendarDayChange() {
        guard isHapticsEnabled else { return }
        selection()
    }
    
    /// Note saved
    func noteSaved() {
        guard isHapticsEnabled else { return }
        notification(type: .success)
    }
    
    /// Tab change
    func tabChange() {
        guard isHapticsEnabled else { return }
        impact(style: .light)
    }
    
    /// Drag feedback
    func drag() {
        guard isHapticsEnabled else { return }
        impact(style: .soft)
    }
    
    /// Drop feedback
    func drop() {
        guard isHapticsEnabled else { return }
        impact(style: .rigid)
    }
    
    /// AI suggestion received
    func aiSuggestion() {
        guard isHapticsEnabled, CHHapticEngine.capabilitiesForHardware().supportsHaptics else {
            notification(type: .success)
            return
        }
        
        do {
            let pattern = try aiSuggestionPattern()
            let player = try engine?.makePlayer(with: pattern)
            try player?.start(atTime: CHHapticTimeImmediate)
        } catch {
            notification(type: .success)
        }
    }
    
    private func aiSuggestionPattern() throws -> CHHapticPattern {
        // Gentle, magical feel for AI suggestions
        let events: [CHHapticEvent] = [
            CHHapticEvent(
                eventType: .hapticTransient,
                parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.3),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.1)
                ],
                relativeTime: 0
            ),
            CHHapticEvent(
                eventType: .hapticContinuous,
                parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.5),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.3)
                ],
                relativeTime: 0.05,
                duration: 0.25
            ),
            CHHapticEvent(
                eventType: .hapticTransient,
                parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.7),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.4)
                ],
                relativeTime: 0.3
            )
        ]
        
        return try CHHapticPattern(events: events, parameters: [])
    }
}

// MARK: - SwiftUI View Extension
extension View {
    func hapticOnTap(_ style: UIImpactFeedbackGenerator.FeedbackStyle = .light) -> some View {
        self.onTapGesture {
            HapticManager.shared.impact(style: style)
        }
    }
}
