import Foundation
import SwiftData
import SwiftUI

enum AppTab: Hashable {
    case home
    case growth
    case feeding
    case sleep
    case profile
}

struct MainTabView: View {
    var isTemporaryStorage: Bool = false

    @Query(sort: \BabyProfile.createdAt, order: .forward) private var profiles: [BabyProfile]
    @State private var selectedTab: AppTab = .home

    var body: some View {
        if let profile = profiles.first {
            TabView(selection: $selectedTab) {
                HomeView(profile: profile, onOpenSleep: { selectedTab = .sleep })
                    .tabItem {
                        Label("首页", systemImage: "house.fill")
                    }
                    .tag(AppTab.home)

                GrowthView(profile: profile)
                    .tabItem {
                        Label("成长", systemImage: "chart.line.uptrend.xyaxis")
                    }
                    .tag(AppTab.growth)

                FeedingView(profile: profile)
                    .tabItem {
                        Label("喂养", systemImage: "drop.fill")
                    }
                    .tag(AppTab.feeding)

                SleepView(profile: profile)
                    .tabItem {
                        Label("睡眠", systemImage: "moon.stars.fill")
                    }
                    .tag(AppTab.sleep)

                ProfileView(profile: profile, isTemporaryStorage: isTemporaryStorage)
                    .tabItem {
                        Label("我的", systemImage: "person.crop.circle.fill")
                    }
                    .tag(AppTab.profile)
            }
            .tint(AppTheme.roseDeep)
        } else {
            ZStack {
                ScreenBackground()
                EmptyStateView(
                    symbol: "person.crop.circle",
                    title: "未找到宝宝档案",
                    message: "请重新打开应用以初始化本地数据。"
                )
                .cardStyle()
                .padding(.horizontal, 20)
            }
        }
    }
}
