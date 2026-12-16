import SwiftUI

struct CloudStateView: View {
    let isLoading: Bool
    let message: String?
    let onRetry: () -> Void
    let onOpenSettings: () -> Void
    let onUseDemo: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            BrandMarkView()
            Spacer().frame(height: 18)
            Text(isLoading ? "正在读取云端车况" : "云端只读数据未加载")
                .font(.system(size: 20, weight: .bold))
                .foregroundStyle(Theme.textPrimary)
                .multilineTextAlignment(.center)
            Spacer().frame(height: 8)
            Text(isLoading ? "正在获取车辆列表与最新状态…" : (message ?? "请稍后重试"))
                .font(.system(size: 12.5))
                .foregroundStyle(Theme.textMuted)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)

            Spacer().frame(height: 22)

            if isLoading {
                ProgressView()
                    .tint(Theme.accent)
            } else {
                stateButton(title: "重试", primary: true, action: onRetry)
                Spacer().frame(height: 10)
                stateButton(title: "打开凭据设置", primary: false, action: onOpenSettings)
                Spacer().frame(height: 10)
                stateButton(title: "使用演示数据", primary: false, action: onUseDemo)
            }
        }
        .padding(.horizontal, 28)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Theme.background.ignoresSafeArea())
    }

    private func stateButton(
        title: String,
        primary: Bool,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 12.5, weight: .semibold))
                .foregroundStyle(primary ? Theme.onAccent : Theme.textPrimary)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 13)
                .background(
                    primary ? Theme.accent : Theme.surface,
                    in: RoundedRectangle(cornerRadius: 14, style: .continuous)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .stroke(primary ? Color.clear : Theme.lineStrong, lineWidth: 1)
                )
        }
        .buttonStyle(.plain)
    }
}
