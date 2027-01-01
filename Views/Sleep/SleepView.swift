import Foundation
import SwiftData
import SwiftUI

struct SleepView: View {
    let profile: BabyProfile

    @Environment(\.modelContext) private var modelContext
    @Query(sort: \SleepRecord.startDate, order: .reverse) private var allRecords: [SleepRecord]

    @State private var errorMessage: String?
    @State private var showAbandonConfirmation = false

    private var records: [SleepRecord] {
        allRecords.filter { $0.babyID == profile.id }
    }

    private var activeSleep: SleepRecord? {
        records.first { $0.endDate == nil }
    }

    private var completedRecords: [SleepRecord] {
        records
            .filter { $0.endDate != nil }
            .sorted { lhs, rhs in
                if lhs.startDate != rhs.startDate { return lhs.startDate > rhs.startDate }
                return lhs.id.uuidString < rhs.id.uuidString
            }
    }

    var body: some View {
        NavigationStack {
            TimelineView(.periodic(from: .now, by: 60)) { timeline in
                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        activeSleepCard(now: timeline.date)
                        todaySummary(now: timeline.date)
                        historySection
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 8)
                    .padding(.bottom, 28)
                }
                .scrollIndicators(.hidden)
                .background(ScreenBackground())
            }
            .navigationTitle("睡眠")
            .errorAlert($errorMessage, title: "操作未完成")
            .confirmationDialog(
                "放弃本次睡眠记录？",
                isPresented: $showAbandonConfirmation,
                titleVisibility: .visible
            ) {
                Button("放弃记录", role: .destructive) {
                    abandonActiveSleep()
                }
                Button("继续记录", role: .cancel) {}
            } message: {
                Text("只会删除当前正在进行的这段睡眠记录，不会影响历史记录。")
            }
        }
    }

    // MARK: - Start / stop card

    @ViewBuilder
    private func activeSleepCard(now: Date) -> some View {
        if let activeSleep {
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 10) {
                    Image(systemName: "moon.fill")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(AppTheme.lavender)
                        .frame(width: 42, height: 42)
                        .background(Circle().fill(AppTheme.lavender.opacity(0.14)))
                        .accessibilityHidden(true)

                    Text("正在睡眠中")
                        .font(.system(.title3, design: .rounded, weight: .bold))
                        .foregroundStyle(AppTheme.textPrimary)

                    if activeSleep.isSample {
                        SampleBadge()
                    }

                    Spacer(minLength: 4)
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text("本次睡眠已持续")
                        .font(.caption)
                        .foregroundStyle(AppTheme.textSecondary)

                    Text(DurationText.long(activeSleep.duration(at: now)))
                        .font(.system(.largeTitle, design: .rounded, weight: .bold))
                        .foregroundStyle(AppTheme.roseDeep)
                        .lineLimit(1)
                        .minimumScaleFactor(0.65)
                        .accessibilityLabel("本次睡眠已持续\(DurationText.long(activeSleep.duration(at: now)))")

                    Text("开始于 \(DateText.fullDate(activeSleep.startDate)) \(DateText.time(activeSleep.startDate))")
                        .font(.footnote)
                        .foregroundStyle(AppTheme.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Button {
                    endActiveSleep()
                } label: {
                    Label("结束睡眠", systemImage: "stop.circle.fill")
                }
                .buttonStyle(PrimaryActionButtonStyle())

                Button("放弃本次记录") {
                    showAbandonConfirmation = true
                }
                .font(.footnote.weight(.medium))
                .foregroundStyle(AppTheme.textSecondary)
                .frame(maxWidth: .infinity)
                .padding(.top, 2)
            }
            .cardStyle(padding: 18, cornerRadius: 26)
        } else {
            VStack(spacing: 12) {
                Image(systemName: "moon.stars.fill")
                    .font(.system(size: 28, weight: .semibold))
                    .foregroundStyle(AppTheme.lavender)
                    .frame(width: 68, height: 68)
                    .background(Circle().fill(AppTheme.lavender.opacity(0.13)))
                    .accessibilityHidden(true)

                Text("宝宝现在没有进行中的睡眠")
                    .font(.system(.headline, design: .rounded, weight: .semibold))
                    .foregroundStyle(AppTheme.textPrimary)
                    .multilineTextAlignment(.center)

                Text("准备入睡时点按下方按钮记录开始时间，醒来后回到这里结束睡眠。")
                    .font(.footnote)
                    .foregroundStyle(AppTheme.textSecondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)

                Button {
                    startSleep()
                } label: {
                    Label("开始睡眠", systemImage: "play.fill")
                }
                .buttonStyle(PrimaryActionButtonStyle())
                .padding(.top, 4)
            }
            .frame(maxWidth: .infinity, alignment: .center)
            .cardStyle(padding: 20, cornerRadius: 26)
        }
    }

    // MARK: - Today

    private func todaySummary(now: Date) -> some View {
        let total = DailyStatistics.sleepDuration(on: now, records: records, now: now)
        let sessions = DailyStatistics.sleepSessionsTouching(day: now, records: records, now: now)
        let hasSampleRecords = sessions.contains { $0.isSample }

        return VStack(alignment: .leading, spacing: 12) {
            SectionHeaderView(
                title: "今日睡眠统计",
                subtitle: "跨天睡眠按自然日拆分统计；正在进行的睡眠计入已持续时长。"
            )

            if hasSampleRecords {
                HStack(spacing: 6) {
                    SampleBadge()
                    Text("今日统计包含模拟数据")
                        .font(.caption)
                        .foregroundStyle(AppTheme.textSecondary)
                }
            }

            LazyVGrid(
                columns: [
                    GridItem(.flexible(), spacing: 12),
                    GridItem(.flexible(), spacing: 12)
                ],
                spacing: 12
            ) {
                MetricCard(
                    title: "今日总时长",
                    value: DurationText.short(total),
                    symbol: "moon.stars.fill",
                    tint: AppTheme.lavender
                )

                MetricCard(
                    title: "今日睡眠",
                    value: "\(sessions.count) 段",
                    symbol: "clock.fill",
                    tint: AppTheme.roseDeep
                )
            }
        }
    }

    // MARK: - History

    private var historySection: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeaderView(
                title: "历史睡眠记录",
                subtitle: completedRecords.isEmpty ? nil : "共 \(completedRecords.count) 条已完成的记录"
            )

            if completedRecords.isEmpty {
                EmptyStateView(
                    symbol: "moon.stars.fill",
                    title: "还没有历史睡眠记录",
                    message: "结束一次睡眠后，完整记录会出现在这里。"
                )
                .cardStyle()
            } else {
                LazyVStack(spacing: 12) {
                    ForEach(completedRecords, id: \.id) { record in
                        SleepRecordCard(record: record)
                    }
                }
            }
        }
    }

    // MARK: - Actions

    private func startSleep() {
        guard activeSleep == nil else {
            errorMessage = "已有一条正在进行的睡眠记录，请先结束它。"
            return
        }

        let now = Date()
        if let validationError = RecordValidator.validateSleepStart(
            at: now,
            birthDate: DateOnly.localDate(fromCanonical: profile.birthDate),
            now: now
        ) {
            errorMessage = validationError.errorDescription
            return
        }

        let record = SleepRecord(
            babyID: profile.id,
            startDate: now,
            endDate: nil,
            isSample: false
        )
        modelContext.insert(record)

        do {
            try modelContext.save()
        } catch {
            modelContext.rollback()
            errorMessage = "开始睡眠失败：\(error.localizedDescription)"
        }
    }

    private func endActiveSleep() {
        guard let activeSleep else {
            errorMessage = "当前没有正在进行的睡眠记录。"
            return
        }

        let now = Date()
        if let validationError = RecordValidator.validateSleepEnd(
            startDate: activeSleep.startDate,
            endDate: now
        ) {
            errorMessage = validationError.errorDescription
            return
        }

        activeSleep.endDate = now
        do {
            try modelContext.save()
        } catch {
            modelContext.rollback()
            errorMessage = "结束睡眠失败：\(error.localizedDescription)"
        }
    }

    private func abandonActiveSleep() {
        guard let activeSleep else { return }
        modelContext.delete(activeSleep)

        do {
            try modelContext.save()
        } catch {
            modelContext.rollback()
            errorMessage = "无法放弃本次记录：\(error.localizedDescription)"
        }
    }
}

private struct SleepRecordCard: View {
    let record: SleepRecord

    private var rangeText: String {
        guard let endDate = record.endDate else { return "进行中" }
        return DateText.sleepRange(start: record.startDate, end: endDate)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top, spacing: 8) {
                Image(systemName: "moon.fill")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(AppTheme.lavender)
                    .padding(.top, 3)
                    .accessibilityHidden(true)

                Text(rangeText)
                    .font(.system(.subheadline, design: .rounded, weight: .semibold))
                    .foregroundStyle(AppTheme.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)

                Spacer(minLength: 4)

                if record.isSample {
                    SampleBadge()
                }
            }

            Divider().overlay(AppTheme.divider)

            HStack(alignment: .firstTextBaseline) {
                Text("睡眠时长")
                    .font(.caption)
                    .foregroundStyle(AppTheme.textSecondary)

                Spacer()

                Text(DurationText.long(record.duration()))
                    .font(.system(.subheadline, design: .rounded, weight: .semibold))
                    .foregroundStyle(AppTheme.textPrimary)
            }
        }
        .cardStyle(padding: 14, cornerRadius: 20)
    }
}
