import Foundation
import SwiftData
import SwiftUI

struct FeedingView: View {
    let profile: BabyProfile

    @Query(sort: \FeedingRecord.date, order: .reverse) private var allRecords: [FeedingRecord]
    @State private var activeSheet: FeedingSheet?

    private var records: [FeedingRecord] {
        allRecords.filter { $0.babyID == profile.id }
    }

    var body: some View {
        NavigationStack {
            TimelineView(.periodic(from: .now, by: 60)) { timeline in
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 16) {
                        if records.isEmpty {
                            emptyState
                        } else {
                            overviewCard(now: timeline.date)

                            ForEach(daySections(now: timeline.date)) { section in
                                daySection(section, now: timeline.date)
                            }
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 8)
                    .padding(.bottom, 28)
                }
                .scrollIndicators(.hidden)
                .background(ScreenBackground())
            }
            .navigationTitle("喂养")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        activeSheet = .add
                    } label: {
                        Image(systemName: "plus")
                            .font(.headline.weight(.semibold))
                    }
                    .accessibilityLabel("添加喂养记录")
                }
            }
            .sheet(item: $activeSheet) { sheet in
                switch sheet {
                case .add:
                    AddFeedingView(profile: profile)
                case .detail(let record):
                    FeedingDetailView(record: record)
                }
            }
        }
    }

    private var emptyState: some View {
        EmptyStateView(
            symbol: "drop.fill",
            title: "还没有喂养记录",
            message: "记录母乳、奶粉或辅食，让每一天的喂养都有迹可循。",
            actionTitle: "记录第一次喂养",
            action: { activeSheet = .add }
        )
        .cardStyle()
    }

    private func overviewCard(now: Date) -> some View {
        let todayCount = DailyStatistics.feedingRecords(on: now, from: records).count

        return HStack(alignment: .center, spacing: 12) {
            Image(systemName: "heart.fill")
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(AppTheme.roseDeep)
                .frame(width: 44, height: 44)
                .background(Circle().fill(AppTheme.blush.opacity(0.7)))
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 4) {
                Text(todayCount == 0 ? "今天还没有喂养记录" : "今天已喂养 \(todayCount) 次")
                    .font(.system(.headline, design: .rounded, weight: .semibold))
                    .foregroundStyle(AppTheme.textPrimary)

                Text("共 \(records.count) 条喂养记录，点按任意记录可查看详情")
                    .font(.footnote)
                    .foregroundStyle(AppTheme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 4)

            if records.contains(where: { $0.isSample }) {
                SampleBadge()
            }
        }
        .cardStyle(padding: 14, cornerRadius: 20)
    }

    private func daySections(now: Date) -> [FeedingDaySection] {
        let calendar = Calendar.current
        let grouped = Dictionary(grouping: records) { record in
            calendar.startOfDay(for: record.date)
        }

        return grouped.keys.sorted(by: >).map { day in
            let sortedRecords = grouped[day, default: []].sorted { lhs, rhs in
                if lhs.date != rhs.date { return lhs.date > rhs.date }
                return lhs.id.uuidString < rhs.id.uuidString
            }
            return FeedingDaySection(day: day, records: sortedRecords)
        }
    }

    private func daySection(_ section: FeedingDaySection, now: Date) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Text(DateText.daySectionTitle(for: section.day, now: now))
                    .font(.system(.subheadline, design: .rounded, weight: .semibold))
                    .foregroundStyle(AppTheme.textSecondary)

                Spacer(minLength: 8)

                Text("\(section.records.count) 次")
                    .font(.caption)
                    .foregroundStyle(AppTheme.textSecondary)
            }
            .padding(.horizontal, 4)

            ForEach(section.records, id: \.id) { record in
                Button {
                    activeSheet = .detail(record)
                } label: {
                    FeedingRowView(record: record)
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("feeding.row")
                .accessibilityLabel(feedingAccessibilityLabel(for: record))
                .accessibilityHint("打开喂养详情，可查看备注或删除记录")
            }
        }
    }

    private func feedingAccessibilityLabel(for record: FeedingRecord) -> String {
        var parts = [
            FeedingValueText.typeName(for: record),
            FeedingValueText.primaryValue(for: record),
            DateText.time(record.date)
        ]
        let note = record.note.trimmingCharacters(in: .whitespacesAndNewlines)
        if !note.isEmpty {
            parts.append(note)
        }
        return parts.joined(separator: "，")
    }
}

private struct FeedingDaySection: Identifiable {
    let day: Date
    let records: [FeedingRecord]

    var id: Date { day }
}

private enum FeedingSheet: Identifiable {
    case add
    case detail(FeedingRecord)

    var id: String {
        switch self {
        case .add:
            return "add"
        case .detail(let record):
            return record.id.uuidString
        }
    }
}
