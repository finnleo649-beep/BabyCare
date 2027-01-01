import Foundation
import SwiftData
import SwiftUI

struct HomeView: View {
    let profile: BabyProfile
    let onOpenSleep: () -> Void

    @Query(sort: \FeedingRecord.date, order: .reverse) private var allFeedingRecords: [FeedingRecord]
    @Query(sort: \GrowthRecord.date, order: .reverse) private var allGrowthRecords: [GrowthRecord]
    @Query(sort: \SleepRecord.startDate, order: .reverse) private var allSleepRecords: [SleepRecord]

    @State private var activeSheet: HomeSheet?

    private var feedingRecords: [FeedingRecord] {
        allFeedingRecords.filter { $0.babyID == profile.id }
    }

    private var growthRecords: [GrowthRecord] {
        allGrowthRecords.filter { $0.babyID == profile.id }
    }

    private var sleepRecords: [SleepRecord] {
        allSleepRecords.filter { $0.babyID == profile.id }
    }

    private var hasSampleRecords: Bool {
        feedingRecords.contains { $0.isSample }
            || growthRecords.contains { $0.isSample }
            || sleepRecords.contains { $0.isSample }
    }

    private var hasSampleData: Bool {
        profile.isSample || hasSampleRecords
    }

    private var hasSampleGrowthRecords: Bool {
        growthRecords.contains { $0.isSample }
    }

    private var sampleNoticeText: String {
        var actions: [String] = []
        if hasSampleRecords {
            actions.append("模拟记录可在「我的」页集中清除")
        }
        if profile.isSample {
            actions.append("宝宝资料可在「我的」页编辑并保存后转为你的资料")
        }
        return "当前包含初始模拟数据，仅用于功能演示。" + actions.joined(separator: "；") + "。"
    }

    var body: some View {
        NavigationStack {
            TimelineView(.periodic(from: .now, by: 60)) { timeline in
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        headerCard(now: timeline.date)

                        if hasSampleData {
                            sampleNotice
                        }

                        todayMetrics(now: timeline.date)
                        recentFeedingSection(now: timeline.date)
                        growthSummarySection
                        quickActionsSection
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 8)
                    .padding(.bottom, 28)
                }
                .scrollIndicators(.hidden)
                .background(ScreenBackground())
            }
            .navigationTitle(AppInfo.appName)
            .navigationBarTitleDisplayMode(.inline)
            .sheet(item: $activeSheet) { sheet in
                switch sheet {
                case .feeding:
                    AddFeedingView(profile: profile)
                case .growth:
                    AddGrowthView(profile: profile)
                }
            }
        }
    }

    // MARK: - Header

    private func headerCard(now: Date) -> some View {
        let birthDateLocal = DateOnly.localDate(fromCanonical: profile.birthDate)

        return HStack(alignment: .center, spacing: 16) {
            AvatarView(name: profile.name, size: 78)

            VStack(alignment: .leading, spacing: 5) {
                HStack(alignment: .center, spacing: 6) {
                    Text(profile.name)
                        .font(.system(.title2, design: .rounded, weight: .bold))
                        .foregroundStyle(AppTheme.textPrimary)
                        .lineLimit(2)
                        .minimumScaleFactor(0.8)

                    if profile.isSample {
                        SampleBadge()
                    }
                }

                if let age = BabyAgeCalculator.age(from: birthDateLocal, to: now) {
                    Text(age.formatted)
                        .font(.system(.title, design: .rounded, weight: .bold))
                        .foregroundStyle(AppTheme.roseDeep)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)

                    Text("宝宝年龄 · 出生于 \(DateText.fullDate(birthDateLocal))")
                        .font(.caption)
                        .foregroundStyle(AppTheme.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                } else {
                    Text("出生日期尚未确认")
                        .font(.footnote)
                        .foregroundStyle(AppTheme.textSecondary)
                }
            }

            Spacer(minLength: 0)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [
                            Color.white.opacity(0.96),
                            AppTheme.blush.opacity(0.70),
                            AppTheme.apricot.opacity(0.48)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .shadow(color: AppTheme.rose.opacity(0.14), radius: 16, x: 0, y: 8)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .stroke(Color.white.opacity(0.85), lineWidth: 1)
        )
    }

    private var sampleNotice: some View {
        HStack(alignment: .top, spacing: 9) {
            Image(systemName: "info.circle.fill")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(AppTheme.apricotDeep)
                .accessibilityHidden(true)

            Text(sampleNoticeText)
                .font(.footnote)
                .foregroundStyle(AppTheme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(AppTheme.apricot.opacity(0.25))
        )
    }

    // MARK: - Today

    private func todayMetrics(now: Date) -> some View {
        let todayFeeds = DailyStatistics.feedingRecords(on: now, from: feedingRecords)
        let sleepTotal = DailyStatistics.sleepDuration(on: now, records: sleepRecords, now: now)

        return LazyVGrid(
            columns: [
                GridItem(.flexible(), spacing: 12),
                GridItem(.flexible(), spacing: 12)
            ],
            spacing: 12
        ) {
            MetricCard(
                title: "今日喂养",
                value: "\(todayFeeds.count) 次",
                detail: todayFeeds.isEmpty ? "今天还没有喂养记录" : "按自然日统计",
                symbol: "drop.fill",
                tint: AppTheme.roseDeep
            )

            MetricCard(
                title: "今日睡眠",
                value: DurationText.short(sleepTotal),
                detail: "跨天按实际时段累计",
                symbol: "moon.stars.fill",
                tint: AppTheme.lavender
            )
        }
    }

    // MARK: - Latest feeding

    @ViewBuilder
    private func recentFeedingSection(now: Date) -> some View {
        let latest = DailyStatistics.latestFeeding(from: feedingRecords)

        VStack(alignment: .leading, spacing: 12) {
            SectionHeaderView(title: "最近一次喂养")

            if let latest {
                HStack(alignment: .center, spacing: 12) {
                    Image(systemName: FeedingVisualStyle.symbol(for: latest.type))
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(FeedingVisualStyle.tint(for: latest.type))
                        .frame(width: 42, height: 42)
                        .background(
                            Circle().fill(FeedingVisualStyle.tint(for: latest.type).opacity(0.14))
                        )
                        .accessibilityHidden(true)

                    VStack(alignment: .leading, spacing: 4) {
                        Text("\(FeedingValueText.typeName(for: latest)) · \(FeedingValueText.primaryValue(for: latest))")
                            .font(.system(.subheadline, design: .rounded, weight: .semibold))
                            .foregroundStyle(AppTheme.textPrimary)
                            .fixedSize(horizontal: false, vertical: true)

                        Text(DateText.recentFeedTime(latest.date, now: now))
                            .font(.footnote)
                            .foregroundStyle(AppTheme.textSecondary)
                    }

                    Spacer(minLength: 4)

                    if latest.isSample {
                        SampleBadge()
                    }
                }
            } else {
                Text("还没有喂养记录，可以使用下方“记喂养”快速添加。")
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .cardStyle()
    }

    // MARK: - Growth summary

    @ViewBuilder
    private var growthSummarySection: some View {
        let summary = GrowthSummary(records: growthRecords)

        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                SectionHeaderView(title: "成长记录摘要")
                Spacer(minLength: 8)
                if !summary.isEmpty {
                    Text("共 \(summary.recordCount) 条")
                        .font(.caption)
                        .foregroundStyle(AppTheme.textSecondary)
                }
            }

            if hasSampleGrowthRecords {
                HStack(spacing: 6) {
                    SampleBadge()
                    Text("成长数据含模拟记录")
                        .font(.caption)
                        .foregroundStyle(AppTheme.textSecondary)
                }
            }

            if summary.isEmpty {
                EmptyStateView(
                    symbol: "chart.line.uptrend.xyaxis",
                    title: "还没有成长数据",
                    message: "记录身高、体重或头围后，这里会显示最近一次测量摘要。"
                )
            } else {
                HStack(alignment: .top, spacing: 8) {
                    growthColumn(metric: .height, measurement: summary.height)
                    Divider().frame(height: 72)
                    growthColumn(metric: .weight, measurement: summary.weight)
                    Divider().frame(height: 72)
                    growthColumn(metric: .headCircumference, measurement: summary.headCircumference)
                }
            }
        }
        .cardStyle()
    }

    private func growthColumn(metric: GrowthMetric, measurement: GrowthMeasurement?) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 4) {
                Image(systemName: GrowthVisualStyle.symbol(for: metric))
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(GrowthVisualStyle.tint(for: metric))
                    .accessibilityHidden(true)

                Text(metric.title)
                    .font(.caption)
                    .foregroundStyle(AppTheme.textSecondary)
            }

            Text(measurement.map { "\(MeasurementText.number($0.value)) \(metric.unit)" } ?? "—")
                .font(.system(.subheadline, design: .rounded, weight: .semibold))
                .foregroundStyle(measurement == nil ? AppTheme.textSecondary : AppTheme.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.7)

            if let measurement {
                Text(DateText.shortDate(DateOnly.localDate(fromCanonical: measurement.date)))
                    .font(.caption2)
                    .foregroundStyle(AppTheme.textSecondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: - Quick actions

    private var quickActionsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeaderView(title: "快速记录")

            HStack(alignment: .top, spacing: 10) {
                QuickActionButton(
                    title: "记喂养",
                    subtitle: "时长 / 奶量",
                    symbol: "drop.fill",
                    tint: AppTheme.roseDeep,
                    identifier: "home.quick.feeding",
                    action: { activeSheet = .feeding }
                )

                QuickActionButton(
                    title: "记成长",
                    subtitle: "身高体重头围",
                    symbol: "chart.line.uptrend.xyaxis",
                    tint: AppTheme.apricotDeep,
                    identifier: "home.quick.growth",
                    action: { activeSheet = .growth }
                )

                QuickActionButton(
                    title: "记睡眠",
                    subtitle: "开始 / 结束",
                    symbol: "moon.stars.fill",
                    tint: AppTheme.lavender,
                    identifier: "home.quick.sleep",
                    action: onOpenSleep
                )
            }
        }
        .cardStyle()
    }
}

private enum HomeSheet: String, Identifiable {
    case feeding
    case growth

    var id: String { rawValue }
}
