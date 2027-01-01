import Charts
import Foundation
import SwiftUI

struct GrowthChartView: View {
    let records: [GrowthRecord]
    let metric: GrowthMetric

    private struct ChartPoint: Identifiable {
        let id: UUID
        let date: Date
        let value: Double
    }

    private var points: [ChartPoint] {
        records
            .compactMap { record -> ChartPoint? in
                guard let value = metric.value(from: record) else { return nil }
                return ChartPoint(
                    id: record.id,
                    date: DateOnly.localDate(fromCanonical: record.date),
                    value: value
                )
            }
            .sorted { lhs, rhs in
                if lhs.date != rhs.date { return lhs.date < rhs.date }
                return lhs.id.uuidString < rhs.id.uuidString
            }
    }

    private var latestPoint: ChartPoint? {
        points.last
    }

    private var tint: Color {
        GrowthVisualStyle.tint(for: metric)
    }

    var body: some View {
        if points.isEmpty {
            EmptyStateView(
                symbol: GrowthVisualStyle.symbol(for: metric),
                title: "暂无\(metric.title)记录",
                message: "添加包含\(metric.title)的成长记录后，这里会展示变化曲线。"
            )
        } else {
            VStack(alignment: .leading, spacing: 8) {
                HStack(alignment: .firstTextBaseline) {
                    Text("最近：\(MeasurementText.number(latestPoint?.value ?? 0)) \(metric.unit)")
                    Spacer()
                    Text("共 \(points.count) 个数据点")
                }
                .font(.caption)
                .foregroundStyle(AppTheme.textSecondary)

                Chart(points) { point in
                    AreaMark(
                        x: .value("日期", point.date),
                        y: .value(metric.title, point.value)
                    )
                    .interpolationMethod(.monotone)
                    .foregroundStyle(
                        LinearGradient(
                            colors: [tint.opacity(0.24), tint.opacity(0.02)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )

                    LineMark(
                        x: .value("日期", point.date),
                        y: .value(metric.title, point.value)
                    )
                    .interpolationMethod(.monotone)
                    .foregroundStyle(tint)
                    .lineStyle(StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))

                    PointMark(
                        x: .value("日期", point.date),
                        y: .value(metric.title, point.value)
                    )
                    .foregroundStyle(tint)
                    .symbolSize(42)
                }
                .chartLegend(.hidden)
                .frame(height: 210)
                .accessibilityLabel(
                    Text("\(metric.title)成长曲线，共 \(points.count) 个数据点，单位为 \(metric.unit)")
                )
            }
        }
    }
}
