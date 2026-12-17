import SwiftUI
import ExeedCore
import Foundation

struct FeatureView: View {
    let tab: AppTab
    let feature: FeatureTab
    let vehicle: VehicleSummary
    let status: VehicleStatus

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                SourcePill(status: status)
                HeaderCard(tab: tab, feature: feature)
                pageContent
                ReadOnlyNotice()
                Spacer(minLength: 2)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
        }
        .scrollIndicators(.hidden)
    }

    @ViewBuilder
    private var pageContent: some View {
        switch tab {
        case .home:
            EmptyView()
        case .control:
            ControlPage(status: status)
        case .energy:
            ChargingPage(status: status)
        case .reports:
            ReportPage(status: status)
        case .keys:
            KeyPage(vehicle: vehicle, status: status)
        case .security:
            SecurityPage(status: status)
        }
    }
}

private struct HeaderCard: View {
    let tab: AppTab
    let feature: FeatureTab

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 12) {
                Image(systemName: tab.iconName)
                    .font(.system(size: 20, weight: .medium))
                    .foregroundStyle(Theme.accent)
                    .frame(width: 46, height: 46)
                    .background(
                        Theme.accentSoft,
                        in: RoundedRectangle(cornerRadius: 15, style: .continuous)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 15, style: .continuous)
                            .stroke(Theme.accent.opacity(0.24), lineWidth: 1)
                    )

                VStack(alignment: .leading, spacing: 2) {
                    EyebrowText(text: feature.eyebrow)
                    Text(tab.title)
                        .font(.system(size: 24, weight: .bold))
                        .foregroundStyle(Theme.textPrimary)
                }

                Spacer(minLength: 8)
                PhaseChip(text: feature.phase)
            }

            Text(feature.description)
                .font(.system(size: 12.5))
                .foregroundStyle(Theme.textMuted)
                .lineSpacing(5)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 14)
        }
        .padding(18)
        .background(Theme.cardGradient, in: Theme.cardShape)
        .overlay(Theme.cardShape.stroke(Theme.line, lineWidth: 1))
    }
}

private struct PageSection<Content: View>: View {
    let title: String
    let subtitle: String?
    let content: Content

    init(_ title: String, subtitle: String? = nil, @ViewBuilder content: () -> Content) {
        self.title = title
        self.subtitle = subtitle
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Theme.textPrimary)
                if let subtitle = subtitle {
                    Text(subtitle)
                        .font(.system(size: 11))
                        .foregroundStyle(Theme.textMuted)
                        .lineSpacing(3)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            content
        }
    }
}

private enum FeatureTone {
    case normal
    case muted
    case accent
    case blue
    case warn

    var color: Color {
        switch self {
        case .normal:
            return Theme.textPrimary
        case .muted:
            return Theme.textMuted
        case .accent:
            return Theme.accent
        case .blue:
            return Theme.accentBlue
        case .warn:
            return Theme.warn
        }
    }
}

private struct MetricSpec: Identifiable {
    let label: String
    let value: String
    let unit: String?
    let tone: FeatureTone

    var id: String { label }

    init(_ label: String, value: String, unit: String? = nil, tone: FeatureTone = .normal) {
        self.label = label
        self.value = value
        self.unit = unit
        self.tone = tone
    }
}

private struct DetailSpec: Identifiable {
    let label: String
    let value: String
    let tone: FeatureTone

    var id: String { label }

    init(_ label: String, value: String, tone: FeatureTone = .normal) {
        self.label = label
        self.value = value
        self.tone = tone
    }
}

private struct CapabilitySpec: Identifiable {
    let label: String
    let detail: String
    let available: Bool

    var id: String { label }
}

private let moduleGridColumns = [
    GridItem(.flexible(), spacing: 10),
    GridItem(.flexible(), spacing: 10),
]

private struct MetricGrid: View {
    let metrics: [MetricSpec]

    var body: some View {
        LazyVGrid(columns: moduleGridColumns, alignment: .leading, spacing: 10) {
            ForEach(metrics) { metric in
                MetricTile(metric: metric)
            }
        }
    }
}

private struct MetricTile: View {
    let metric: MetricSpec
    private let shape = RoundedRectangle(cornerRadius: 18, style: .continuous)

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(metric.label)
                .font(.system(size: 11))
                .foregroundStyle(Theme.textMuted)
                .lineLimit(1)
            Spacer(minLength: 10)
            HStack(alignment: .lastTextBaseline, spacing: 4) {
                Text(metric.value)
                    .font(.system(size: 21, weight: .bold, design: .monospaced))
                    .foregroundStyle(metric.tone.color)
                    .lineLimit(1)
                    .minimumScaleFactor(0.65)
                if let unit = metric.unit {
                    Text(unit)
                        .font(.system(size: 10.5))
                        .foregroundStyle(Theme.textMuted)
                        .lineLimit(1)
                }
            }
        }
        .padding(13)
        .frame(maxWidth: .infinity, minHeight: 86, alignment: .leading)
        .background(Theme.surface, in: shape)
        .overlay(shape.stroke(Theme.line, lineWidth: 1))
    }
}

private struct DetailsCard: View {
    let rows: [DetailSpec]
    private let shape = RoundedRectangle(cornerRadius: 18, style: .continuous)

    var body: some View {
        VStack(spacing: 0) {
            ForEach(rows.indices, id: \.self) { index in
                let row = rows[index]
                if index > 0 {
                    Rectangle()
                        .fill(Theme.line)
                        .frame(height: 1)
                }
                HStack(alignment: .top, spacing: 12) {
                    Text(row.label)
                        .font(.system(size: 11.5))
                        .foregroundStyle(Theme.textMuted)
                    Spacer(minLength: 8)
                    Text(row.value)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(row.tone.color)
                        .multilineTextAlignment(.trailing)
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(.vertical, 11)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 2)
        .background(Theme.surface, in: shape)
        .overlay(shape.stroke(Theme.line, lineWidth: 1))
    }
}

private struct CapabilityCard: View {
    let items: [CapabilitySpec]
    private let shape = RoundedRectangle(cornerRadius: 18, style: .continuous)

    var body: some View {
        VStack(spacing: 0) {
            ForEach(items.indices, id: \.self) { index in
                let item = items[index]
                if index > 0 {
                    Rectangle()
                        .fill(Theme.line)
                        .frame(height: 1)
                }
                HStack(alignment: .top, spacing: 10) {
                    Image(systemName: item.available ? "checkmark.circle.fill" : "circle.dashed")
                        .font(.system(size: 17, weight: .regular))
                        .foregroundStyle(item.available ? Theme.accent : Theme.textFaint)
                        .padding(.top, 1)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(item.label)
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(Theme.textPrimary)
                        Text(item.detail)
                            .font(.system(size: 10.5))
                            .foregroundStyle(Theme.textMuted)
                            .lineSpacing(3)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer(minLength: 0)
                }
                .padding(.vertical, 11)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 2)
        .background(Theme.surface, in: shape)
        .overlay(shape.stroke(Theme.line, lineWidth: 1))
    }
}

private struct EmptyPanel: View {
    let iconName: String
    let title: String
    let message: String
    private let shape = RoundedRectangle(cornerRadius: 18, style: .continuous)

    var body: some View {
        HStack(alignment: .top, spacing: 11) {
            Image(systemName: iconName)
                .font(.system(size: 17, weight: .medium))
                .foregroundStyle(Theme.accent)
                .frame(width: 34, height: 34)
                .background(
                    Theme.accentSoft,
                    in: RoundedRectangle(cornerRadius: 11, style: .continuous)
                )

            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.system(size: 12.5, weight: .semibold))
                    .foregroundStyle(Theme.textPrimary)
                Text(message)
                    .font(.system(size: 11))
                    .foregroundStyle(Theme.textMuted)
                    .lineSpacing(4)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(14)
        .background(Theme.noticeBg, in: shape)
        .overlay(shape.stroke(Theme.accent.opacity(0.18), lineWidth: 1))
    }
}

private struct GatePanel: View {
    let text: String
    private let shape = RoundedRectangle(cornerRadius: 16, style: .continuous)

    var body: some View {
        HStack(alignment: .top, spacing: 9) {
            Image(systemName: "lock.fill")
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(Theme.textMuted)
                .padding(.top, 1)
            Text(text)
                .font(.system(size: 11))
                .foregroundStyle(Theme.textMuted)
                .lineSpacing(4)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .padding(13)
        .background(Theme.surface, in: shape)
        .overlay(shape.stroke(Theme.line, lineWidth: 1))
    }
}

private struct ChargeProgressCard: View {
    let soc: Int?
    private let shape = RoundedRectangle(cornerRadius: 18, style: .continuous)

    private var safeSoc: Int? {
        soc.map { min(max($0, 0), 100) }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .bottom) {
                VStack(alignment: .leading, spacing: 3) {
                    EyebrowText(text: "POWER BATTERY")
                    Text("动力电池")
                        .font(.system(size: 12.5, weight: .medium))
                        .foregroundStyle(Theme.textPrimary)
                }
                Spacer(minLength: 8)
                Text(safeSoc.map { "\($0)%" } ?? "--")
                    .font(.system(size: 30, weight: .bold, design: .monospaced))
                    .foregroundStyle(safeSoc == nil ? Theme.textMuted : Theme.textPrimary)
            }

            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Theme.surfaceHigh)
                    if let safeSoc = safeSoc, safeSoc > 0 {
                        Capsule()
                            .fill(
                                LinearGradient(
                                    colors: [Theme.accent, Theme.accentBlue],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                            .frame(width: geometry.size.width * CGFloat(safeSoc) / 100)
                    }
                }
            }
            .frame(height: 9)
            .padding(.top, 12)

            Text(safeSoc == nil ? "SOC 未提供" : "剩余电量 \(safeSoc ?? 0)%")
                .font(.system(size: 10.5))
                .foregroundStyle(Theme.textMuted)
                .padding(.top, 7)
        }
        .padding(14)
        .background(
            LinearGradient(
                colors: [Theme.surface, Theme.surfaceLow],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            ),
            in: shape
        )
        .overlay(shape.stroke(Theme.line, lineWidth: 1))
    }
}

private struct ControlPage: View {
    let status: VehicleStatus

    var body: some View {
        let locked = status.doors.locked
        let windows: [Int?] = [
            status.windows.frontLeft,
            status.windows.frontRight,
            status.windows.rearLeft,
            status.windows.rearRight,
        ]
        let hasUnknownWindow = windows.contains { $0 == nil }
        let openWindowCount = windows.compactMap { $0 }.filter { $0 > 0 }.count
        let windowSummary: String
        let windowTone: FeatureTone
        if hasUnknownWindow {
            windowSummary = "未知"
            windowTone = .muted
        } else if openWindowCount == 0 {
            windowSummary = "全关"
            windowTone = .accent
        } else {
            windowSummary = "\(openWindowCount) 扇未关"
            windowTone = .warn
        }
        let trunk = status.doors.trunk

        return VStack(alignment: .leading, spacing: 18) {
            PageSection("驾驶与里程", subtitle: "总里程、挡位、车速与高压状态来自已确认的只读字段。") {
                MetricGrid(metrics: TelemetryFormat.metrics(status, groups: "drive"))
            }

            PageSection("车身状态") {
                MetricGrid(metrics: [
                    MetricSpec("门锁", value: ModuleText.lock(locked), tone: ModuleText.lockTone(locked)),
                    MetricSpec("车窗", value: windowSummary, tone: windowTone),
                    MetricSpec("后备箱", value: ModuleText.trunk(trunk), tone: ModuleText.trunkTone(trunk)),
                    MetricSpec(
                        "天窗",
                        value: ModuleText.sunroof(status.sunroof.openPct),
                        tone: status.sunroof.openPct == nil ? .muted : .normal
                    ),
                ])
                DetailsCard(rows: [
                    DetailSpec("左前门", value: ModuleText.door(status.doors.frontLeft)),
                    DetailSpec("右前门", value: ModuleText.door(status.doors.frontRight)),
                    DetailSpec("左后门", value: ModuleText.door(status.doors.rearLeft)),
                    DetailSpec("右后门", value: ModuleText.door(status.doors.rearRight)),
                    DetailSpec("前机舱", value: ModuleText.door(status.doors.hood)),
                    DetailSpec(
                        "儿童锁",
                        value: ModuleText.bool(status.doors.childLock, "已启用", "未启用")
                    ),
                    DetailSpec("天窗遮阳帘", value: ModuleText.percent(status.sunroof.shadePct)),
                ])
            }

            PageSection("空调与舒适") {
                MetricGrid(metrics: [
                    MetricSpec(
                        "空调",
                        value: ModuleText.bool(status.climate.on, "开启", "关闭"),
                        tone: ModuleText.boolTone(status.climate.on)
                    ),
                    MetricSpec(
                        "设定温度",
                        value: ModuleText.number(status.climate.targetTempC),
                        unit: "°C",
                        tone: status.climate.targetTempC == nil ? .muted : .normal
                    ),
                    MetricSpec(
                        "车内温度",
                        value: ModuleText.number(status.climate.cabinTempC),
                        unit: "°C",
                        tone: status.climate.cabinTempC == nil ? .muted : .normal
                    ),
                    MetricSpec(
                        "车外温度",
                        value: ModuleText.number(status.climate.outsideTempC),
                        unit: "°C",
                        tone: status.climate.outsideTempC == nil ? .muted : .normal
                    ),
                ])
                DetailsCard(rows: [
                    DetailSpec("风量", value: status.climate.fanLevel.map { "\($0) 档" } ?? "未知"),
                    DetailSpec("模式", value: status.climate.mode ?? "未知"),
                    DetailSpec("前挡除雾", value: ModuleText.bool(status.climate.defrost, "开启", "关闭")),
                    DetailSpec("内循环", value: ModuleText.bool(status.climate.recirculation, "开启", "关闭")),
                    DetailSpec("主驾座椅加热", value: ModuleText.seatLevel(status.climate.seatHeatDriver)),
                    DetailSpec("主驾座椅通风", value: ModuleText.seatLevel(status.climate.seatVentDriver)),
                    DetailSpec("副驾座椅加热", value: ModuleText.seatLevel(status.climate.seatHeatPassenger)),
                    DetailSpec("副驾座椅通风", value: ModuleText.seatLevel(status.climate.seatVentPassenger)),
                    DetailSpec("方向盘加热", value: ModuleText.bool(status.climate.wheelHeat, "开启", "关闭")),
                ])
            }

            PageSection("后排与中排座椅") {
                MetricGrid(metrics: TelemetryFormat.metrics(status, groups: "rearSeats"))
            }

            PageSection("轮胎与温度", subtitle: "bar 原字段与胎温；下方同时展示 kPa 原始胎压。") {
                MetricGrid(
                    metrics: TelemetryFormat.metrics(status, groups: "tireBar", "tireTemp")
                )
                DetailsCard(rows: [
                    DetailSpec(
                        "胎压状态",
                        value: ModuleText.bool(status.tires.warning, "胎压告警", "正常"),
                        tone: ModuleText.warningTone(status.tires.warning)
                    ),
                    DetailSpec("告警车轮", value: status.tires.warningWheel ?? "未知"),
                    DetailSpec("左前 kPa", value: ModuleText.kpa(status.tires.fl)),
                    DetailSpec("右前 kPa", value: ModuleText.kpa(status.tires.fr)),
                    DetailSpec("左后 kPa", value: ModuleText.kpa(status.tires.rl)),
                    DetailSpec("右后 kPa", value: ModuleText.kpa(status.tires.rr)),
                ])
            }

            GatePanel(text: "锁车、解锁、车窗、空调和座椅等写操作尚未启用；本页只展示云端返回的只读状态。")
        }
    }
}

private struct ChargingPage: View {
    let status: VehicleStatus

    var body: some View {
        let charging = status.charging
        let scheduleText: String
        if let schedule = charging.schedule {
            scheduleText = schedule.enabled
                ? "\(schedule.startTime) · \(schedule.repeatRule)"
                : "未启用"
        } else {
            scheduleText = "未知"
        }

        return VStack(alignment: .leading, spacing: 18) {
            PageSection("电量与续航") {
                ChargeProgressCard(soc: status.battery.soc)
                MetricGrid(metrics: [
                    MetricSpec(
                        "纯电续航",
                        value: status.battery.rangeEvKm.map { VehicleFormatting.number($0) } ?? "--",
                        unit: "km",
                        tone: status.battery.rangeEvKm == nil ? .muted : .normal
                    ),
                    MetricSpec(
                        "综合续航",
                        value: status.battery.rangeTotalKm.map { VehicleFormatting.number($0) } ?? "--",
                        unit: "km",
                        tone: status.battery.rangeTotalKm == nil ? .muted : .normal
                    ),
                    MetricSpec(
                        "油量",
                        value: status.battery.fuelPct.map { "\($0)" } ?? "--",
                        unit: "%",
                        tone: status.battery.fuelPct == nil ? .muted : .normal
                    ),
                    MetricSpec(
                        "电池温度",
                        value: ModuleText.number(status.battery.tempC),
                        unit: "°C",
                        tone: status.battery.tempC == nil ? .muted : .normal
                    ),
                ])
            }

            PageSection("续航口径", subtitle: "燃油原始续航，以及纯电 / 燃油的 CLTC、WLTC 口径。") {
                MetricGrid(metrics: TelemetryFormat.metrics(status, groups: "range"))
            }

            PageSection("充电口与交流输入", subtitle: "充电口状态、交流电流电压与慢充功率。") {
                MetricGrid(metrics: TelemetryFormat.metrics(status, groups: "chargingInput"))
            }

            PageSection("充电状态") {
                MetricGrid(metrics: [
                    MetricSpec(
                        "充电枪",
                        value: ModuleText.bool(charging.plugged, "已插枪", "未插枪"),
                        tone: ModuleText.boolTone(charging.plugged)
                    ),
                    MetricSpec(
                        "充电",
                        value: ModuleText.bool(charging.charging, "充电中", "未充电"),
                        tone: ModuleText.boolTone(charging.charging)
                    ),
                    MetricSpec(
                        "充电功率",
                        value: ModuleText.number(charging.powerKw),
                        unit: "kW",
                        tone: charging.powerKw == nil ? .muted : .normal
                    ),
                    MetricSpec(
                        "充电上限",
                        value: charging.limitPct.map { "\($0)" } ?? "--",
                        unit: "%",
                        tone: charging.limitPct == nil ? .muted : .normal
                    ),
                ])
                DetailsCard(rows: [
                    DetailSpec(
                        "本次充电",
                        value: charging.sessionKwh.map {
                            "\(VehicleFormatting.compactNumber($0)) kWh"
                        } ?? "未知"
                    ),
                    DetailSpec("预计剩余", value: ModuleText.remaining(charging.remainMinutes)),
                    DetailSpec(
                        "电池预热",
                        value: ModuleText.bool(charging.batteryPreheat, "开启", "关闭")
                    ),
                    DetailSpec("充电预约", value: scheduleText),
                ])
            }

            PageSection("电池健康") {
                MetricGrid(metrics: [
                    MetricSpec(
                        "SOH",
                        value: ModuleText.number(status.battery.sohPct),
                        unit: "%",
                        tone: status.battery.sohPct == nil ? .muted : .normal
                    ),
                    MetricSpec(
                        "循环次数",
                        value: status.battery.cycles.map { "\($0)" } ?? "--",
                        unit: "次",
                        tone: status.battery.cycles == nil ? .muted : .normal
                    ),
                    MetricSpec(
                        "12V 电压",
                        value: ModuleText.number(status.battery.auxVoltage12v),
                        unit: "V",
                        tone: status.battery.auxVoltage12v == nil ? .muted : .normal
                    ),
                    MetricSpec(
                        "充电状态",
                        value: ModuleText.chargingSummary(charging.charging, plugged: charging.plugged),
                        tone: ModuleText.chargingTone(charging.charging, plugged: charging.plugged)
                    ),
                ])
            }

            GatePanel(text: "充电启停、上限、预约和电池预热等写操作尚未启用；本页只展示云端返回的充电状态。")
        }
    }
}

private struct ReportPage: View {
    let status: VehicleStatus

    var body: some View {
        let locked = status.doors.locked
        let windows: [Int?] = [
            status.windows.frontLeft,
            status.windows.frontRight,
            status.windows.rearLeft,
            status.windows.rearRight,
        ]
        let hasUnknownWindow = windows.contains { $0 == nil }
        let openWindowCount = windows.compactMap { $0 }.filter { $0 > 0 }.count
        let windowSummary: String
        if hasUnknownWindow {
            windowSummary = "状态未知"
        } else if openWindowCount == 0 {
            windowSummary = "车窗全关"
        } else {
            windowSummary = "\(openWindowCount) 扇车窗未关"
        }
        let batteryTone: FeatureTone
        if let soc = status.battery.soc {
            batteryTone = soc < 20 ? .warn : .normal
        } else {
            batteryTone = .muted
        }
        let capabilities = Set(status.capabilities)

        return VStack(alignment: .leading, spacing: 18) {
            PageSection("当前快照", subtitle: "基于本次车辆数据生成的只读体检，不包含历史行程评分。") {
                MetricGrid(metrics: [
                    MetricSpec(
                        "动力电池",
                        value: status.battery.soc.map { "\($0)" } ?? "--",
                        unit: "%",
                        tone: batteryTone
                    ),
                    MetricSpec(
                        "纯电续航",
                        value: status.battery.rangeEvKm.map { VehicleFormatting.number($0) } ?? "--",
                        unit: "km",
                        tone: status.battery.rangeEvKm == nil ? .muted : .normal
                    ),
                    MetricSpec(
                        "胎压",
                        value: ModuleText.bool(status.tires.warning, "告警", "正常"),
                        tone: ModuleText.warningTone(status.tires.warning)
                    ),
                    MetricSpec("门锁", value: ModuleText.lock(locked), tone: ModuleText.lockTone(locked)),
                ])
                DetailsCard(rows: [
                    DetailSpec("车窗", value: windowSummary),
                    DetailSpec(
                        "充电",
                        value: ModuleText.chargingSummary(
                            status.charging.charging,
                            plugged: status.charging.plugged
                        )
                    ),
                    DetailSpec("数据来源", value: status.sample ? "演示数据" : "云端只读"),
                    DetailSpec("数据更新时间", value: VehicleFormatting.relativeTime(status.updatedAt)),
                    DetailSpec(
                        "车辆数据时间",
                        value: status.lastSeenAt.map { VehicleFormatting.relativeTime($0) } ?? "未提供"
                    ),
                    DetailSpec(
                        "最后上报时间",
                        value: status.reportedAt.map { VehicleFormatting.relativeTime($0) } ?? "未提供"
                    ),
                    DetailSpec(
                        "累计里程",
                        value: TelemetryFormat.display(status, key: "odometer") ?? "未知"
                    ),
                ])
            }

            PageSection("平均能耗") {
                MetricGrid(metrics: TelemetryFormat.metrics(status, groups: "efficiency"))
            }

            PageSection("充电后统计") {
                MetricGrid(metrics: TelemetryFormat.metrics(status, groups: "sinceCharge"))
            }

            PageSection("加油后统计") {
                MetricGrid(metrics: TelemetryFormat.metrics(status, groups: "sinceRefuel"))
            }

            PageSection("能量分配", subtitle: "最近一段行程的能量分配占比。") {
                MetricGrid(metrics: TelemetryFormat.metrics(status, groups: "energyBreakdown"))
            }

            PageSection("数据接入进度", subtitle: "EXEED-Ha 的 119 个字段均有只读展示：73 个 confirmed，46 个待确认原始值。") {
                CapabilityCard(items: [
                    CapabilitySpec(
                        label: "实时车况",
                        detail: "电池、门锁、空调、胎压等只读字段",
                        available: capabilities.contains("status.read")
                    ),
                    CapabilitySpec(
                        label: "车辆定位",
                        detail: "经纬度至少一个可用时开放",
                        available: capabilities.contains("location.read")
                    ),
                    CapabilitySpec(
                        label: "扩展车况字段",
                        detail: "73 个 confirmed 字段（72 个原始键映射 + VIN 尾号）",
                        available: !status.telemetry.isEmpty
                    ),
                    CapabilitySpec(
                        label: "待确认原始字段",
                        detail: "46 个未确认字段仅展示原始值，语义与单位待验证",
                        available: status.telemetry.contains { $0.group.hasPrefix("pending") }
                    ),
                    CapabilitySpec(
                        label: "历史行程",
                        detail: "暂无历史行程接口；当前仅展示充电后、加油后统计",
                        available: false
                    ),
                    CapabilitySpec(
                        label: "驾驶行为评分",
                        detail: "缺少事件级数据，不生成评分",
                        available: false
                    ),
                    CapabilitySpec(
                        label: "智驾介入分析",
                        detail: "ADAS 数据需要额外协议验证",
                        available: false
                    ),
                ])
            }

            PageSection("历史报告") {
                EmptyPanel(
                    iconName: "chart.bar.fill",
                    title: "历史报告尚未接入",
                    message: "当前只展示本次云端快照与已采集统计。历史行程接口尚未接入，不生成周报、驾驶评分或智驾分析。"
                )
            }

            PageSection("待确认·车身与热管理", subtitle: "仅展示云端原始值；语义与单位待确认。") {
                DetailsCard(rows: TelemetryFormat.details(status, groups: "pendingBody"))
            }

            PageSection("待确认·充电与电池", subtitle: "仅展示云端原始值；不用于充电状态判断。") {
                DetailsCard(rows: TelemetryFormat.details(status, groups: "pendingCharging"))
            }

            PageSection("待确认·能耗与续航", subtitle: "仅展示云端原始值；不替代已确认的续航与能耗字段。") {
                DetailsCard(rows: TelemetryFormat.details(status, groups: "pendingEnergy"))
            }

            PageSection("待确认·系统", subtitle: "仅展示云端原始值；语义待确认。") {
                DetailsCard(rows: TelemetryFormat.details(status, groups: "pendingSystem"))
            }

            PageSection("待确认·安防", subtitle: "仅展示云端原始值；语义待确认。") {
                DetailsCard(rows: TelemetryFormat.details(status, groups: "pendingSecurity"))
            }
        }
    }
}

private struct KeyPage: View {
    let vehicle: VehicleSummary
    let status: VehicleStatus

    var body: some View {
        let locked = status.doors.locked
        return VStack(alignment: .leading, spacing: 18) {
            PageSection("车辆访问") {
                MetricGrid(metrics: [
                    MetricSpec("门锁", value: ModuleText.lock(locked), tone: ModuleText.lockTone(locked)),
                    MetricSpec(
                        "在线状态",
                        value: ModuleText.online(status.online),
                        tone: ModuleText.onlineTone(status.online)
                    ),
                    MetricSpec("数据更新时间", value: VehicleFormatting.relativeTime(status.updatedAt)),
                    MetricSpec("VIN 后六位", value: vehicle.vinSuffix),
                ])
            }

            PageSection("车辆档案") {
                DetailsCard(rows: [
                    DetailSpec("品牌", value: vehicle.brand),
                    DetailSpec("车系", value: vehicle.series ?? "未知"),
                    DetailSpec("配置", value: vehicle.trim ?? "未知"),
                    DetailSpec("年款", value: vehicle.modelYear.map { "\($0)" } ?? "未知"),
                    DetailSpec("动力类型", value: vehicle.powerType ?? "未知"),
                    DetailSpec("昵称", value: vehicle.nickname ?? "未设置"),
                    DetailSpec("账号角色", value: vehicle.role ?? "未知"),
                ])
            }

            PageSection("数字钥匙") {
                EmptyPanel(
                    iconName: "key.fill",
                    title: "数字钥匙尚未接入",
                    message: "当前云端协议 SDK 不包含 BLE / UWB 数字钥匙、临时分享和授权回收；钥匙卡与分享流程不会以模拟按钮出现。"
                )
                GatePanel(text: "门锁写操作、数字钥匙分享和靠近解锁保持关闭。")
            }
        }
    }
}

private struct SecurityPage: View {
    let status: VehicleStatus

    var body: some View {
        let location = status.location
        let latitude = location.lat
        let longitude = location.lng
        let hasCoordinates = latitude != nil && longitude != nil
        let coordinates: String
        if let latitude = latitude, let longitude = longitude {
            coordinates = String(format: "%.4f, %.4f", latitude, longitude)
        } else {
            coordinates = "未提供"
        }
        let locationSubtitle: String
        if let parking = location.parkingSpot {
            locationSubtitle = parking
        } else if let updatedAt = location.updatedAt {
            locationSubtitle = "更新于 \(VehicleFormatting.relativeTime(updatedAt))"
        } else {
            locationSubtitle = "只读位置"
        }
        let security = status.security
        let capabilities = Set(status.capabilities)

        return VStack(alignment: .leading, spacing: 18) {
            PageSection("车辆位置") {
                if hasCoordinates {
                    HStack(spacing: 12) {
                        Image(systemName: "location.fill")
                            .font(.system(size: 18, weight: .medium))
                            .foregroundStyle(Theme.accentBlue)
                            .frame(width: 38, height: 38)
                            .background(
                                Theme.accentBlue.opacity(0.12),
                                in: RoundedRectangle(cornerRadius: 12, style: .continuous)
                            )
                        VStack(alignment: .leading, spacing: 2) {
                            Text(location.address ?? "位置已上报")
                                .font(.system(size: 12.5, weight: .semibold))
                                .foregroundStyle(Theme.textPrimary)
                                .lineLimit(1)
                            Text(locationSubtitle)
                                .font(.system(size: 11))
                                .foregroundStyle(Theme.textMuted)
                        }
                        Spacer(minLength: 0)
                    }
                    .padding(13)
                    .background(
                        Theme.surface,
                        in: RoundedRectangle(cornerRadius: 18, style: .continuous)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .stroke(Theme.line, lineWidth: 1)
                    )

                    DetailsCard(rows: [
                        DetailSpec("坐标", value: coordinates),
                        DetailSpec("停车场", value: location.parkingSpot ?? "未知"),
                        DetailSpec(
                            "位置更新时间",
                            value: location.updatedAt.map { VehicleFormatting.relativeTime($0) } ?? "未提供"
                        ),
                    ])
                } else {
                    EmptyPanel(
                        iconName: "location.fill",
                        title: "暂无位置数据",
                        message: "当前快照没有返回经纬度。位置字段只在云端提供坐标时显示，不会用估算位置填充。"
                    )
                }
            }

            PageSection("安全状态") {
                MetricGrid(metrics: [
                    MetricSpec(
                        "哨兵模式",
                        value: ModuleText.bool(security.sentryOn, "开启", "关闭"),
                        tone: ModuleText.boolTone(security.sentryOn)
                    ),
                    MetricSpec(
                        "电子围栏",
                        value: ModuleText.bool(security.geofenceEnabled, "开启", "关闭"),
                        tone: ModuleText.boolTone(security.geofenceEnabled)
                    ),
                    MetricSpec(
                        "告警",
                        value: ModuleText.alarm(security.alarmActive),
                        tone: ModuleText.alarmTone(security.alarmActive)
                    ),
                    MetricSpec(
                        "在线状态",
                        value: ModuleText.online(status.online),
                        tone: ModuleText.onlineTone(status.online)
                    ),
                ])
                DetailsCard(rows: [
                    DetailSpec("哨兵灵敏度", value: security.sentrySensitivity.map { "\($0) 级" } ?? "未知"),
                    DetailSpec("围栏半径", value: security.geofenceRadiusM.map { "\($0) m" } ?? "未知"),
                    DetailSpec(
                        "车辆数据时间",
                        value: status.lastSeenAt.map { VehicleFormatting.relativeTime($0) } ?? "未提供"
                    ),
                    DetailSpec(
                        "最后上报时间",
                        value: status.reportedAt.map { VehicleFormatting.relativeTime($0) } ?? "未提供"
                    ),
                    DetailSpec("数据更新时间", value: VehicleFormatting.relativeTime(status.updatedAt)),
                ])
            }

            PageSection("接入进度") {
                CapabilityCard(items: [
                    CapabilitySpec(
                        label: "车辆定位",
                        detail: "由 status capability 控制显示",
                        available: capabilities.contains("location.read")
                    ),
                    CapabilitySpec(
                        label: "哨兵与围栏",
                        detail: "只读字段；当前快照未返回时显示未知",
                        available: security.sentryOn != nil || security.geofenceEnabled != nil
                    ),
                    CapabilitySpec(
                        label: "告警时间线",
                        detail: "历史事件接口尚未接入",
                        available: false
                    ),
                    CapabilitySpec(
                        label: "摄像头",
                        detail: "独立媒体通道，不纳入当前云端协议",
                        available: false
                    ),
                ])
            }

            PageSection("告警时间线") {
                EmptyPanel(
                    iconName: "shield.fill",
                    title: "告警时间线尚未接入",
                    message: "当前页面只展示现有安全字段；历史告警、哨兵事件和摄像头视频等待后续接口。"
                )
            }

            GatePanel(text: "哨兵模式、电子围栏和告警处理等写操作保持关闭；本页不提供假开关。")
        }
    }
}

private enum ModuleText {
    static func lock(_ value: Bool?) -> String {
        guard let value = value else { return "未知" }
        return value ? "已锁定" : "未锁定"
    }

    static func lockTone(_ value: Bool?) -> FeatureTone {
        guard let value = value else { return .muted }
        return value ? .accent : .warn
    }

    static func boolTone(_ value: Bool?) -> FeatureTone {
        guard let value = value else { return .muted }
        return value ? .accent : .normal
    }

    static func bool(_ value: Bool?, _ trueText: String, _ falseText: String) -> String {
        guard let value = value else { return "未知" }
        return value ? trueText : falseText
    }

    static func warningTone(_ value: Bool?) -> FeatureTone {
        guard let value = value else { return .muted }
        return value ? .warn : .accent
    }

    static func door(_ value: String?) -> String {
        guard let value = value else { return "未知" }
        switch value {
        case "closed":
            return "关闭"
        case "open":
            return "开启"
        default:
            return value
        }
    }

    static func trunk(_ value: String?) -> String {
        guard let value = value else { return "未知" }
        switch value {
        case "closed":
            return "已关"
        case "open":
            return "开启"
        default:
            return value
        }
    }

    static func trunkTone(_ value: String?) -> FeatureTone {
        switch value {
        case .some("closed"):
            return .accent
        case .some("open"):
            return .warn
        default:
            return .muted
        }
    }

    static func percent(_ value: Int?) -> String {
        value.map { "\($0)%" } ?? "未知"
    }

    static func number(_ value: Double?) -> String {
        value.map { VehicleFormatting.compactNumber($0) } ?? "--"
    }

    static func seatLevel(_ value: Int?) -> String {
        guard let value = value else { return "未知" }
        return value == 0 ? "关闭" : "\(value) 档"
    }

    static func tire(_ value: Double?, unit: String) -> String {
        guard let value = value else { return "--" }
        if unit == "kpa" {
            return VehicleFormatting.kpaToBar(value)
        }
        return VehicleFormatting.compactNumber(value)
    }

    static func tireTone(_ value: Double?) -> FeatureTone {
        value == nil ? .muted : .normal
    }

    static func kpa(_ value: Double?) -> String {
        guard let value = value else { return "未知" }
        return "\(VehicleFormatting.compactNumber(value)) kPa"
    }

    static func sunroof(_ value: Int?) -> String {
        value.map { $0 == 0 ? "关闭" : "\($0)%" } ?? "未知"
    }

    static func online(_ value: Bool?) -> String {
        guard let value = value else { return "未知" }
        return value ? "在线" : "离线"
    }

    static func onlineTone(_ value: Bool?) -> FeatureTone {
        guard let value = value else { return .muted }
        return value ? .accent : .warn
    }

    static func remaining(_ minutes: Int?) -> String {
        guard let minutes = minutes else { return "未知" }
        if minutes >= 60 {
            return "\(minutes / 60) 小时 \(minutes % 60) 分"
        }
        return "\(minutes) 分钟"
    }

    static func chargingSummary(_ charging: Bool?, plugged: Bool?) -> String {
        if charging == true { return "充电中" }
        if plugged == true { return "已插枪 · 未充电" }
        if plugged == false { return "未插枪" }
        if charging == false { return "未充电" }
        return "状态未知"
    }

    static func chargingTone(_ charging: Bool?, plugged: Bool?) -> FeatureTone {
        if charging == true { return .accent }
        if plugged == nil && charging == nil { return .muted }
        return .normal
    }

    static func alarm(_ value: Bool?) -> String {
        guard let value = value else { return "未知" }
        return value ? "告警中" : "无告警"
    }

    static func alarmTone(_ value: Bool?) -> FeatureTone {
        guard let value = value else { return .muted }
        return value ? .warn : .normal
    }
}

private enum TelemetryFormat {
    static func metrics(_ status: VehicleStatus, groups: String...) -> [MetricSpec] {
        status.telemetry
            .filter { groups.contains($0.group) }
            .map { field in
                let unit: String? = field.unit.isEmpty ? nil : field.unit
                let value = field.value ?? (field.unit.isEmpty ? "未知" : "--")
                return MetricSpec(
                    field.label,
                    value: value,
                    unit: unit,
                    tone: field.value == nil ? .muted : .normal
                )
            }
    }

    static func display(_ status: VehicleStatus, key: String) -> String? {
        guard let field = status.telemetry.first(where: { $0.key == key }) else {
            return nil
        }
        guard let value = field.value else {
            return field.unit.isEmpty ? "未知" : "--"
        }
        return field.unit.isEmpty ? value : "\(value) \(field.unit)"
    }

    static func details(_ status: VehicleStatus, groups: String...) -> [DetailSpec] {
        status.telemetry
            .filter { groups.contains($0.group) }
            .map { field in
                let value = field.value ?? (field.unit.isEmpty ? "未知" : "--")
                let display = field.unit.isEmpty ? value : "\(value) \(field.unit)"
                return DetailSpec(
                    field.label,
                    value: display,
                    tone: field.value == nil ? .muted : .normal
                )
            }
    }
}
