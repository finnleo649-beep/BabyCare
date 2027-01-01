import Foundation

enum AppInfo {
    static let appName = "宝宝成长记"
    static let version = "1.0.0"
    static let build = "1"

    static var versionText: String {
        "\(version) (\(build))"
    }

    static let medicalNotice = "本应用是本地育儿记录工具，仅用于保存和展示您录入的宝宝资料与日常记录，不提供医疗诊断、治疗建议或健康评估。如对宝宝的健康状况有疑问，请咨询专业医疗人员。"
}
