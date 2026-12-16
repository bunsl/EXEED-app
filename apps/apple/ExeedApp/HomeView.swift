import SwiftUI
import ExeedCore

struct HomeView: View {
    let status: VehicleStatus
    let onOpenControl: () -> Void

    private var windowValues: [Int?] {
        [
            status.windows.frontLeft,
            status.windows.frontRight,
            status.windows.rearLeft,
            status.windows.rearRight,
        ]
    }

    private var openWindowCount: Int {
        windowValues.compactMap { $0 }.filter { $0 > 0 }.count
    }

    private var windowsText: String {
        if windowValues.contains(where: { $0 == nil }) {
            return "车窗状态未知"
        }
        return openWindowCount == 0 ? "车窗全关" : "\(openWindowCount) 扇车窗未关"
    }

    private var trunkClosed: Bool? {
        switch status.doors.trunk {
        case "closed": return true
        case "open": return false
        default: return nil
        }
    }

    private var fuelText: String {
        status.battery.fuelPct.map { " · 油量 \($0)%" } ?? ""
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                SourcePill(status: status)

                HeroCard(
                    status: status,
                    windowsText: windowsText,
                    trunkClosed: trunkClosed,
                    fuelText: fuelText,
                    onOpenControl: onOpenControl
                )

                SummaryGrid(
                    status: status,
                    windowsText: windowsText,
                    trunkClosed: trunkClosed
                )

                LocationCard(status: status)
                ReadOnlyNotice()
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
        }
        .scrollIndicators(.hidden)
    }
}

private struct SourcePill: View {
    let status: VehicleStatus

    var body: some View {
        Text(status.sample ? "演示数据 · 云端只读接入见 v0.2" : "云端数据 · 只读")
            .font(.system(size: 10.5))
            .foregroundStyle(Theme.accent)
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            .background(Theme.accentSoft, in: Capsule())
            .overlay(Capsule().stroke(Theme.accent.opacity(0.24), lineWidth: 1))
    }
}

private struct HeroCard: View {
    let status: VehicleStatus
    let windowsText: String
    let trunkClosed: Bool?
    let fuelText: String
    let onOpenControl: () -> Void

    private var lockBackground: Color {
        switch status.doors.locked {
        case .some(true): return Theme.accent
        case .some(false): return Theme.warn
        case .none: return Theme.surfaceHigh
        }
    }

    private var lockTint: Color {
        switch status.doors.locked {
        case .some(true): return Theme.onAccent
        case .some(false): return Theme.onWarn
        case .none: return Theme.textMuted
        }
    }

    private var lockText: String {
        switch status.doors.locked {
        case .some(true): return "已上锁"
        case .some(false): return "未上锁"
        case .none: return "门锁未知"
        }
    }

    private var trunkText: String {
        switch trunkClosed {
        case .some(true): return "后备箱已关"
        case .some(false): return "后备箱开启"
        case .none: return "后备箱未知"
        }
    }

    private var climateSummary: String {
        var parts: [String] = []
        if let cabin = status.climate.cabinTempC {
            parts.append("车内 \(VehicleFormatting.compactNumber(cabin))°C")
        }
        if let outside = status.climate.outsideTempC {
            parts.append("车外 \(VehicleFormatting.compactNumber(outside))°C")
        }
        if let target = status.climate.targetTempC {
            parts.append("设定 \(VehicleFormatting.compactNumber(target))°C")
        }
        return parts.isEmpty ? "温控数据待接入" : parts.joined(separator: " · ")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .top) {
                MetricBlock(
                    label: "综合续航",
                    value: status.battery.rangeTotalKm.map { VehicleFormatting.number($0) } ?? "--",
                    unit: "km"
                )
                Spacer(minLength: 12)
                MetricBlock(
                    label: "动力电池",
                    value: status.battery.soc.map(String.init) ?? "--",
                    unit: "%",
                    alignment: .trailing
                )
            }

            ZStack {
                Image("CarSketch")
                    .resizable()
                    .scaledToFit()
                    .frame(maxWidth: .infinity)
                    .frame(height: 158)
                    .accessibilityLabel("车辆侧面线稿示意图")

                Circle()
                    .fill(lockBackground)
                    .frame(width: 42, height: 42)
                    .overlay(
                        Image(systemName: status.doors.locked == false ? "lock.open.fill" : "lock.fill")
                            .font(.system(size: 17, weight: .bold))
                            .foregroundStyle(lockTint)
                    )
                    .offset(y: 8)
                    .accessibilityLabel(lockText)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 166)

            HStack(spacing: 7) {
                StatusPill(
                    text: lockText,
                    isGood: status.doors.locked
                )
                StatusPill(
                    text: windowsText,
                    isGood: windowsText == "车窗状态未知" ? nil : windowsText == "车窗全关"
                )
                StatusPill(
                    text: trunkText,
                    isGood: trunkClosed
                )
            }

            Rectangle()
                .fill(Theme.line)
                .frame(height: 1)
                .padding(.top, 12)

            HStack(alignment: .center, spacing: 10) {
                Text(
                    "\(climateSummary)\(fuelText)"
                )
                .font(.system(size: 11))
                .foregroundStyle(Theme.textMuted)
                .fixedSize(horizontal: false, vertical: true)

                Spacer(minLength: 0)

                Button(action: onOpenControl) {
                    Text("控车面板 >")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(Theme.accent)
                }
                .buttonStyle(.plain)
            }
            .padding(.top, 10)
        }
        .padding(16)
        .background(Theme.heroGradient, in: Theme.cardShape)
        .overlay(Theme.cardShape.stroke(Theme.accent.opacity(0.25), lineWidth: 1))
    }

}

private struct MetricBlock: View {
    let label: String
    let value: String
    let unit: String
    var alignment: HorizontalAlignment = .leading

    var body: some View {
        VStack(alignment: alignment, spacing: 5) {
            EyebrowText(text: label)
            HStack(alignment: .bottom, spacing: 5) {
                Text(value)
                    .font(.system(size: 38, weight: .bold, design: .monospaced))
                    .foregroundStyle(Theme.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)

                Text(unit)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(Theme.textMuted)
                    .padding(.bottom, 5)
            }
        }
    }
}

private struct StatusPill: View {
    let text: String
    let isGood: Bool?

    private var foreground: Color {
        switch isGood {
        case .some(true): return Theme.accent
        case .some(false): return Theme.warn
        case .none: return Theme.textMuted
        }
    }

    private var background: Color {
        switch isGood {
        case .some(true): return Theme.accentSoft
        case .some(false): return Theme.warn.opacity(0.11)
        case .none: return Theme.surfaceHigh
        }
    }

    private var border: Color {
        switch isGood {
        case .some(true): return Theme.accent.opacity(0.25)
        case .some(false): return Theme.warn.opacity(0.28)
        case .none: return Theme.lineStrong
        }
    }

    var body: some View {
        Text(text)
            .font(.system(size: 11, weight: .medium))
            .foregroundStyle(foreground)
            .lineLimit(1)
            .minimumScaleFactor(0.8)
            .frame(maxWidth: .infinity)
            .padding(.horizontal, 4)
            .padding(.vertical, 8)
            .background(background, in: Capsule())
            .overlay(
                Capsule()
                    .stroke(border, lineWidth: 1)
            )
    }
}

private struct SummaryGrid: View {
    let status: VehicleStatus
    let windowsText: String
    let trunkClosed: Bool?

    private let columns = [
        GridItem(.flexible(), spacing: 10),
        GridItem(.flexible(), spacing: 10),
    ]

    private var chargingDetail: String {
        if status.charging.charging == true {
            return "充电中"
        }
        if status.charging.plugged == true {
            return "已插枪 · 未充电"
        }
        if status.charging.plugged == false {
            return "未插枪"
        }
        if status.charging.charging == false {
            return "未充电"
        }
        return "充电状态未知"
    }

    private var climateDetail: String {
        var parts: [String] = []
        if let target = status.climate.targetTempC {
            parts.append("设定 \(VehicleFormatting.compactNumber(target))°C")
        }
        switch status.climate.on {
        case .some(true):
            if let fan = status.climate.fanLevel {
                parts.append("风量 \(fan) 档")
            } else {
                parts.append("空调开启")
            }
        case .some(false):
            parts.append("空调关闭")
        case .none:
            break
        }
        return parts.isEmpty ? "空调状态未知" : parts.joined(separator: " · ")
    }

    private var pressureText: String {
        guard let frontLeft = status.tires.fl else {
            return "--"
        }
        if status.tires.unit == "kpa" {
            return "\(VehicleFormatting.kpaToBar(frontLeft)) bar"
        }
        return "\(VehicleFormatting.compactNumber(frontLeft)) \(status.tires.unit)"
    }

    private var tireDetail: String {
        switch status.tires.warning {
        case .some(true): return "胎压告警，请检查"
        case .some(false): return "四轮胎压正常"
        case .none: return "胎压状态未知"
        }
    }

    private var lockValue: String {
        switch status.doors.locked {
        case .some(true): return "已锁定"
        case .some(false): return "未锁定"
        case .none: return "状态未知"
        }
    }

    private var trunkDetail: String {
        switch trunkClosed {
        case .some(true): return "后备箱已关"
        case .some(false): return "后备箱开启"
        case .none: return "后备箱状态未知"
        }
    }

    var body: some View {
        LazyVGrid(columns: columns, spacing: 10) {
            StatTile(
                icon: "bolt.fill",
                label: "纯电续航",
                value: status.battery.rangeEvKm.map { VehicleFormatting.number($0) } ?? "--",
                unit: "km",
                detail: chargingDetail
            )
            StatTile(
                icon: "thermometer.medium",
                label: "车内温度",
                value: status.climate.cabinTempC.map { VehicleFormatting.compactNumber($0) } ?? "--",
                unit: "°C",
                detail: climateDetail
            )
            StatTile(
                icon: "car.fill",
                label: "四轮胎压",
                value: pressureText,
                unit: nil,
                detail: tireDetail
            )
            StatTile(
                icon: status.doors.locked == false ? "lock.open.fill" : "lock.fill",
                label: "门锁状态",
                value: lockValue,
                unit: nil,
                detail: "\(windowsText) · \(trunkDetail)"
            )
        }
    }
}

private struct StatTile: View {
    let icon: String
    let label: String
    let value: String
    let unit: String?
    let detail: String

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 8) {
                Image(systemName: icon)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Theme.accent)
                    .frame(width: 28, height: 28)
                    .background(Theme.accentSoft, in: RoundedRectangle(cornerRadius: 9, style: .continuous))

                Text(label)
                    .font(.system(size: 11.5))
                    .foregroundStyle(Theme.textMuted)
                    .lineLimit(1)
            }

            HStack(alignment: .bottom, spacing: 3) {
                Text(value)
                    .font(.system(size: 22, weight: .bold, design: .monospaced))
                    .foregroundStyle(Theme.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)

                if let unit {
                    Text(unit)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(Theme.textMuted)
                        .padding(.bottom, 3)
                }
            }
            .padding(.top, 12)

            Text(detail)
                .font(.system(size: 11))
                .foregroundStyle(Theme.textMuted)
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 5)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(13)
        .background(Theme.cardGradient, in: Theme.tileShape)
        .overlay(Theme.tileShape.stroke(Theme.line, lineWidth: 1))
    }
}

private struct LocationCard: View {
    let status: VehicleStatus

    private var address: String {
        if let address = status.location.address {
            return address
        }
        if status.location.lat != nil && status.location.lng != nil {
            return "位置已上报"
        }
        return "暂无位置数据"
    }

    private var detail: String {
        var parts: [String] = []
        if let spot = status.location.parkingSpot, !spot.isEmpty {
            parts.append(spot)
        }
        if let updatedAt = status.location.updatedAt {
            parts.append("更新于 \(VehicleFormatting.relativeTime(updatedAt))")
        }
        return parts.isEmpty ? "等待位置数据" : parts.joined(separator: " · ")
    }

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "mappin.and.ellipse")
                .font(.system(size: 18, weight: .medium))
                .foregroundStyle(Theme.accentBlue)
                .frame(width: 38, height: 38)
                .background(
                    Theme.accentBlue.opacity(0.12),
                    in: RoundedRectangle(cornerRadius: 12, style: .continuous)
                )

            VStack(alignment: .leading, spacing: 2) {
                EyebrowText(text: status.sample ? "示例位置" : "车辆位置")
                Text(address)
                    .font(.system(size: 12.5, weight: .semibold))
                    .foregroundStyle(Theme.textPrimary)
                    .lineLimit(1)
                Text(detail)
                    .font(.system(size: 11))
                    .foregroundStyle(Theme.textMuted)
                    .lineLimit(1)
            }

            Spacer(minLength: 0)
        }
        .padding(13)
        .background(Theme.surface, in: Theme.tileShape)
        .overlay(Theme.tileShape.stroke(Theme.line, lineWidth: 1))
    }
}
