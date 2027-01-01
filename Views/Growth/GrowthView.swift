import Foundation
import SwiftData
import SwiftUI

struct GrowthView: View {
    let profile: BabyProfile

    @Query(sort: \GrowthRecord.date, order: .reverse) private var allRecords: [GrowthRecord]
    @State private var selectedMetric: GrowthMetric = .height
    @State private var showingAdd = false

    private var records: [GrowthRecord] {
        allRecords.filter { $0.babyID == profile.id }
    }

    private var selectedMetricHasSampleData: Bool {
        records.contains { $0.isSample && selectedMetric.value(from: $0) != nil }
    }

    var body: some View {
        NavigationStack {
            TimelineView(.periodic(from: .now, by: 60)) { _ in
                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        chartCard
                        historySection
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 8)
                    .padding(.bottom, 28)
                }
                .scrollIndicators(.hidden)
                .background(ScreenBackground())
            }
            .navigationTitle("成长")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showingAdd = true
                    } label: {
                        Image(systemName: "plus")
                            .font(.headline.weight(.semibold))
                    }
                    .accessibilityLabel("添加成长记录")
                }
            }
            .sheet(isPresented: $showingAdd) {
                AddGrowthView(profile: profile)
            }
        }
    }

    private var chartCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            SectionHeaderView(
                title: "成长曲线",
                subtitle: "仅展示已记录的数据，不包含医学参考曲线，不作为健康或发育评估依据。"
            )

            if selectedMetricHasSampleData {
                HStack(spacing: 6) {
                    SampleBadge()
                    Text("曲线与数据点包含模拟数据")
                        .font(.caption)
                        .foregroundStyle(AppTheme.textSecondary)
                }
            }

            Picker("成长指标", selection: $selectedMetric) {
                ForEach(GrowthMetric.allCases) { metric in
                    Text(metric.title).tag(metric)
                }
            }
            .pickerStyle(.segmented)

            GrowthChartView(records: records, metric: selectedMetric)
        }
        .cardStyle()
    }

    private var historySection: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeaderView(
                title: "历史记录",
                subtitle: records.isEmpty ? nil : "共 \(records.count) 条成长记录"
            )

            if records.isEmpty {
                EmptyStateView(
                    symbol: "ruler",
                    title: "还没有成长记录",
                    message: "记录身高、体重或头围，见证宝宝的每一次成长。",
                    actionTitle: "添加第一条记录",
                    action: { showingAdd = true }
                )
                .cardStyle()
            } else {
                LazyVStack(spacing: 12) {
                    ForEach(records, id: \.id) { record in
                        GrowthRecordCard(record: record)
                    }
                }
            }
        }
    }
}

private struct GrowthRecordCard: View {
    let record: GrowthRecord

    private var trimmedNote: String {
        record.note.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Text(DateText.fullDate(DateOnly.localDate(fromCanonical: record.date)))
                    .font(.system(.subheadline, design: .rounded, weight: .semibold))
                    .foregroundStyle(AppTheme.textPrimary)

                if record.isSample {
                    SampleBadge()
                }

                Spacer(minLength: 4)
            }

            HStack(alignment: .top, spacing: 8) {
                ForEach(GrowthMetric.allCases) { metric in
                    growthValue(metric: metric)
                }
            }

            if !trimmedNote.isEmpty {
                Text(trimmedNote)
                    .font(.footnote)
                    .foregroundStyle(AppTheme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .cardStyle(padding: 14, cornerRadius: 20)
    }

    private func growthValue(metric: GrowthMetric) -> some View {
        let value = metric.value(from: record)

        return VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 4) {
                Image(systemName: GrowthVisualStyle.symbol(for: metric))
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(GrowthVisualStyle.tint(for: metric))
                    .accessibilityHidden(true)

                Text(metric.title)
                    .font(.caption)
                    .foregroundStyle(AppTheme.textSecondary)
            }

            Text(value.map { "\(MeasurementText.number($0)) \(metric.unit)" } ?? "—")
                .font(.system(.footnote, design: .rounded, weight: .semibold))
                .foregroundStyle(value == nil ? AppTheme.textSecondary : AppTheme.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
