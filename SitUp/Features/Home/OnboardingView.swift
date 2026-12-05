import SwiftUI

struct OnboardingView: View {
    @EnvironmentObject private var model: SitViewModel

    var body: some View {
        VStack(spacing: 20) {
            Spacer(minLength: 12)

            Image(systemName: "figure.walk")
                .font(.system(size: 54, weight: .semibold))
                .foregroundStyle(Theme.accent)

            Text("久坐提醒")
                .font(.largeTitle.bold())

            Text("两个按钮，管理你的一天")
                .font(.subheadline)
                .foregroundStyle(.secondary)

            VStack(alignment: .leading, spacing: 16) {
                onboardingRow(
                    icon: "arrow.down.circle.fill",
                    title: "坐下打卡",
                    detail: "开始计时，默认 45 分钟后提醒你起身。"
                )
                onboardingRow(
                    icon: "figure.walk",
                    title: "起来打卡",
                    detail: "结束这次久坐，后续提醒会自动取消。"
                )
                onboardingRow(
                    icon: "bell.badge.fill",
                    title: "本地通知",
                    detail: "到点后即使锁屏或退出 App 也会提醒，完全离线。"
                )
            }
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 20, style: .continuous))

            Spacer()

            Button {
                model.dismissOnboarding()
            } label: {
                Text("开始使用")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
            }
            .buttonStyle(.borderedProminent)
            .tint(Theme.accent)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .padding(24)
        .background(Theme.background.ignoresSafeArea())
        .interactiveDismissDisabled()
    }

    private func onboardingRow(icon: String, title: String, detail: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(Theme.accent)
                .frame(width: 28, alignment: .center)
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.headline)
                Text(detail)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
    }
}
