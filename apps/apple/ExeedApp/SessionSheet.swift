import ExeedCore
import SwiftUI

struct SessionSheet: View {
    let store: TokenStore
    @Binding var savedToken: String?
    let mode: DataSourceMode
    let protocolConfigured: Bool
    let autoRefresh: Bool
    let themeMode: AppThemeMode
    let onSelectMode: (DataSourceMode) -> Void
    let onToggleAutoRefresh: (Bool) -> Void
    let onSelectTheme: (AppThemeMode) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var input = ""
    @State private var revealToken = false
    @State private var message: String?
    @State private var isError = false

    private var cloudAvailable: Bool {
        savedToken != nil && protocolConfigured
    }

    private var savedStatusText: String {
        guard let token = savedToken else {
            return "需要导入后才能连接云端"
        }
        if let expiry = TokenTools.jwtExpiryEpochSeconds(token) {
            return "token 到期时间约 \(VehicleFormatting.formatEpochSeconds(expiry))"
        }
        return "已保存 token，到期时间未识别"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("CREDENTIALS")
                        .font(.system(size: 10, weight: .semibold))
                        .tracking(1.1)
                        .foregroundStyle(Theme.textMuted)
                    Text("连接与外观")
                        .font(.system(size: 22, weight: .bold))
                        .foregroundStyle(Theme.textPrimary)
                }
                Spacer(minLength: 0)
                Button {
                    dismiss()
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(Theme.textMuted)
                        .frame(width: 38, height: 38)
                        .background(Theme.surface, in: RoundedRectangle(cornerRadius: 13, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 13, style: .continuous)
                                .stroke(Theme.line, lineWidth: 1)
                        )
                }
                .buttonStyle(.plain)
                .accessibilityLabel("关闭")
            }

            Text("eApp token 只保存在本机系统 Keychain 中。保存后可在下方选择演示数据或云端只读；云端模式只读取车况，不启用写操作。")
                .font(.system(size: 12))
                .foregroundStyle(Theme.textMuted)
                .fixedSize(horizontal: false, vertical: true)

            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    statusCard
                    dataSourceCard
                    appearanceCard
                    refreshCard
                    tokenField

                    if let message {
                        Text(message)
                            .font(.system(size: 11.5))
                            .foregroundStyle(isError ? Theme.warn : Theme.accent)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    HStack(spacing: 10) {
                        Button {
                            saveToken()
                        } label: {
                            Text("安全保存")
                                .font(.system(size: 12.5, weight: .semibold))
                                .foregroundStyle(Theme.onAccent)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 13)
                                .background(Theme.accent, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        }
                        .buttonStyle(.plain)

                        Button {
                            dismiss()
                        } label: {
                            Text("关闭")
                                .font(.system(size: 12.5, weight: .semibold))
                                .foregroundStyle(Theme.textPrimary)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 13)
                                .background(Theme.surface, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                                        .stroke(Theme.lineStrong, lineWidth: 1)
                                )
                        }
                        .buttonStyle(.plain)
                    }

                    Text("只读阶段不会展示或记录完整 token。明文仅用于本地校验与换取 sdk_token；未配置协议参数时不会发起云端请求。")
                        .font(.system(size: 10.5))
                        .foregroundStyle(Theme.textFaint)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(.bottom, 8)
            }
            .scrollDismissesKeyboard(.interactively)
        }
        .padding(.horizontal, 18)
        .padding(.top, 18)
        .padding(.bottom, 12)
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
        .presentationBackground(Theme.surfaceLow)
        .preferredColorScheme(Theme.isDark ? .dark : .light)
    }

    private var statusCard: some View {
        HStack(spacing: 10) {
            Image(systemName: "lock.fill")
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(Theme.accent)
                .frame(width: 34, height: 34)
                .background(Theme.accentSoft, in: RoundedRectangle(cornerRadius: 11, style: .continuous))

            VStack(alignment: .leading, spacing: 2) {
                Text(savedToken == nil ? "尚未保存 eApp token" : "已保存到系统 Keychain")
                    .font(.system(size: 12.5, weight: .semibold))
                    .foregroundStyle(Theme.textPrimary)
                Text(savedStatusText)
                    .font(.system(size: 11))
                    .foregroundStyle(Theme.textMuted)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 0)

            if savedToken != nil {
                Button {
                    clearToken()
                } label: {
                    Text("清除")
                        .font(.system(size: 11.5, weight: .medium))
                        .foregroundStyle(Theme.warn)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 6)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(13)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(Theme.line, lineWidth: 1)
        )
    }

    private var dataSourceCard: some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack {
                Text("数据源")
                    .font(.system(size: 12.5, weight: .semibold))
                    .foregroundStyle(Theme.textPrimary)
                Spacer(minLength: 0)
                Text(protocolConfigured ? "协议参数已配置" : "协议参数未配置")
                    .font(.system(size: 10.5))
                    .foregroundStyle(protocolConfigured ? Theme.accent : Theme.warn)
            }

            HStack(spacing: 8) {
                choiceButton(title: "演示数据", selected: mode == .demo, enabled: true) {
                    onSelectMode(.demo)
                    message = "已切换到演示数据"
                    isError = false
                }
                choiceButton(title: "云端只读", selected: mode == .cloud, enabled: cloudAvailable) {
                    guard cloudAvailable else { return }
                    onSelectMode(.cloud)
                    message = "正在切换到云端只读数据"
                    isError = false
                }
            }

            Text(dataSourceHint)
                .font(.system(size: 10.5))
                .foregroundStyle(Theme.textMuted)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(13)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(Theme.line, lineWidth: 1)
        )
    }

    private var dataSourceHint: String {
        if !protocolConfigured {
            return "云端只读需要 app 级协议参数；当前构建未配置。"
        }
        if savedToken == nil {
            return "保存有效 eApp token 后即可切换到云端只读。"
        }
        return "云端只读只读取车况；写操作保持关闭。"
    }

    private var appearanceCard: some View {
        VStack(alignment: .leading, spacing: 9) {
            Text("外观")
                .font(.system(size: 12.5, weight: .semibold))
                .foregroundStyle(Theme.textPrimary)

            HStack(spacing: 8) {
                ForEach(AppThemeMode.allCases, id: \.rawValue) { candidate in
                    choiceButton(
                        title: candidate.label,
                        selected: themeMode == candidate,
                        enabled: true
                    ) {
                        onSelectTheme(candidate)
                    }
                }
            }

            Text("自动模式白天 06:00–18:00 使用浅色，其余时间使用深色；强调色随电量在青、蓝、琥珀之间切换。")
                .font(.system(size: 10.5))
                .foregroundStyle(Theme.textMuted)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(13)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(Theme.line, lineWidth: 1)
        )
    }

    private var refreshCard: some View {
        HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                Text("自动刷新")
                    .font(.system(size: 12.5, weight: .semibold))
                    .foregroundStyle(Theme.textPrimary)
                Text("云端只读模式下每 60 秒刷新一次")
                    .font(.system(size: 10.5))
                    .foregroundStyle(Theme.textMuted)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
            Toggle(
                "",
                isOn: Binding(
                    get: { autoRefresh },
                    set: { onToggleAutoRefresh($0) }
                )
            )
            .labelsHidden()
            .tint(Theme.accent)
        }
        .padding(.horizontal, 13)
        .padding(.vertical, 10)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(Theme.line, lineWidth: 1)
        )
    }

    private func choiceButton(
        title: String,
        selected: Bool,
        enabled: Bool,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 11.5, weight: selected ? .semibold : .medium))
                .foregroundStyle(
                    !enabled ? Theme.textFaint : (selected ? Theme.accent : Theme.textPrimary)
                )
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
                .background(
                    selected ? Theme.accentSoft : Theme.surface,
                    in: RoundedRectangle(cornerRadius: 12, style: .continuous)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(
                            selected ? Theme.accent.opacity(0.55) : Theme.lineStrong,
                            lineWidth: 1
                        )
                )
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
    }

    private var tokenField: some View {
        HStack(alignment: .top, spacing: 0) {
            Group {
                if revealToken {
                    TextField("粘贴 eApp token（eyJ...）", text: $input, axis: .vertical)
                } else {
                    SecureField("粘贴 eApp token（eyJ...）", text: $input)
                }
            }
            .font(.system(size: 12, design: .monospaced))
            .foregroundStyle(Theme.textPrimary)
            .textInputAutocapitalization(.never)
            .autocorrectionDisabled()
            .lineLimit(3...5)
            .padding(.horizontal, 12)
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity, minHeight: 92, alignment: .topLeading)

            Button {
                revealToken.toggle()
            } label: {
                Image(systemName: revealToken ? "eye.slash" : "eye")
                    .font(.system(size: 16))
                    .foregroundStyle(Theme.textMuted)
                    .frame(width: 38, height: 38)
            }
            .buttonStyle(.plain)
            .padding(.top, 2)
            .padding(.trailing, 2)
            .accessibilityLabel(revealToken ? "隐藏 token" : "显示 token")
        }
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(Theme.lineStrong, lineWidth: 1)
        )
    }

    private func saveToken() {
        let normalized = TokenTools.normalizeToken(input)
        guard !normalized.isEmpty else {
            message = "请先粘贴 eApp token"
            isError = true
            return
        }
        let parts = normalized.split(separator: ".", omittingEmptySubsequences: false)
        guard parts.count >= 3, let expiry = TokenTools.jwtExpiryEpochSeconds(normalized) else {
            message = "未识别到完整 JWT 或 exp，请检查 token"
            isError = true
            return
        }
        guard expiry > Int(Date().timeIntervalSince1970) else {
            message = "token 已过期，请重新从星途 App 获取"
            isError = true
            return
        }

        do {
            try store.saveToken(normalized)
            savedToken = normalized
            input = ""
            revealToken = false
            message = "已保存到系统 Keychain"
            isError = false
        } catch {
            message = "保存失败，请稍后重试"
            isError = true
        }
    }

    private func clearToken() {
        do {
            try store.clearToken()
            savedToken = nil
            message = "已清除本机保存的 token"
            isError = false
        } catch {
            message = "清除失败，请稍后重试"
            isError = true
        }
    }
}
