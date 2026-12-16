import SwiftUI

struct FeatureView: View {
    let tab: AppTab
    let feature: FeatureTab

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                HeaderCard(tab: tab, feature: feature)
                PlanCard(feature: feature)
                ReadOnlyNotice()
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 16)
        }
        .scrollIndicators(.hidden)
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

private struct PlanCard: View {
    let feature: FeatureTab

    private let shape = RoundedRectangle(cornerRadius: 18, style: .continuous)

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .center) {
                VStack(alignment: .leading, spacing: 2) {
                    EyebrowText(text: "ROADMAP")
                    Text("计划能力")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(Theme.textPrimary)
                }

                Spacer(minLength: 8)
                Text("尚未启用")
                    .font(.system(size: 10))
                    .foregroundStyle(Theme.textMuted)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .overlay(Capsule().stroke(Theme.lineStrong, lineWidth: 1))
            }

            ForEach(feature.items.indices, id: \.self) { index in
                if index > 0 {
                    Rectangle()
                        .fill(Theme.line)
                        .frame(height: 1)
                }

                HStack(alignment: .top, spacing: 10) {
                    Image(systemName: "circle.dashed")
                        .font(.system(size: 14, weight: .regular))
                        .foregroundStyle(Theme.textFaint)
                        .padding(.top, 2)

                    Text(feature.items[index])
                        .font(.system(size: 12))
                        .foregroundStyle(Theme.textMuted)
                        .lineSpacing(4)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(.vertical, 11)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 15)
        .background(Theme.surface, in: shape)
        .overlay(shape.stroke(Theme.line, lineWidth: 1))
    }
}
