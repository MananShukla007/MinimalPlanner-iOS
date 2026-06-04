//
//  AppTheme.swift
//  MinimalPlanner
//
//  Created by Manan Shukla on 1/29/26.
//


//
//  AppTheme.swift
//  MinimalPlanner
//
//  Design system: Colors, Typography, Spacing
//

import SwiftUI

// MARK: - App Theme
struct AppTheme {
    
    // MARK: - Primary Colors
    static let primary = Color(hex: "1A1A2E")           // Deep midnight
    static let primaryDark = Color(hex: "0F0F1A")       // Darker shade
    static let primaryLight = Color(hex: "2D2D44")      // Lighter shade
    
    // MARK: - Accent Colors
    static let accent = Color(hex: "E8D5B7")            // Warm sand
    static let accentSecondary = Color(hex: "F0E6D3")   // Light cream
    static let success = Color(hex: "4ECDC4")           // Teal success
    static let warning = Color(hex: "FFB347")           // Warm orange
    static let error = Color(hex: "FF6B6B")             // Soft red
    static let info = Color(hex: "74B9FF")              // Sky blue
    
    // MARK: - Background Colors
    static let background = Color(hex: "FAFAFA")        // Off-white
    static let backgroundSecondary = Color(hex: "F5F5F5") // Light gray
    static let cardBackground = Color.white
    static let cardBackgroundElevated = Color(hex: "FFFFFF")
    
    // MARK: - Text Colors
    static let textPrimary = Color(hex: "1A1A2E")
    static let textSecondary = Color(hex: "6B7280")
    static let textTertiary = Color(hex: "9CA3AF")
    static let textInverse = Color.white
    
    // MARK: - Gradient Definitions
    static let primaryGradient = LinearGradient(
        colors: [primary, primaryLight],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
    
    static let warmGradient = LinearGradient(
        colors: [accent, accentSecondary],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
    
    static let sunriseGradient = LinearGradient(
        colors: [Color(hex: "FF9A9E"), Color(hex: "FECFEF"), Color(hex: "FECFEF")],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
    
    static let oceanGradient = LinearGradient(
        colors: [Color(hex: "667EEA"), Color(hex: "764BA2")],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
    
    // MARK: - Spacing
    struct Spacing {
        static let xs: CGFloat = 4
        static let sm: CGFloat = 8
        static let md: CGFloat = 16
        static let lg: CGFloat = 24
        static let xl: CGFloat = 32
        static let xxl: CGFloat = 48
    }
    
    // MARK: - Corner Radius
    struct Radius {
        static let sm: CGFloat = 8
        static let md: CGFloat = 12
        static let lg: CGFloat = 16
        static let xl: CGFloat = 24
        static let full: CGFloat = 100
    }
    
    // MARK: - Shadows
    struct Shadow {
        static let light = Color.black.opacity(0.04)
        static let medium = Color.black.opacity(0.08)
        static let heavy = Color.black.opacity(0.12)
        static let colored = primary.opacity(0.15)
    }
    
    // MARK: - Animation Durations
    struct Animation {
        static let fast: Double = 0.2
        static let normal: Double = 0.35
        static let slow: Double = 0.5
        static let spring = SwiftUI.Animation.spring(response: 0.4, dampingFraction: 0.75)
        static let bouncy = SwiftUI.Animation.spring(response: 0.5, dampingFraction: 0.6)
        static let smooth = SwiftUI.Animation.easeInOut(duration: normal)
    }
}

// MARK: - Color Extension for Hex
extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 3: // RGB (12-bit)
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6: // RGB (24-bit)
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8: // ARGB (32-bit)
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (1, 1, 1, 0)
        }
        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue: Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}

// MARK: - Custom Font System
extension Font {
    // Display fonts - for large headlines
    static func displayLarge() -> Font {
        .system(size: 34, weight: .bold, design: .rounded)
    }
    
    static func displayMedium() -> Font {
        .system(size: 28, weight: .bold, design: .rounded)
    }
    
    static func displaySmall() -> Font {
        .system(size: 24, weight: .semibold, design: .rounded)
    }
    
    // Headline fonts
    static func headlineLarge() -> Font {
        .system(size: 20, weight: .semibold, design: .rounded)
    }
    
    static func headlineMedium() -> Font {
        .system(size: 18, weight: .semibold, design: .rounded)
    }
    
    static func headlineSmall() -> Font {
        .system(size: 16, weight: .semibold, design: .rounded)
    }
    
    // Body fonts
    static func bodyLarge() -> Font {
        .system(size: 16, weight: .regular, design: .rounded)
    }
    
    static func bodyMedium() -> Font {
        .system(size: 14, weight: .regular, design: .rounded)
    }
    
    static func bodySmall() -> Font {
        .system(size: 12, weight: .regular, design: .rounded)
    }
    
    // Label fonts
    static func labelLarge() -> Font {
        .system(size: 14, weight: .medium, design: .rounded)
    }
    
    static func labelMedium() -> Font {
        .system(size: 12, weight: .medium, design: .rounded)
    }
    
    static func labelSmall() -> Font {
        .system(size: 10, weight: .medium, design: .rounded)
    }
}

// MARK: - View Extensions for Theme
extension View {
    func cardStyle(padding: CGFloat = AppTheme.Spacing.md) -> some View {
        self
            .padding(padding)
            .background(AppTheme.cardBackground)
            .cornerRadius(AppTheme.Radius.lg)
            .shadow(color: AppTheme.Shadow.light, radius: 8, x: 0, y: 4)
    }
    
    func elevatedCardStyle() -> some View {
        self
            .padding(AppTheme.Spacing.md)
            .background(AppTheme.cardBackgroundElevated)
            .cornerRadius(AppTheme.Radius.xl)
            .shadow(color: AppTheme.Shadow.medium, radius: 16, x: 0, y: 8)
    }
    
    func glassStyle() -> some View {
        self
            .background(.ultraThinMaterial)
            .cornerRadius(AppTheme.Radius.lg)
    }
}

// MARK: - Priority Colors
extension TaskPriority {
    var color: Color {
        switch self {
        case .high: return AppTheme.error
        case .medium: return AppTheme.warning
        case .low: return AppTheme.info
        case .none: return AppTheme.textTertiary
        }
    }
    
    var backgroundColor: Color {
        switch self {
        case .high: return AppTheme.error.opacity(0.1)
        case .medium: return AppTheme.warning.opacity(0.1)
        case .low: return AppTheme.info.opacity(0.1)
        case .none: return AppTheme.backgroundSecondary
        }
    }
}

// MARK: - Category Colors
extension TaskCategory {
    var color: Color {
        switch self {
        case .work: return Color(hex: "6366F1")
        case .personal: return Color(hex: "EC4899")
        case .health: return Color(hex: "10B981")
        case .finance: return Color(hex: "F59E0B")
        case .shopping: return Color(hex: "8B5CF6")
        case .other: return AppTheme.textSecondary
        }
    }
    
    var icon: String {
        switch self {
        case .work: return "briefcase.fill"
        case .personal: return "person.fill"
        case .health: return "heart.fill"
        case .finance: return "dollarsign.circle.fill"
        case .shopping: return "cart.fill"
        case .other: return "folder.fill"
        }
    }
}