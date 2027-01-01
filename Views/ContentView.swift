import Foundation
import SwiftData
import SwiftUI

struct ContentView: View {
    let storageWarning: String?

    @Environment(\.modelContext) private var modelContext
    @State private var phase: BootstrapPhase = .loading
    @State private var showStorageAlert: Bool

    init(storageWarning: String? = nil) {
        self.storageWarning = storageWarning
        _showStorageAlert = State(initialValue: storageWarning != nil)
    }

    var body: some View {
        Group {
            switch phase {
            case .loading:
                loadingView
            case .ready:
                MainTabView(isTemporaryStorage: storageWarning != nil)
            case .failed(let message):
                failureView(message: message)
            }
        }
        .preferredColorScheme(.light)
        .task {
            await prepareData()
        }
        .alert("本地存储提示", isPresented: $showStorageAlert) {
            Button("知道了", role: .cancel) {}
        } message: {
            Text(storageWarning ?? "")
        }
    }

    private var loadingView: some View {
        ZStack {
            ScreenBackground()
            VStack(spacing: 16) {
                AvatarView(name: "宝", size: 86)
                ProgressView()
                    .tint(AppTheme.roseDeep)
                Text("正在准备宝宝档案…")
                    .font(.system(.subheadline, design: .rounded, weight: .medium))
                    .foregroundStyle(AppTheme.textSecondary)
            }
        }
    }

    private func failureView(message: String) -> some View {
        ZStack {
            ScreenBackground()
            VStack(spacing: 14) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.system(size: 32, weight: .semibold))
                    .foregroundStyle(AppTheme.apricotDeep)
                    .accessibilityHidden(true)

                Text("暂时无法打开宝宝档案")
                    .font(.system(.title3, design: .rounded, weight: .bold))
                    .foregroundStyle(AppTheme.textPrimary)
                    .multilineTextAlignment(.center)

                Text(message)
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.textSecondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)

                Button("重试") {
                    Task {
                        await prepareData()
                    }
                }
                .buttonStyle(PrimaryActionButtonStyle())
                .padding(.top, 6)
            }
            .padding(24)
            .cardStyle(padding: 22, cornerRadius: 26)
            .padding(.horizontal, 20)
        }
    }

    @MainActor
    private func prepareData() async {
        phase = .loading
        do {
            try SampleDataSeeder.seedIfNeeded(in: modelContext)
            phase = .ready
        } catch {
            phase = .failed("初始化本地数据失败：\(error.localizedDescription)")
        }
    }
}

private enum BootstrapPhase {
    case loading
    case ready
    case failed(String)
}
