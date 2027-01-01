import Foundation
import SwiftUI

struct FeedingRowView: View {
    let record: FeedingRecord

    private var trimmedNote: String {
        record.note.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            Image(systemName: FeedingVisualStyle.symbol(for: record.type))
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(FeedingVisualStyle.tint(for: record.type))
                .frame(width: 42, height: 42)
                .background(Circle().fill(FeedingVisualStyle.tint(for: record.type).opacity(0.14)))
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 6) {
                    Text(FeedingValueText.typeName(for: record))
                        .font(.system(.subheadline, design: .rounded, weight: .semibold))
                        .foregroundStyle(AppTheme.textPrimary)
                    if record.isSample {
                        SampleBadge()
                    }
                }

                Text("\(FeedingValueText.primaryValue(for: record)) · \(DateText.time(record.date))")
                    .font(.footnote)
                    .foregroundStyle(AppTheme.textSecondary)

                if !trimmedNote.isEmpty {
                    Text(trimmedNote)
                        .font(.footnote)
                        .foregroundStyle(AppTheme.textSecondary)
                        .lineLimit(2)
                }
            }

            Spacer(minLength: 4)

            Image(systemName: "chevron.right")
                .font(.caption.weight(.semibold))
                .foregroundStyle(AppTheme.textSecondary.opacity(0.65))
                .accessibilityHidden(true)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(AppTheme.card)
                .shadow(color: AppTheme.roseDeep.opacity(0.06), radius: 12, x: 0, y: 6)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(AppTheme.divider.opacity(0.65), lineWidth: 1)
        )
        .contentShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
    }
}
