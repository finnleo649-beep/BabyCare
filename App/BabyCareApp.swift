import Foundation
import SwiftData
import SwiftUI

@main
struct BabyCareApp: App {
    private let container: ModelContainer
    private let storageWarning: String?

    init() {
        let loaded = Self.loadContainer()
        container = loaded.container
        storageWarning = loaded.warning
    }

    var body: some Scene {
        WindowGroup {
            ContentView(storageWarning: storageWarning)
        }
        .modelContainer(container)
    }

    /// Uses the persistent SwiftData store. If the disk store cannot be opened,
    /// the app falls back to temporary in-memory storage and clearly warns the
    /// user that records will not survive quitting.
    private static func loadContainer() -> (container: ModelContainer, warning: String?) {
        do {
            return (try PersistenceController.makeContainer(), nil)
        } catch {
            let message = "无法打开本地数据库，已改用临时内存存储。退出应用后，本次新增的数据不会保留。\n\n原因：\(error.localizedDescription)"
            do {
                return (try PersistenceController.makeContainer(inMemory: true), message)
            } catch {
                fatalError("无法创建数据容器：\(error.localizedDescription)")
            }
        }
    }
}
