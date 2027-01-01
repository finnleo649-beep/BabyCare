import Foundation
import SwiftUI

struct SampleBadge: View {
    var body: some View {
        Text("模拟数据")
            .font(.caption2.weight(.semibold))
            .foregroundStyle(AppTheme.apricotDeep)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(Capsule().fill(AppTheme.apricot.opacity(0.38)))
            .accessibilityLabel("模拟数据")
    }
}
