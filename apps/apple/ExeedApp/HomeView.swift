import SwiftUI
import ExeedCore

struct HomeView: View {
    let status: VehicleStatus
    let onOpenControl: () -> Void

    private var openWindowCount: Int {
        [
            status.windows.frontLeft,
            status.windows.frontRight,
            status.windows.rearLeft,
            status.windows.rearRight,
        ].filter { $0 > 0 }.count
    }

    private var windowsText: String {
        openWindowCount == 0 ? "车窗全关" : "\(openWindowCount) 扇车窗未关"
    }

    private var trunkClosed: Bool {
        status.doors.trunk == "closed"
    }

    private var fuelText: String {
        status.battery.fuelPct.map { " · 油量 \($0)%" } ?? ""
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                SourcePill()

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
    var body: some View {
        Text("演示数据 · 云端只读接入见 v0.2")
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
    let trunkClosed: Bool
    let fuelText: String
    let onOpenControl: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .top) {
                MetricBlock(
                    label: "CLTC 综合续航",
                    value: VehicleFormatting.number(status.battery.rangeTotalKm),
                    unit: "km"
                )
                Spacer(minLength: 12)
                MetricBlock(
                    label: "动力电池",
                    value: String(status.battery.soc),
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
                    .fill(status.doors.locked ? Theme.accent : Theme.warn)
                    .frame(width: 42, height: 42)
                    .overlay(
                        Image(systemName: status.doors.locked ? "lock.fill" : "lock.open.fill")
                            .font(.system(size: 17, weight: .bold))
                            .foregroundStyle(status.doors.locked ? Theme.onAccent : Color(hex: 0x2B1900))
                    )
                    .offset(y: 8)
                    .accessibilityLabel(status.doors.locked ? "车辆已锁定" : "车辆未锁定")
            }
            .frame(maxWidth: .infinity)
            .frame(height: 166)

            HStack(spacing: 7) {
                StatusPill(
                    text: status.doors.locked ? "已上锁" : "未上锁",
                    isGood: status.doors.locked
                )
                StatusPill(text: windowsText, isGood: openWindowCount == 0)
                StatusPill(
                    text: trunkClosed ? "后备箱已关" : "后备箱开启",
                    isGood: trunkClosed
                )
            }

            Rectangle()
                .fill(Theme.line)
                .frame(height: 1)
                .padding(.top, 12)

            HStack(alignment: .center, spacing: 10) {
                Text(
                    "车内 \(VehicleFormatting.compactNumber(status.climate.cabinTempC))°C · " +
                    "车外 \(VehicleFormatting.compactNumber(status.climate.outsideTempC))°C\(fuelText)"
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

    private var openWindowCount: Int {
        [
            status.windows.frontLeft,
            status.windows.frontRight,
            status.windows.rearLeft,
            status.windows.rearRight,
        ].filter { $0 > 0 }.count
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
    let isGood: Bool

    var body: some View {
        Text(text)
            .font(.system(size: 11, weight: .medium))
            .foregroundStyle(isGood ? Theme.accent : Theme.warn)
            .lineLimit(1)
            .minimumScaleFactor(0.8)
            .frame(maxWidth: .infinity)
            .padding(.horizontal, 4)
            .padding(.vertical, 8)
            .background(isGood ? Theme.accentSoft : Theme.warn.opacity(0.11), in: Capsule())
            .overlay(
                Capsule()
                    .stroke(
                        isGood ? Theme.accent.opacity(0.25) : Theme.warn.opacity(0.28),
                        lineWidth: 1
                    )
            )
    }
}

private struct SummaryGrid: View {
    let status: VehicleStatus
    let windowsText: String
    let trunkClosed: Bool

    private let columns = [
        GridItem(.flexible(), spacing: 10),
        GridItem(.flexible(), spacing: 10),
    ]

    private var chargingDetail: String {
        if status.charging.charging {
            return "充电中"
        }
        return status.charging.plugged ? "已插枪 · 未充电" : "未插枪"
    }

    private var climateDetail: String {
        let setting = status.climate.on ? "风量 \(status.climate.fanLevel) 档" : "空调关闭"
        return "设定 \(VehicleFormatting.compactNumber(status.climate.targetTempC))°C · \(setting)"
    }

    private var pressureText: String {
        if status.tires.unit == "kpa" {
            return "\(VehicleFormatting.kpaToBar(status.tires.fl)) bar"
        }
        return "\(VehicleFormatting.compactNumber(status.tires.fl)) \(status.tires.unit)"
    }

    var body: some View {
        LazyVGrid(columns: columns, spacing: 10) {
            StatTile(
                icon: "bolt.fill",
                label: "纯电续航",
                value: VehicleFormatting.number(status.battery.rangeEvKm),
                unit: "km",
                detail: chargingDetail
            )
            StatTile(
                icon: "thermometer.medium",
                label: "车内温度",
                value: VehicleFormatting.compactNumber(status.climate.cabinTempC),
                unit: "°C",
                detail: climateDetail
            )
            StatTile(
                icon: "car.fill",
                label: "四轮胎压",
                value: pressureText,
                unit: nil,
                detail: status.tires.warning ? "胎压告警，请检查" : "四轮胎压正常"
            )
            StatTile(
                icon: status.doors.locked ? "lock.fill" : "lock.open.fill",
                label: "门锁状态",
                value: status.doors.locked ? "已锁定" : "未锁定",
                unit: nil,
                detail: "\(windowsText) · \(trunkClosed ? "后备箱已关" : "后备箱开启")"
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
                EyebrowText(text: "示例位置")
                Text(status.location.address)
                    .font(.system(size: 12.5, weight: .semibold))
                    .foregroundStyle(Theme.textPrimary)
                    .lineLimit(1)
                Text("\(status.location.parkingSpot) · 更新于 \(VehicleFormatting.relativeTime(status.location.updatedAt))")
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
