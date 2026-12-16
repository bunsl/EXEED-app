import ExeedCore
import SwiftUI

struct SessionSheet: View {
    let store: TokenStore
    @Binding var savedToken: String?

    @Environment(\.dismiss) private var dismiss
    @State private var input = ""
    @State private var revealToken = false
    @State private var message: String?
    @State private var isError = false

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
                    Text("连接与凭据")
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

            Text("token 只保存在本机系统 Keychain 中，用于后续接入 EXEED 云端只读接口。当前首页仍是演示数据，不会因为保存 token 而发起网络请求。")
                .font(.system(size: 12))
                .foregroundStyle(Theme.textMuted)
                .fixedSize(horizontal: false, vertical: true)

            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    statusCard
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

                    Text("只读阶段不会展示或记录完整 token。明文仅用于本地校验与后续换取 sdk_token；网络请求尚未启用。")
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
        .preferredColorScheme(.dark)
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
