# 宝宝成长记 · BabyCare

宝宝成长记是一款使用 Swift + SwiftUI 开发的本地母婴育儿管理 iOS Demo，最低支持 iOS 17。应用使用 SwiftData 保存宝宝资料与日常记录，使用 Swift Charts 展示成长曲线。

> 本应用仅用于记录和展示，不构成医疗诊断或建议。

## 功能

### 首页
- 宝宝头像、姓名、月龄与天数
- 今日喂养次数、今日睡眠时长、最近一次喂养
- 成长记录摘要
- 喂养、成长、睡眠快速记录入口

### 成长
- 记录身高、体重、头围与备注
- Swift Charts 展示成长曲线，支持切换身高／体重／头围
- 查看历史记录

### 喂养
- 母乳、奶粉、辅食三种喂养类型
- 记录喂养时间、时长或奶量、备注
- 新增、查看详情、删除记录

### 睡眠
- 开始／结束睡眠，自动计算时长
- 跨天统计、今日睡眠统计
- 历史睡眠记录
- 进行中的睡眠在应用重启后继续保留

### 我的
- 展示宝宝姓名、性别、出生日期、出生身高、出生体重
- 编辑宝宝资料
- 关于应用与版本信息
- 清除初始模拟记录

## 技术栈

Swift、SwiftUI、SwiftData、Swift Charts、XCTest、XCUITest。无第三方依赖。

## 项目结构

```text
BabyCare/
├── App/          应用入口与版本信息
├── Models/       SwiftData 数据模型
├── Views/        首页、成长、喂养、睡眠、我的
├── Components/   通用界面组件
├── Services/     持久化、统计、校验与日期服务
├── Resources/    应用图标与配色资源
├── Tests/        单元测试与 UI 冒烟测试
├── .github/      GitHub Actions 工作流
└── README.md
```

## 运行

环境要求：Xcode 15 或更新版本、iOS 17 或更新版本的模拟器。

```bash
open BabyCare.xcodeproj
```

选择 scheme **BabyCare** 和一个 iPhone 模拟器，按 `Cmd+R` 运行，按 `Cmd+U` 运行测试。

GitHub Actions 会自动执行单元测试与 UI 测试；UI 测试截图可在 Actions 运行的 Artifacts 中下载。

## 说明

- 首次启动会在本机创建一份模拟宝宝资料与示例记录，可在「我的」页清除模拟记录。
- 所有资料与记录仅保存在设备本地。
- 当前 Demo 版本：`1.0.0 (1)`。
