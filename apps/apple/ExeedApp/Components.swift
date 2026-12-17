import SwiftUI
import ExeedCore

struct EyebrowText: View {
    let text: String

    var body: some View {
        Text(text.uppercased())
            .font(.system(size: 10, weight: .semibold))
            .tracking(1.1)
            .foregroundStyle(Theme.textMuted)
    }
}

struct PhaseChip: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.system(size: 9.5, weight: .medium, design: .monospaced))
            .foregroundStyle(Theme.accent)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(Theme.accentSoft, in: Capsule())
            .overlay(Capsule().stroke(Theme.accent.opacity(0.25), lineWidth: 1))
            .fixedSize()
    }
}

struct MiniTag: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.system(size: 9.5))
            .foregroundStyle(Theme.textMuted)
            .padding(.horizontal, 6)
            .padding(.vertical, 1)
            .overlay(Capsule().stroke(Theme.lineStrong, lineWidth: 1))
            .fixedSize()
    }
}

struct ReadOnlyNotice: View {
    private let shape = RoundedRectangle(cornerRadius: 14, style: .continuous)

    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: "info.circle")
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(Theme.accent)
                .padding(.top, 1)

            Text("当前阶段只开放只读车况；未确认字段显示为未知，写操作与未验证能力保持关闭。")
                .font(.system(size: 11))
                .foregroundStyle(Theme.textMuted)
                .lineSpacing(4)
                .fixedSize(horizontal: false, vertical: true)

            Spacer(minLength: 0)
        }
        .padding(12)
        .background(Theme.noticeBg, in: shape)
        .overlay(shape.stroke(Theme.accent.opacity(0.18), lineWidth: 1))
    }
}

struct SourcePill: View {
    let status: VehicleStatus

    var body: some View {
        Text(status.sample ? "演示数据 · 未连接云端" : "云端数据 · 只读")
            .font(.system(size: 10.5))
            .foregroundStyle(Theme.accent)
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            .background(Theme.accentSoft, in: Capsule())
            .overlay(Capsule().stroke(Theme.accent.opacity(0.24), lineWidth: 1))
    }
}

struct BrandMarkView: View {
    var body: some View {
        Text("E")
            .font(.system(size: 20, weight: .heavy, design: .monospaced))
            .foregroundStyle(Theme.accent)
            .frame(width: 38, height: 38)
            .background(Theme.surface, in: RoundedRectangle(cornerRadius: 13, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 13, style: .continuous)
                    .stroke(Theme.accent.opacity(0.32), lineWidth: 1)
            )
    }
}

struct TopBarView: View {
    let vehicle: VehicleSummary
    let status: VehicleStatus
    let onOpenSettings: () -> Void
    let onRefresh: (() -> Void)?

    private var onlineText: String {
        switch status.online {
        case .some(true):
            return "在线"
        case .some(false):
            return "离线"
        case .none:
            return "状态未知"
        }
    }

    private var subtitleText: String {
        guard let lastSeenAt = status.lastSeenAt else {
            return "\(onlineText) · 数据时间未知"
        }
        return "\(onlineText) · 车辆数据 \(VehicleFormatting.relativeTime(lastSeenAt))"
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 11) {
                BrandMarkView()

                VStack(alignment: .leading, spacing: 2) {
                    Text(vehicle.series ?? "EXEED 车辆")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(Theme.textPrimary)
                        .lineLimit(1)

                    HStack(spacing: 6) {
                        Circle()
                            .fill(status.online == true ? Theme.accent : Theme.textFaint)
                            .frame(width: 6, height: 6)

                        Text(subtitleText)
                            .font(.system(size: 11.5))
                            .foregroundStyle(Theme.textMuted)
                            .lineLimit(1)

                        if status.sample {
                            MiniTag(text: "演示")
                        }
                    }
                }

                Spacer(minLength: 0)

                if let onRefresh {
                    Button(action: onRefresh) {
                        Image(systemName: "arrow.clockwise")
                            .font(.system(size: 15, weight: .medium))
                            .foregroundStyle(Theme.textMuted)
                            .frame(width: 38, height: 38)
                            .background(Theme.surface, in: RoundedRectangle(cornerRadius: 13, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 13, style: .continuous)
                                    .stroke(Theme.line, lineWidth: 1)
                            )
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("刷新云端车况")
                }

                Button(action: onOpenSettings) {
                    Image(systemName: "gearshape.fill")
                        .font(.system(size: 16, weight: .medium))
                        .foregroundStyle(Theme.textMuted)
                        .frame(width: 38, height: 38)
                        .background(Theme.surface, in: RoundedRectangle(cornerRadius: 13, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 13, style: .continuous)
                                .stroke(Theme.line, lineWidth: 1)
                        )
                }
                .buttonStyle(.plain)
                .accessibilityLabel("打开凭据设置")
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)

            Rectangle()
                .fill(Theme.line)
                .frame(height: 1)
        }
        .background(Theme.background)
    }
}

struct BottomBarView: View {
    @Binding var selectedTab: AppTab

    var body: some View {
        VStack(spacing: 0) {
            Rectangle()
                .fill(Theme.line)
                .frame(height: 1)

            HStack(spacing: 2) {
                ForEach(AppTab.allCases) { tab in
                    Button {
                        selectedTab = tab
                    } label: {
                        VStack(spacing: 3) {
                            Image(systemName: tab.iconName)
                                .font(.system(size: 17, weight: .medium))
                            Text(tab.title)
                                .font(.system(size: 10, weight: selectedTab == tab ? .semibold : .regular))
                                .lineLimit(1)
                        }
                        .foregroundStyle(selectedTab == tab ? Theme.accent : Theme.textFaint)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 7)
                        .background(
                            selectedTab == tab ? Theme.accentSoft : Color.clear,
                            in: RoundedRectangle(cornerRadius: 16, style: .continuous)
                        )
                        .contentShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(4)
            .background(Theme.surface, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .stroke(Theme.lineStrong, lineWidth: 1)
            )
            .padding(.horizontal, 9)
            .padding(.vertical, 8)
        }
        .background(Theme.background)
    }
}
