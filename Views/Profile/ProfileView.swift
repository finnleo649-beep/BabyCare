import Foundation
import SwiftData
import SwiftUI

struct ProfileView: View {
    let profile: BabyProfile
    var isTemporaryStorage: Bool = false

    @Environment(\.modelContext) private var modelContext
    @Query(sort: \GrowthRecord.date, order: .reverse) private var allGrowthRecords: [GrowthRecord]
    @Query(sort: \FeedingRecord.date, order: .reverse) private var allFeedingRecords: [FeedingRecord]
    @Query(sort: \SleepRecord.startDate, order: .reverse) private var allSleepRecords: [SleepRecord]

    @State private var showingEdit = false
    @State private var showClearConfirmation = false
    @State private var errorMessage: String?

    private var sampleRecordCount: Int {
        allGrowthRecords.filter { $0.babyID == profile.id && $0.isSample }.count
            + allFeedingRecords.filter { $0.babyID == profile.id && $0.isSample }.count
            + allSleepRecords.filter { $0.babyID == profile.id && $0.isSample }.count
    }

    private var hasSampleData: Bool {
        profile.isSample || sampleRecordCount > 0
    }

    private var aboutDescription: String {
        if isTemporaryStorage {
            return "一款用于记录宝宝成长、喂养与睡眠的本地育儿工具。本次启动无法打开本地数据库，正在使用临时内存存储；退出应用后，本次新增或修改的数据不会保留。"
        }
        return "一款用于记录宝宝成长、喂养与睡眠的本地育儿工具。宝宝资料和全部记录仅保存在当前设备上，初始内容带有“模拟数据”标记。"
    }

    var body: some View {
        NavigationStack {
            TimelineView(.periodic(from: .now, by: 60)) { timeline in
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        profileCard(now: timeline.date)

                        Button {
                            showingEdit = true
                        } label: {
                            Label("编辑宝宝资料", systemImage: "pencil")
                        }
                        .buttonStyle(PrimaryActionButtonStyle())

                        if hasSampleData {
                            demoDataCard
                        }

                        basicsCard
                        aboutCard
                        versionCard
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 8)
                    .padding(.bottom, 28)
                }
                .scrollIndicators(.hidden)
                .background(ScreenBackground())
            }
            .navigationTitle("我的")
            .sheet(isPresented: $showingEdit) {
                EditProfileView(profile: profile)
            }
            .confirmationDialog(
                "清除全部模拟记录？",
                isPresented: $showClearConfirmation,
                titleVisibility: .visible
            ) {
                Button("清除 \(sampleRecordCount) 条模拟记录", role: .destructive) {
                    clearSampleData()
                }
                Button("取消", role: .cancel) {}
            } message: {
                Text("只删除带有“模拟数据”标记的成长、喂养和睡眠记录，不会删除你新增的记录，也不会删除宝宝资料。此操作无法恢复。")
            }
            .errorAlert($errorMessage, title: "无法清除模拟数据")
        }
    }

    private func profileCard(now: Date) -> some View {
        let birthDateLocal = DateOnly.localDate(fromCanonical: profile.birthDate)
        let ageText = BabyAgeCalculator.age(from: birthDateLocal, to: now)?.formatted ?? "年龄待确认"

        return VStack(spacing: 12) {
            AvatarView(name: profile.name, size: 96)

            HStack(spacing: 8) {
                Text(profile.name)
                    .font(.system(.title2, design: .rounded, weight: .bold))
                    .foregroundStyle(AppTheme.textPrimary)
                    .multilineTextAlignment(.center)

                if profile.isSample {
                    SampleBadge()
                }
            }

            Text("\(profile.gender.displayName) · \(ageText)")
                .font(.system(.subheadline, design: .rounded, weight: .medium))
                .foregroundStyle(AppTheme.roseDeep)
        }
        .frame(maxWidth: .infinity)
        .padding(22)
        .background(
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [
                            Color.white.opacity(0.96),
                            AppTheme.blush.opacity(0.68),
                            AppTheme.apricot.opacity(0.44)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .shadow(color: AppTheme.rose.opacity(0.13), radius: 16, x: 0, y: 8)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .stroke(Color.white.opacity(0.85), lineWidth: 1)
        )
    }

    private var demoDataCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .center, spacing: 8) {
                SectionHeaderView(title: "演示数据")
                Spacer(minLength: 4)
                SampleBadge()
            }

            Text(
                profile.isSample
                    ? "当前宝宝资料仍带有初始模拟数据标记；编辑并保存资料后，资料卡不再显示该标记。"
                    : "宝宝资料已由你编辑保存，但仍有带“模拟数据”标记的记录。"
            )
            .font(.footnote)
            .foregroundStyle(AppTheme.textSecondary)
            .fixedSize(horizontal: false, vertical: true)

            Text(
                sampleRecordCount > 0
                    ? "可集中清除 \(sampleRecordCount) 条带标记的成长、喂养和睡眠记录；这不会删除你新增的记录或宝宝资料。"
                    : "目前没有带模拟标记的记录。"
            )
            .font(.footnote)
            .foregroundStyle(AppTheme.textSecondary)
            .fixedSize(horizontal: false, vertical: true)

            Button(role: .destructive) {
                showClearConfirmation = true
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "trash")
                    Text("清除全部模拟记录")
                }
                .font(.system(.subheadline, design: .rounded, weight: .semibold))
                .foregroundStyle(AppTheme.error)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(
                    Capsule().fill(
                        AppTheme.error.opacity(sampleRecordCount == 0 ? 0.05 : 0.10)
                    )
                )
            }
            .buttonStyle(.plain)
            .disabled(sampleRecordCount == 0)
            .opacity(sampleRecordCount == 0 ? 0.5 : 1)
            .accessibilityHint("会先请求确认，只删除带模拟标记的记录")
        }
        .cardStyle()
    }

    private var basicsCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionHeaderView(title: "宝宝基本资料")

            InfoRow(title: "姓名", value: profile.name)
            Divider().overlay(AppTheme.divider)
            InfoRow(title: "性别", value: profile.gender.displayName)
            Divider().overlay(AppTheme.divider)
            InfoRow(
                title: "出生日期",
                value: DateText.fullDate(DateOnly.localDate(fromCanonical: profile.birthDate))
            )
            Divider().overlay(AppTheme.divider)
            InfoRow(title: "出生身高", value: MeasurementText.cm(profile.birthHeightCM))
            Divider().overlay(AppTheme.divider)
            InfoRow(title: "出生体重", value: MeasurementText.kg(profile.birthWeightKG))
        }
        .cardStyle()
    }

    private var aboutCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                Image(systemName: "heart.circle.fill")
                    .font(.system(size: 26, weight: .semibold))
                    .foregroundStyle(AppTheme.rose)
                    .accessibilityHidden(true)

                Text(AppInfo.appName)
                    .font(.system(.title3, design: .rounded, weight: .bold))
                    .foregroundStyle(AppTheme.textPrimary)

                Spacer(minLength: 4)
            }

            Text(aboutDescription)
                .font(.footnote)
                .foregroundStyle(AppTheme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)

            Divider().overlay(AppTheme.divider)

            VStack(alignment: .leading, spacing: 5) {
                Text("关于应用")
                    .font(.system(.subheadline, design: .rounded, weight: .semibold))
                    .foregroundStyle(AppTheme.textPrimary)

                Text(AppInfo.medicalNotice)
                    .font(.footnote)
                    .foregroundStyle(AppTheme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .cardStyle()
    }

    private var versionCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionHeaderView(title: "版本信息")

            InfoRow(title: "Demo 版本", value: AppInfo.versionText)
            Divider().overlay(AppTheme.divider)
            InfoRow(
                title: "数据存储",
                value: isTemporaryStorage ? "临时内存（退出后丢失）" : "仅保存在本机"
            )
        }
        .cardStyle()
    }

    private func clearSampleData() {
        do {
            _ = try SampleDataSeeder.clearSampleRecords(in: modelContext, for: profile.id)
        } catch {
            errorMessage = "清除失败：\(error.localizedDescription)"
        }
    }
}
