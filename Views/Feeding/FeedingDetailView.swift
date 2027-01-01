import Foundation
import SwiftData
import SwiftUI

struct FeedingDetailView: View {
    let record: FeedingRecord

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @State private var errorMessage: String?
    @State private var showDeleteConfirmation = false

    private var trimmedNote: String {
        record.note.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var tint: Color {
        FeedingVisualStyle.tint(for: record.type)
    }

    private var typeName: String {
        FeedingValueText.typeName(for: record)
    }

    private var amountLabel: String {
        switch record.type {
        case .breast: return "喂养时长"
        case .formula: return "奶量"
        case .solid: return "辅食量"
        case .none: return "用量"
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    heroCard
                    detailCard
                    deleteButton
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 28)
            }
            .scrollIndicators(.hidden)
            .background(ScreenBackground())
            .navigationTitle("喂养详情")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("关闭") {
                        dismiss()
                    }
                }
            }
            .confirmationDialog(
                "删除这条喂养记录？",
                isPresented: $showDeleteConfirmation,
                titleVisibility: .visible
            ) {
                Button("删除", role: .destructive) {
                    deleteRecord()
                }
                Button("取消", role: .cancel) {}
            } message: {
                Text("删除后无法恢复。")
            }
            .errorAlert($errorMessage, title: "无法删除")
        }
    }

    private var heroCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                Image(systemName: FeedingVisualStyle.symbol(for: record.type))
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(tint)
                    .frame(width: 42, height: 42)
                    .background(Circle().fill(tint.opacity(0.14)))
                    .accessibilityHidden(true)

                Text(typeName)
                    .font(.system(.title3, design: .rounded, weight: .bold))
                    .foregroundStyle(AppTheme.textPrimary)

                if record.isSample {
                    SampleBadge()
                }

                Spacer(minLength: 4)
            }

            Text(FeedingValueText.primaryValue(for: record))
                .font(.system(.largeTitle, design: .rounded, weight: .bold))
                .foregroundStyle(AppTheme.textPrimary)
                .minimumScaleFactor(0.75)
                .lineLimit(1)

            Text("\(DateText.fullDate(record.date)) \(DateText.time(record.date))")
                .font(.footnote)
                .foregroundStyle(AppTheme.textSecondary)
        }
        .cardStyle(padding: 18, cornerRadius: 24)
    }

    private var detailCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionHeaderView(title: "记录详情")

            InfoRow(title: "喂养类型", value: typeName)
            Divider().overlay(AppTheme.divider)
            InfoRow(
                title: "喂养时间",
                value: "\(DateText.fullDate(record.date)) \(DateText.time(record.date))"
            )
            Divider().overlay(AppTheme.divider)
            InfoRow(
                title: amountLabel,
                value: FeedingValueText.primaryValue(for: record)
            )
            Divider().overlay(AppTheme.divider)

            VStack(alignment: .leading, spacing: 6) {
                Text("备注")
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.textSecondary)
                Text(trimmedNote.isEmpty ? "无备注" : trimmedNote)
                    .font(.subheadline)
                    .foregroundStyle(trimmedNote.isEmpty ? AppTheme.textSecondary : AppTheme.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.top, 2)
        }
        .cardStyle()
    }

    private var deleteButton: some View {
        Button(role: .destructive) {
            showDeleteConfirmation = true
        } label: {
            HStack(spacing: 8) {
                Image(systemName: "trash")
                Text("删除这条记录")
            }
            .font(.system(.headline, design: .rounded, weight: .semibold))
            .foregroundStyle(AppTheme.error)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(
                Capsule().fill(AppTheme.error.opacity(0.10))
            )
        }
        .buttonStyle(.plain)
        .accessibilityHint("会先请求确认，删除后无法恢复")
    }

    private func deleteRecord() {
        modelContext.delete(record)
        do {
            try modelContext.save()
            dismiss()
        } catch {
            modelContext.rollback()
            errorMessage = "删除失败：\(error.localizedDescription)"
        }
    }
}
