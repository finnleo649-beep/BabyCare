import Foundation
import SwiftUI

struct AvatarView: View {
    let name: String
    var size: CGFloat = 72

    private var initial: String {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let first = trimmed.first else { return "宝" }
        return String(first)
    }

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            Circle()
                .fill(
                    LinearGradient(
                        colors: [AppTheme.pink, AppTheme.apricot],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .frame(width: size, height: size)
                .overlay(
                    Circle().stroke(Color.white.opacity(0.9), lineWidth: 3)
                )
                .shadow(color: AppTheme.roseDeep.opacity(0.14), radius: 10, x: 0, y: 5)
                .overlay(
                    Text(initial)
                        .font(.system(size: size * 0.42, weight: .bold, design: .rounded))
                        .foregroundStyle(AppTheme.roseDeep)
                )

            Image(systemName: "heart.fill")
                .font(.system(size: size * 0.13, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: size * 0.30, height: size * 0.30)
                .background(Circle().fill(AppTheme.roseDeep))
                .overlay(Circle().stroke(AppTheme.card, lineWidth: 2))
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}
