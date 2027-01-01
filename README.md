# 宝宝成长记 · BabyCare

一个使用 **Swift + SwiftUI** 编写、最低支持 **iOS 17** 的本地母婴育儿管理 Demo。应用使用 SwiftData 保存宝宝资料、成长记录、喂养记录和睡眠记录，使用 Swift Charts 展示成长曲线，不依赖任何第三方或付费 SDK。

[![iOS CI](https://github.com/finnleo649-beep/BabyCare/actions/workflows/ios-ci.yml/badge.svg?branch=main)](https://github.com/finnleo649-beep/BabyCare/actions/workflows/ios-ci.yml)

> **医疗安全声明**：本应用是育儿记录工具，不是医疗诊断工具。成长数据仅用于记录和展示，不构成医疗建议，也不用于判断宝宝是否患病或发育是否正常。如对宝宝的健康状况有疑问，请咨询专业医疗人员。

> **当前验证状态**：源码最初在 Windows 上生成；Windows 本机没有 Swift/Xcode，但 **GitHub Actions 的 macOS Runner 已成功完成真实编译并运行全部 XCTest**。2027-01-01 的运行使用 Xcode 26.6、Swift 6.3.3 编译器与 iPhone Air（iOS 26.5）模拟器，**6 个测试套件共 36 个测试、0 失败，输出 `TEST SUCCEEDED`**。运行记录见 [iOS CI #53136573629](https://github.com/finnleo649-beep/BabyCare/actions/runs/53136573629)。尚未人工在 Xcode 模拟器里点按验证 UI/交互，也尚未在 iOS 17.x 运行时或真机上执行；详见[构建与验证状态](#构建与验证状态)。

## 功能概览

### 首页 Home

- 展示宝宝首字头像占位、姓名、性别标记和根据出生日期自动计算的年龄（月龄 + 剩余天数）。
- 今日喂养次数：按当前日历的自然日筛选全部喂养记录。
- 今日睡眠时长：汇总与今天有重叠的全部睡眠时段；跨午夜的睡眠按午夜拆分，正在进行的睡眠只统计到当前时刻。
- 最近一次喂养：显示类型、时长/奶量/辅食量和「今天 HH:mm / 昨天 HH:mm / 日期 HH:mm」。
- 成长记录摘要：显示最近一次身高、体重、头围及各项自己的测量日期；缺少某一项时显示「—」。摘要含模拟记录时会显示「模拟数据」标识。
- 快速记录入口：记喂养、记成长直接打开对应表单；记睡眠跳转到睡眠 Tab。
- 初始内容带有「模拟数据」徽标与顶部说明；模拟记录可在「我的」页集中清除。资料被编辑并保存后资料卡不再带模拟标记，只要还存在模拟记录，相关摘要与列表就会继续标注。

### 成长 Growth

- 记录日期、身高（cm）、体重（kg）、头围（cm）和备注；至少填写一项测量值。
- 使用 Swift Charts 绘制身高、体重、头围切换曲线，包含最近一次数据提示与数据点数量。
- 历史记录按日期倒序展示，每条记录同时显示三项测量值（缺失项为「—」）。
- 空状态提供「添加第一条记录」入口；导航栏 `+` 可随时新增。
- 图表和文案明确说明：仅展示已录入数据，不包含医学参考曲线，不作为健康或发育评估依据。
- 曲线卡片在数据中包含模拟记录时显示「模拟数据」标识；历史记录逐条带徽标。

### 喂养 Feeding

- 支持母乳喂养、奶粉喂养、辅食喂养三种类型，表单字段随类型切换：
  - 母乳：喂养时长（整数分钟）。
  - 奶粉：奶量（ml）。
  - 辅食：辅食量（g）。
- 所有类型都包含喂养时间（日期 + 时间）和可选备注。
- 记录按自然日分组、同日按时间倒序；点按记录打开详情。
- 详情页显示完整字段，并提供带二次确认的删除操作；删除成功后才关闭页面。
- 新增与删除都会显式调用 SwiftData 保存；失败时回滚并显示错误，不会假装成功。

### 睡眠 Sleep

- 点按「开始睡眠」创建一条 `endDate = nil` 的进行中记录；点按「结束睡眠」写入结束时间。
- 自动计算已完成时长或进行中的已持续时长；页面每 60 秒刷新一次，保证跨午夜和进行中时长不会停住。
- 今日睡眠统计：总时长与睡眠片段数，跨天按实际重叠时段统计；含模拟记录时显示标识。
- 历史列表只展示已完成记录，按开始时间倒序，显示起止时间、跨天日期和时长。
- 进行中的记录会持久化：应用被关闭后重新打开仍可继续计时或结束。
- 允许「放弃本次记录」（二次确认），用于纠正误触；历史记录不支持删除。

### 我的 Profile

- 展示头像占位、姓名、性别、年龄、出生日期、出生身高、出生体重。
- 「编辑宝宝资料」支持修改姓名、性别（女宝宝 / 男宝宝 / 未设置）、出生日期、出生身高和出生体重，带输入校验与保存错误提示；如果保存前选了「未设置」，不会静默改成其他性别。首次保存一份仍带模拟标记的资料前会再次确认，提醒核对出生日期、出生身高、出生体重等是否已被替换为真实资料。
- 展示应用介绍、医疗安全声明、Demo 版本 `1.0.0 (1)` 和「仅保存在本机」说明；如果启动时磁盘数据库打开失败，这里会改为显示「临时内存（退出后丢失）」。
- 当资料或记录仍带模拟标记时显示「演示数据」卡片，可二次确认后**清除全部模拟记录**（仅删除成长、喂养、睡眠中 `isSample = true` 的记录，不删除宝宝资料和你新增的记录）。

### 外观与导航

- 奶油白背景，淡粉为主色，浅杏色辅助，深玫瑰色文字/操作强调色，统一圆角卡片与轻微阴影。
- 原生 `TabView` 五个 Tab：首页、成长、喂养、睡眠、我的。
- 使用系统 SF Rounded / SF 字体，不打包第三方字体；只提供浅色外观与竖屏 iPhone 布局，避免在深色模式下出现未设计的配色。

## 技术栈

| 项目 | 选择 |
|---|---|
| 语言 | Swift 5 语言模式（工程 `SWIFT_VERSION = 5.0`，Xcode 15+ 的 Swift 5.9 编译器） |
| UI | SwiftUI |
| 最低系统 | iOS 17.0 |
| 持久化 | SwiftData（磁盘存储；测试可用内存存储） |
| 图表 | Swift Charts |
| 头像与媒体 | 姓名首字占位；不使用相册或相机 |
| 测试 | XCTest + 内存 SwiftData 容器与临时磁盘存储 |
| 第三方依赖 | 无 |
| 工程格式 | 经典 `.xcodeproj`（`objectVersion = 56`，Xcode 15+ 可打开），共享 scheme `BabyCare` |

## 项目结构

```text
BabyCare/
├── BabyCare.xcodeproj/
│   ├── project.pbxproj
│   └── xcshareddata/xcschemes/BabyCare.xcscheme
├── App/
│   ├── AppInfo.swift                 # 应用名、版本、医疗安全声明
│   └── BabyCareApp.swift             # @main、ModelContainer、磁盘失败时内存回退
├── Models/
│   ├── BabyProfile.swift             # @Model 宝宝资料、BabyGender
│   ├── GrowthRecord.swift            # @Model 成长记录、GrowthMetric
│   ├── FeedingRecord.swift           # @Model 喂养记录、FeedingType
│   └── SleepRecord.swift             # @Model 睡眠记录
├── Views/
│   ├── ContentView.swift             # 启动引导：播种数据、加载/失败/重试
│   ├── MainTabView.swift             # 五个 Tab 与宝宝资料分发
│   ├── Home/
│   │   └── HomeView.swift
│   ├── Growth/
│   │   ├── GrowthView.swift          # 成长曲线、历史记录
│   │   └── AddGrowthView.swift       # 新增成长数据表单
│   ├── Feeding/
│   │   ├── FeedingView.swift         # 分组历史、入口与详情跳转
│   │   ├── AddFeedingView.swift      # 三种喂养类型的动态表单
│   │   └── FeedingDetailView.swift   # 查看与删除
│   ├── Sleep/
│   │   └── SleepView.swift           # 开始/结束/今日统计/历史
│   └── Profile/
│       ├── ProfileView.swift         # 资料、关于应用、版本
│       └── EditProfileView.swift     # 编辑表单
├── Components/
│   ├── AppTheme.swift                # 配色、背景、卡片与主按钮样式、错误弹窗
│   ├── AvatarView.swift              # 可复用首字头像
│   ├── EmptyStateView.swift          # 空状态
│   ├── FeedingRowView.swift          # 喂养记录行
│   ├── GrowthChartView.swift         # Swift Charts 曲线
│   ├── InfoRow.swift                 # 信息行
│   ├── MetricCard.swift              # 指标卡
│   ├── QuickActionButton.swift       # 快速入口
│   ├── SampleBadge.swift             # 「模拟数据」徽标
│   └── SectionHeaderView.swift       # 分区标题
├── Services/
│   ├── BabyAgeCalculator.swift       # 基于日历的月龄/天数计算
│   ├── DailyStatistics.swift         # 今日喂养、睡眠重叠与跨天统计
│   ├── DisplayFormatters.swift       # 数字解析、测量值/时长/日期文案
│   ├── GrowthSummary.swift           # 最近一次各项成长指标
│   ├── PersistenceController.swift   # Schema 与 ModelContainer 工厂
│   ├── RecordValidator.swift         # 输入校验、ValidationError
│   └── SampleDataSeeder.swift        # 首次启动模拟数据（只播种一次）与模拟记录清理
├── Resources/
│   └── Assets.xcassets/
│       ├── AccentColor.colorset
│       └── AppIcon.appiconset/AppIcon-1024.png
├── Tests/
│   ├── BabyAgeCalculatorTests.swift
│   ├── DailyStatisticsTests.swift
│   ├── GrowthSummaryTests.swift
│   ├── PersistenceTests.swift
│   ├── RecordValidatorTests.swift
│   └── SampleDataSeederTests.swift
├── .github/
│   ├── workflows/ios-ci.yml
│   └── scripts/run-ios-ci.sh
├── .gitignore
└── README.md
```

共 40 个 Swift 文件：应用 target 34 个，测试 target 6 个。另有 1 个 Asset Catalog、1 份工程文件、1 个共享 scheme、GitHub Actions workflow 与运行脚本。

## 数据模型与持久化

### SwiftData 模型

| 模型 | 主要字段 |
|---|---|
| `BabyProfile` | `id`、`name`、`genderRawValue`、`birthDate`、`birthHeightCM`、`birthWeightKG`、`isSample`、`createdAt` |
| `GrowthRecord` | `id`、`babyID`、`date`、`heightCM?`、`weightKG?`、`headCircumferenceCM?`、`note`、`isSample` |
| `FeedingRecord` | `id`、`babyID`、`typeRawValue`、`date`、`durationMinutes?`、`milkAmountML?`、`solidAmountGrams?`、`note`、`isSample` |
| `SleepRecord` | `id`、`babyID`、`startDate`、`endDate?`、`isSample` |

- 枚举以原始字符串持久化，再用计算属性映射回 `BabyGender / FeedingType`，避免依赖枚举的隐式存储行为。
- 只有一份宝宝资料；其他记录通过 `babyID` 过滤，方便后续扩展成多宝宝。
- 关系查询（今日、最近、历史、跨天）在 Services 中纯计算，模型不依赖 SwiftUI。

### 存储行为

1. 应用启动时通过 `PersistenceController.makeContainer()` 打开 SwiftData 默认的磁盘存储，并在 `WindowGroup` 上挂载 `.modelContainer(container)`。
2. 如果磁盘容器创建失败，`BabyCareApp` 会退回到**临时内存存储**继续运行，并在启动后用弹窗明确告知「退出应用后数据不会保留」以及错误原因；「我的」页也会同步显示临时内存存储说明，不会继续宣称数据已持久保存。若连内存容器也无法创建，则终止启动并输出原因。
3. `ContentView` 首次出现时调用 `SampleDataSeeder.seedIfNeeded`。只有**没有任何 `BabyProfile`** 时才插入模拟数据，然后显式 `save()`；保存失败会 `rollback()` 并把错误显示在启动失败页，可点「重试」。
4. 新增成长、新增喂养、删除喂养、开始/结束/放弃睡眠、编辑资料、清除模拟记录，都在操作后显式 `try modelContext.save()`；失败时 `rollback()` 并显示错误。成功后 SwiftUI 查询自动刷新。
5. 用户删除模拟记录后，不会因为记录数量变化而再次播种；只有全新安装（或手动删除应用数据）才会重新出现初始模拟数据。
6. `isSample` 只用于标记来源：播种数据为 `true`，用户新增记录为 `false`。编辑一份模拟宝宝资料并点「保存」时会先弹出确认；用户确认后，资料标记才变为 `false`（表示已将该资料作为自己的宝宝资料保存）。清除模拟记录只会删除记录表中 `isSample = true` 的行，保留宝宝资料与用户新增记录。它不参与任何健康判断。
7. 清除模拟记录后，如果宝宝资料本身仍是初始资料（`isSample = true`），资料卡仍会保留模拟标记；再编辑并保存资料即可移除该标记。若没有任何模拟资料与记录，首页和「我的」页的模拟提示会自动消失。

> 首次用 Xcode 运行前，如果你在开发过程中修改了 `@Model` 字段，旧模拟器数据可能无法自动迁移。开发阶段可在模拟器中删除应用后重新运行来获得干净数据；这会清除数据，正式产品需要提供迁移方案。
>
> 纯日期字段的「中午 12:00 UTC」存储锚点从本交付版本起生效。本版本之前没有已发布版本；如果你曾在开发过程中运行过更早的中间构建（当时出生日期/成长日期按本地午夜保存），请先删除应用并重新安装，或重新编辑出生日期并重新录入成长日期。当前没有为预发布中间构建提供一次性日期格式迁移。正式发布后如再调整存储格式，应补充版本化迁移。

### 初始模拟数据

首次启动且数据库为空时创建：

- 宝宝「小糯米」，女，出生日期为首次启动当天往前 5 个月再往前 12 天；出生身高 50 cm，出生体重 3.25 kg。
- 5 条成长记录（出生时到第 4 个月，含身高、体重、头围示例值）。
- 当天 1–3 条喂养记录（随首次启动时刻调整，保证时间不晚于当前时刻），以及前 3 天每天各 3 条喂养记录。
- 昨晚睡眠、当天下午已结束的午睡（若首次启动在 14:00 之后）、昨天午睡、前晚睡眠。
- 所有播种行的 `isSample = true`；首页显示「模拟数据」提示条，资料卡、成长曲线、成长/喂养/睡眠列表行、相关摘要显示「模拟数据」标识；部分示例备注也写明示例性质。

模拟数值只用于演示界面与图表，不代表任何宝宝的正常标准或医学建议。

### 日期与跨天规则

- **年龄**：把出生日期转换为本地日历的对应日期，再把该日和当前时刻都归一化到各自日历日的 00:00，计算完整月数 + 剩余天数；一个月按「下个月同一天」完成，目标月份没有该日时取该月最后一天（例如 1 月 31 日出生，2 月最后一天满 1 个月）。不会用「每 30 天算一个月」。
- **纯日期字段**：`BabyProfile.birthDate`（出生日期）与 `GrowthRecord.date`（成长记录日期）只表示某一天，不表示具体时刻。它们以「该日历日的中午 12:00 UTC」作为稳定存储锚点；写入时用**设备时区下的公历**从所选日期提取年月日，读取时转换回同一组年月日的当地日期，再进行显示、DatePicker、年龄计算、校验和图表。这样设备切换到其他时区后，出生日期与成长日期不会漂移一天；年/月/日的解析不受设备日历标识（如佛历）影响，界面显示仍按系统日历/区域格式呈现。
- **真实时刻字段**：喂养的 `date` 与睡眠的 `startDate / endDate` 是实际时间点，直接按本机时区存储与显示，不经过纯日期锚点转换。
- **今日喂养**：使用 `Calendar.isDate(_:inSameDayAs:)` 判断自然日，不使用「最近 24 小时」；今日次数与分组使用同一个日历。
- **今日睡眠**：把每条睡眠与今日 `[00:00, 次日 00:00)` 求交叠时长再求和，因此 22:30–06:30 的睡眠会分别计入昨天 1.5 小时、今天 6.5 小时。进行中的睡眠结束时间取 `now`，不会把尚未发生的时间计入。
- **未来/早于出生**：成长记录按日期、喂养按具体时间、睡眠开始按当前时刻校验；记录不能落在未来，也不能早于宝宝出生日。
- **自动刷新**：首页、成长、喂养、睡眠、我的页使用每 60 秒触发一次的 `TimelineView`，跨越午夜或设备时区变化后，月龄、日期展示、自然日统计与「今天/昨天」分组会重新计算。
- **时区/日历**：运行期的本地日期转换使用设备当前 `Calendar`，纯日期的存储锚点固定为公历 UTC。单元测试大多固定为 Asia/Shanghai 公历；`DateOnly` 另有 Tokyo / Los Angeles 往返测试，验证跨时区不会改变日期年月日。

## 表单校验与错误处理

校验只用于拦截空输入、明显笔误和日期矛盾，**不是医学阈值、生长标准或诊断规则**：

| 字段 | 规则 |
|---|---|
| 宝宝姓名 | 去掉首尾空白后非空，最多 20 个字符 |
| 出生日期 | 不晚于今天 |
| 出生身高 | 20–80 cm |
| 出生体重 | 0.3–15 kg |
| 成长身高 | 20–250 cm |
| 成长体重 | 0.3–150 kg |
| 成长头围 | 20–80 cm |
| 成长记录 | 三项至少填一项；日期不早于出生日、不晚于今天 |
| 母乳时长 | 1–240 分钟的整数 |
| 奶粉奶量 | 1–1000 ml |
| 辅食量 | 1–1000 g |
| 备注 | 去空白后最多 200 个字符 |
| 睡眠结束 | 必须严格晚于开始时间 |

其他错误处理：

- 数字输入同时接受小数点与小数逗号；非法文本、空值、超出范围分别给出明确提示。
- 空表单、无效日期、保存失败通过页内错误弹窗提示，表单保持打开，用户可修改后重试。
- 睡眠开始前检查是否已有进行中的记录；结束时若设备时钟回拨导致结束时间不晚于开始时间，会拒绝保存并提示。
- 删除喂养记录前二次确认；失败时回滚并保留记录。
- 成长曲线缺失某项数据时显示对应空状态；完全没有记录时显示整页空状态与添加入口。

## 测试

测试为真实 XCTest 源码，目标 `BabyCareTests` 使用应用作为测试宿主（`@testable import BabyCare`）：

| 文件 | 覆盖内容 |
|---|---|
| `BabyAgeCalculatorTests` | 同日 0 天、跨午夜计 1 天、整月/月+天格式、月末截断（1 月 31 日 → 闰年 2 月 29 日）、出生前返回 `nil`；`DateOnly` 在 Tokyo → 存储锚点 → Los Angeles 的日期往返、午夜刚过时取本地日期、佛历（Buddhist）设备下的公历日期字段转换 |
| `DailyStatisticsTests` | 自然日喂养过滤、跨天最近喂养、跨午夜睡眠拆分、进行中睡眠截至当前、**进行中睡眠跨午夜**、叠加片段与未来时段排除、时长文案 |
| `GrowthSummaryTests` | 每项指标从「包含该项的最新记录」取值、缺失项处理、空摘要 |
| `RecordValidatorTests` | 资料/成长/喂养/睡眠校验边界、200/201 字符备注、空值/非法数字、小数逗号 |
| `SampleDataSeederTests` | 首次播种数量与关联、全部为模拟标记、无未来记录、重复调用不重复播种；清除模拟记录后用户新增的三类记录与宝宝资料仍保留 |
| `PersistenceTests` | 内存存储插入/删除/保存；临时磁盘存储关闭后重新打开仍能读到资料与成长记录 |

> **云端执行结果（2027-01-01）**：这些测试已在 GitHub Actions 的 macOS Runner 上实际执行——Xcode 26.6、Swift 6.3.3 编译器、iPhone Air（iOS 26.5）模拟器，6 个测试套件共 **36 个测试、0 失败**，输出 `TEST SUCCEEDED`。运行日志见 [iOS CI 运行记录](https://github.com/finnleo649-beep/BabyCare/actions/runs/53136573629)。本次 CI 使用的是 iOS 26.5 模拟器，尚未在 iOS 17.x 运行时或真机上执行；完整分套件结果见[已在 GitHub Actions 验证](#已在-github-actions-验证)。

### Mac 上执行测试

```bash
cd /path/to/BabyCare
xcodebuild -project BabyCare.xcodeproj -scheme BabyCare \
  -destination 'platform=iOS Simulator,name=iPhone 15' test
```

模拟器名称与系统版本取决于本机安装的 runtime；先运行 `xcrun simctl list devices available` 或
`xcodebuild -project BabyCare.xcodeproj -scheme BabyCare -showdestinations` 选择可用项。
也可在 Xcode 中直接按 **Cmd+U**。

## Mac 打开与运行步骤

### 1. 准备环境

1. 使用一台安装了 **Xcode 15 或更新版本**的 Mac（macOS 版本需满足所选 Xcode 的要求）。
2. 首次打开 Xcode 后，在 **Xcode → Settings → Platforms** 安装至少一个 **iOS 17 或更新版本**的 Simulator runtime。
3. 将 Windows 上的整个 `BabyCare` 文件夹完整传到 Mac（建议先压缩为 zip），解压后确认 `BabyCare.xcodeproj`、`App`、`Models`、`Views`、`Components`、`Services`、`Resources`、`Tests` 同级存在。不要只复制 Swift 文件，也不要丢掉 `.xcodeproj` 里的 `xcshareddata`。

### 2. 打开工程

```bash
cd /path/to/BabyCare
open BabyCare.xcodeproj
```

或双击 `BabyCare.xcodeproj`。项目没有 Swift Package 或 CocoaPods 依赖，不需要执行 `pod install` 或解析第三方包。

打开后确认：

- 顶部 scheme 选择 **BabyCare**；若未自动出现，在 **Product → Scheme → Manage Schemes…** 中确认共享 scheme 可见。
- 左侧工程导航器中能看到 App、Models、Views（含 Home/Growth/Feeding/Sleep/Profile 子组）、Components、Services、Resources、Tests。
- 目标 BabyCare 的 **General → Minimum Deployments** 为 iOS 17.0，Bundle Identifier 默认为 `com.example.BabyCare`。

### 3. 在模拟器运行

1. 在工具栏运行目标中选择任意 iPhone 模拟器（建议先选 iPhone 15 / iPhone SE (3rd generation) 等不同尺寸，iOS 17+）。
2. 按 **Cmd+B** 构建，**Cmd+R** 运行。
3. 首次启动应出现准备档案界面，随后进入首页，看到「小糯米」、模拟数据徽标与示例记录。
4. 验证：首页快速记录、成长曲线与新增、喂养新增/详情/删除、睡眠开始/结束及今日统计、我的页面编辑资料。
5. 关闭并重新打开应用（或在模拟器中停止后重新运行）确认资料和记录仍在；不要卸载应用。

### 4. 在真实 iPhone 运行

1. 用数据线连接 iPhone 并在设备上选择「信任此电脑」。
2. 在 Xcode 中选择目标 **BabyCare → Signing & Capabilities**，勾选 **Automatically manage signing**，在 **Team** 中选择自己的 Apple ID 开发团队。
3. 将 **Bundle Identifier** 从 `com.example.BabyCare` 改成全球唯一的标识，例如 `com.yourname.BabyCare`（如果当前标识已被占用）。
4. 在 Xcode 工具栏选择已连接的 iPhone，按 **Cmd+R**。若系统提示开发者模式或证书信任，按系统提示在 iPhone 的「设置 → 隐私与安全性 → 开发者模式」或「VPN 与设备管理」中完成授权。
5. 真机调试的免费账号可能有 7 天签名有效期；重新运行即可续签。卸载应用会删除其本地 SwiftData 数据。

### 5. 命令行构建（可选）

```bash
cd /path/to/BabyCare

# 仅构建模拟器产物（不需要真机签名）
xcodebuild -project BabyCare.xcodeproj -scheme BabyCare \
  -destination 'generic/platform=iOS Simulator' build

# 运行单元测试：把模拟器名称换成你本机可用的设备
xcodebuild -project BabyCare.xcodeproj -scheme BabyCare \
  -destination 'platform=iOS Simulator,name=iPhone 15' test
```

模拟器构建不需要真机签名；如果命令行仅构建模拟器，可在命令后追加 `CODE_SIGNING_ALLOWED=NO`。真机运行仍需在 Xcode 中选择 Team。

## GitHub Actions 云端编译与测试（Windows 用户）

工程已经包含以下文件，不需要在 Windows 上安装 Xcode：

- `.github/workflows/ios-ci.yml`：在 `push`、`pull_request` 和手动触发时运行，使用 GitHub 提供的 `macos-latest` Runner，执行 `actions/checkout@v4` 后调用仓库内的脚本。
- `.github/scripts/run-ios-ci.sh`：打印 Xcode/Swift 版本和可用模拟器，从 Runner 已安装的运行时中选择最新的可用 iPhone 模拟器（要求 iOS 17+），启动它，再串行执行 `xcodebuild test`。

工作流完成的是：**在真实 macOS/Xcode 环境中编译应用与测试 target，并运行 6 个 XCTest 文件**。它不做手动 UI 点击、截图或真机签名，也不能替代人工检查页面布局和交互。

### 1. 在 GitHub 创建空仓库

登录 GitHub，新建一个空仓库（例如 `BabyCare`）。为了首次推送不发生冲突，创建时不要勾选自动生成 README、`.gitignore` 或 License。

### 2. 只把 BabyCare 文件夹推上去

在 Windows 的 PowerShell 中执行（把用户名换成你的 GitHub 用户名）：

```powershell
cd D:\leo\BabyCare
git init
git add .
git commit -m "Initial BabyCare iOS demo with CI"
git branch -M main
git remote add origin https://github.com/<你的GitHub用户名>/BabyCare.git
git push -u origin main
```

- 只推送 `D:\leo\BabyCare`；不要把整个 `D:\leo`、`github_token.txt`、Apple 证书、描述文件或任何密码/令牌提交到仓库。
- `.github` 是隐藏目录，`git add .` 会把它一起加入；推送后可在仓库根目录看到 `.github/workflows/ios-ci.yml`。
- 如果 Git 提示缺少提交身份，可先执行：

```powershell
git config user.name "你的名字"
git config user.email "你的邮箱"
```

- 推送时使用 Git Credential Manager 或浏览器登录 GitHub，不要把 Personal Access Token 写进 remote URL 或 README。

### 3. 查看云端运行结果

1. 打开仓库的 **Actions** 页面，选择 **iOS CI** 工作流。
2. 推送后会自动开始；也可点 **Run workflow** 手动触发。
3. 点开最新一次运行，查看 **Build and test on iPhone Simulator** 作业的日志：
   - `Xcode and Swift`：Runner 使用的 Xcode/Swift 版本。
   - `Available simulators`：Runner 提供的模拟器列表。
   - `Selected simulator`：脚本选择的 iPhone 名称与系统版本。
   - 最后的 `xcodebuild test` 输出：编译错误、测试失败信息或 `** TEST SUCCEEDED **`。
4. 首次运行可能需要几分钟（启动模拟器、编译及运行测试）。若失败，把第一段 `error:` / `BUILD FAILED` / `TEST FAILED` 日志贴回来即可逐项修复。

> 当前状态（2027-01-01）：工作流已实际运行成功。Runner 使用 Xcode 26.6（Build 17F113）、Swift 6.3.3 编译器、iPhone Air（iOS 26.5）模拟器；6 个测试套件共 36 个 XCTest 全部通过（0 失败）。详见 [iOS CI #53136573629](https://github.com/finnleo649-beep/BabyCare/actions/runs/53136573629) 及[已在 GitHub Actions 验证](#已在-github-actions-验证)。实际 Xcode 版本、可用模拟器名称和运行时长由 GitHub 当时的 Runner 镜像决定；私有仓库的 Actions 用量受 GitHub 套餐额度约束，公开仓库通常免费，具体以 GitHub 当前计费规则为准。

## 构建与验证状态

### 已完成的 Windows 侧静态校验

- 逐文件检查 Swift 源码的 UTF-8 编码、换行、括号/花括号平衡、import 白名单（仅 Foundation/SwiftUI/SwiftData/Charts/XCTest）与重复的顶层类型名。
- 使用第三方 `tree-sitter` + `tree-sitter-swift` 语法解析器（仅生成环境校验工具，不进入工程依赖）解析 40 个 Swift 文件，语法树无 `ERROR` 或缺失节点；这只是语法解析，不是类型检查或编译。
- 用脚本检查 `project.pbxproj` 的对象 ID 唯一性、引用完整性、对象数量、Sources/Resources 阶段成员数、34 个应用源码与 6 个测试源码的归属、应用与测试 target 的产品类型和测试宿主设置；另用第三方 `pbxproj`（OpenStep）解析器以 UTF-8 成功加载工程文件。
- 校验共享 scheme XML 可解析，并引用两个真实 target ID。
- 校验 Asset Catalog JSON、AppIcon 为 1024×1024 的不透明 RGB PNG、AccentColor 配置。
- 人工复核所有页面的类型引用、SwiftData 调用、导航/弹窗、空状态与验证分支。
- `.github/workflows/ios-ci.yml` 通过 PyYAML 语法解析，`.github/scripts/run-ios-ci.sh` 通过 Git Bash 的 `bash -n` 语法检查；工作流随后已在 GitHub Actions 上实际运行成功（见下节）。

### 已在 GitHub Actions 验证

2027-01-01 的 [iOS CI 运行 #53136573629](https://github.com/finnleo649-beep/BabyCare/actions/runs/53136573629) 在 GitHub 提供的 `macos-latest` Runner 上成功完成（代码提交 `b7d0cb4`）：

- **真实编译与链接**：应用 target 与测试 target 在 macOS 上由 **Xcode 26.6（Build 17F113）** 编译，测试宿主正常启动并运行，`xcodebuild test` 返回 `TEST SUCCEEDED`。
- **XCTest 全量通过**：6 个测试文件、6 个测试套件合计 **36 个测试、0 失败**：

| 测试套件 | 通过数量 |
|---|---:|
| `BabyAgeCalculatorTests` | 9 |
| `DailyStatisticsTests` | 8 |
| `GrowthSummaryTests` | 2 |
| `PersistenceTests` | 2 |
| `RecordValidatorTests` | 12 |
| `SampleDataSeederTests` | 3 |

- **测试环境**：Swift 6.3.3 编译器（工程仍以 Swift 5 语言模式编译）、iPhone Air 模拟器（iOS 26.5）。
- **覆盖内容**：年龄与日期锚点、跨午夜睡眠、校验边界、首次播种与重复播种、模拟记录清理、SwiftData 插入/删除/保存、磁盘存储关闭重开。`PersistenceTests` 与 `SampleDataSeederTests` 在 CI 中均通过。
- **工程可被命令行读取**：`xcodebuild` 成功解析手写 `.xcodeproj` 与共享 scheme `BabyCare`，`TEST_HOST` / `BUNDLE_LOADER` 配置生效。

**未由这次 CI 覆盖**：Xcode 15 的具体版本、iOS 17.x 模拟器/真机运行时、手动 UI 点击路径、截图、真机签名。本次结论基于 Xcode 26.6 与 iOS 26.5 模拟器；部署目标仍为 iOS 17.0，最低运行版本仍需在 iOS 17 环境验证。

### 仍需要在 Mac/真机上人工验证

1. **iOS 17.x 运行时**：应在 Xcode 中安装 iOS 17 运行时或使用 iOS 17 真机，确认最低部署目标下的运行时行为；CI 目前只用了 iOS 26.5 模拟器。
2. **在 Xcode GUI 打开工程**：CI 用 xcodebuild 成功解析；尚未人工在 Xcode 15/26 GUI 里检查导航器显示、签名界面无警告、scheme 自动出现等体验。
3. **Swift Charts 与全部页面 UI**：曲线在空数据/单点/多点时的坐标轴与标签、不同数据量下的可读性，以及浅色外观下的实际绘制效果。
4. **布局适配**：在 iPhone SE (3rd gen)、标准尺寸与 Pro Max 上检查首页卡片高度、长年龄/长时长换行、三列成长摘要、五个 Tab 标签、表单键盘遮挡、Dynamic Type 较大字号以及 Safe Area。
5. **交互流程**：表单弹起/收起、键盘「完成」、Picker 分段控件、`.sheet(item:)` 在记录详情与新增之间切换、删除确认弹窗、开始/结束/放弃睡眠、保存模拟资料确认、清除模拟记录、退出重开数据保留。单元测试覆盖数据层，不等于手动点击路径已验证。
6. **日期/日历的实际界面行为**：CI 单元测试已验证 `DateOnly` 在 Tokyo / Los Angeles / Buddhist 日历下的换算、跨午夜睡眠、月末年龄；仍需在模拟器中实际切换时区、日历和日期，检查 DatePicker、Charts 轴标签与页面刷新。
7. **资源与配置**：应用图标在主屏/设置中的实际显示、中文显示名「宝宝成长记」、AccentColor 是否生效、仅竖屏、仅浅色、无图标透明度警告；这些配置已参与编译，但仍应人工目视确认。
8. **真机**：签名 Team、唯一 Bundle ID、iOS 17+ 真机运行、本地数据随应用生命周期保留。

### 当前版本明确未实现/限制

- 仅单个宝宝档案；不支持多宝宝切换、账号、云同步、导入导出、备份恢复或提醒通知。
- 宝宝头像为姓名首字 + 心形徽标的占位图，不支持选择相册照片或自定义头像。
- 成长和喂养记录保存后不可编辑（喂养可单独删除；成长记录不能单独删除，只能通过「清除全部模拟记录」批量移除模拟成长记录）；已完成睡眠不能单独删除，只能批量清除模拟睡眠记录；进行中的睡眠可以放弃。睡眠只能从现在开始/结束，不能手动补录或修改起止时间。
- 修改出生日期不会自动迁移或删除已有记录；若把出生日期改到部分已有记录之后，这些历史记录仍会保留。界面与文档会提示先用「清除全部模拟记录」处理示例记录，再编辑出生日期；需要更严格的资料迁移流程时应扩展专门的确认/清理步骤。
- 成长曲线仅展示录入值，不含 WHO/CDC 等生长标准或百分位；固定单位 cm / kg / ml / g，不做单位换算。
- 不提供医疗建议、疾病判断、用药提醒、疫苗计划或发育筛查。
- 仅中文、浅色、竖屏、iPhone；未专门适配 iPad 或横屏。
- 没有数据迁移层；后续若修改 `@Model` 字段，应补充 SwiftData 迁移方案。开发期可删除应用重装以重置演示数据。
- 如果磁盘 SwiftData 存储无法打开，当前回退是临时内存存储（会明确警告），而不是自动修复数据库。

## 常见问题排查

- **签名失败**：确认已选择 Team 并把 Bundle Identifier 改成唯一值；模拟器运行不需要真实团队。
- **看不到模拟器**：在 Xcode → Settings → Platforms 安装 iOS 17+ 运行时，或检查窗口工具栏的设备选择。
- **启动后提示使用了临时内存存储**：说明磁盘数据库未能打开。请保留弹窗中的错误信息，在 Xcode 控制台查看 SwiftData 报错；在这一状态下新增的数据不会跨重启保留。
- **修改模型后启动报存储/迁移错误**：开发期在模拟器或真机删除 BabyCare 应用后重新运行以重建存储；这会清空本地数据。
- **测试找不到模拟器 destination**：运行 `xcrun simctl list devices available`，把命令中的 `name=iPhone 15` 换成实际存在的设备名与系统版本。
- **想清除演示记录**：进入「我的」页的「演示数据」卡片，点「清除全部模拟记录」并确认。这只删除带模拟标记的记录，不会删除你新增的记录；如果你已经把资料改成自己的宝宝资料，随后该卡片和首页模拟提示会消失。
- **想恢复初始演示数据**：只能删除应用（或清除其数据）后重新安装运行；这会清空全部本地数据。应用内没有重新生成初始演示数据的按钮。

## 后续可扩展方向

- 多宝宝档案切换与资料头像选择（需要设计照片存储与隐私说明）。
- 成长/喂养/睡眠记录编辑与撤销、成长参考曲线（必须显式标注来源与适用条件，避免被误解为诊断）。
- SwiftData 版本化 Schema 与迁移计划、导出备份、iCloud 同步（将涉及隐私与账号设计）。
- Widget、提醒通知、无障碍细化与深色配色；这些均不在当前 Demo 范围内。
