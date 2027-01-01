import Foundation
import SwiftUI

enum AppTheme {
    static let cream = Color(red: 1.000, green: 0.973, blue: 0.941)
    static let creamDeep = Color(red: 0.988, green: 0.929, blue: 0.882)
    static let card = Color(red: 1.000, green: 0.996, blue: 0.988)
    static let blush = Color(red: 0.980, green: 0.878, blue: 0.902)
    static let pink = Color(red: 0.953, green: 0.757, blue: 0.816)
    static let rose = Color(red: 0.855, green: 0.475, blue: 0.588)
    static let roseDeep = Color(red: 0.620, green: 0.282, blue: 0.384)
    static let apricot = Color(red: 0.973, green: 0.855, blue: 0.733)
    static let apricotDeep = Color(red: 0.647, green: 0.384, blue: 0.204)
    static let lavender = Color(red: 0.557, green: 0.482, blue: 0.678)
    static let textPrimary = Color(red: 0.235, green: 0.180, blue: 0.200)
    static let textSecondary = Color(red: 0.467, green: 0.404, blue: 0.427)
    static let divider = Color(red: 0.925, green: 0.875, blue: 0.898)
    static let error = Color(red: 0.690, green: 0.239, blue: 0.239)
    static let fieldBackground = Color(red: 0.996, green: 0.965, blue: 0.945)
}

struct ScreenBackground: View {
    var body: some View {
        ZStack {
            LinearGradient(
                colors: [AppTheme.cream, AppTheme.creamDeep.opacity(0.65)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            GeometryReader { geometry in
                Circle()
                    .fill(AppTheme.pink.opacity(0.28))
                    .frame(width: 300, height: 300)
                    .blur(radius: 38)
                    .position(x: geometry.size.width + 20, y: -20)

                Circle()
                    .fill(AppTheme.apricot.opacity(0.26))
                    .frame(width: 280, height: 280)
                    .blur(radius: 42)
                    .position(x: -30, y: geometry.size.height * 0.64)
            }
        }
        .ignoresSafeArea()
    }
}

extension View {
    func cardStyle(padding: CGFloat = 16, cornerRadius: CGFloat = 22) -> some View {
        self
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(AppTheme.card)
                    .shadow(color: AppTheme.roseDeep.opacity(0.07), radius: 14, x: 0, y: 7)
            )
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .stroke(AppTheme.divider.opacity(0.65), lineWidth: 1)
            )
    }

    func errorAlert(_ message: Binding<String?>, title: String = "提示") -> some View {
        modifier(ErrorAlertModifier(message: message, title: title))
    }
}

private struct ErrorAlertModifier: ViewModifier {
    @Binding var message: String?
    let title: String

    func body(content: Content) -> some View {
        content.alert(
            title,
            isPresented: Binding(
                get: { message != nil },
                set: { isPresented in
                    if !isPresented { message = nil }
                }
            )
        ) {
            Button("知道了", role: .cancel) {
                message = nil
            }
        } message: {
            Text(message ?? "")
        }
    }
}

struct PrimaryActionButtonStyle: ButtonStyle {
    var tint: Color = AppTheme.roseDeep

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(.headline, design: .rounded, weight: .semibold))
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .padding(.horizontal, 18)
            .background(
                Capsule()
                    .fill(tint.opacity(configuration.isPressed ? 0.82 : 1))
            )
            .scaleEffect(configuration.isPressed ? 0.985 : 1)
            .animation(.easeOut(duration: 0.14), value: configuration.isPressed)
    }
}

enum FeedingVisualStyle {
    static func symbol(for type: FeedingType?) -> String {
        switch type {
        case .breast: return "heart.fill"
        case .formula: return "drop.fill"
        case .solid: return "fork.knife"
        case .none: return "drop.fill"
        }
    }

    static func tint(for type: FeedingType?) -> Color {
        switch type {
        case .breast: return AppTheme.roseDeep
        case .formula: return AppTheme.apricotDeep
        case .solid: return AppTheme.lavender
        case .none: return AppTheme.rose
        }
    }
}

enum GrowthVisualStyle {
    static func symbol(for metric: GrowthMetric) -> String {
        switch metric {
        case .height: return "ruler"
        case .weight: return "scalemass.fill"
        case .headCircumference: return "circle.dashed"
        }
    }

    static func tint(for metric: GrowthMetric) -> Color {
        switch metric {
        case .height: return AppTheme.roseDeep
        case .weight: return AppTheme.apricotDeep
        case .headCircumference: return AppTheme.lavender
        }
    }
}
