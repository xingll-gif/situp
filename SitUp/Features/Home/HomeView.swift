import Foundation
import SwiftUI
import SitUpCore

struct HomeView: View {
    @EnvironmentObject private var model: SitViewModel

    var body: some View {
        NavigationStack {
            TimelineView(.periodic(from: .now, by: 1)) { context in
                content(now: context.date)
            }
            .navigationTitle("久坐提醒")
            .navigationBarTitleDisplayMode(.inline)
            .background(Theme.background.ignoresSafeArea())
        }
    }

    // MARK: - 内容

    private func content(now: Date) -> some View {
        let status = model.status(at: now)
        return ScrollView {
            VStack(spacing: 20) {
                header(now: now)
                dial(status: status, now: now)
                actionButton(status: status)
                if case .overdue = status {
                    overdueBanner(now: now)
                }
                if model.authorizationStatus == .denied {
                    permissionTip
                }
                todayCard(now: now)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 18)
        }
        .background(Theme.background.ignoresSafeArea())
    }

    private func header(now: Date) -> some View {
        HStack(alignment: .firstTextBaseline) {
            VStack(alignment: .leading, spacing: 3) {
                Text(now.formatted(.dateTime.month().day().weekday(.wide)))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Text(statusHeadline(now: now))
                    .font(.title3.weight(.semibold))
            }
            Spacer()
        }
    }

    private func statusHeadline(now: Date) -> String {
        switch model.status(at: now) {
        case .idle:
            return "当前空闲"
        case .sitting:
            return "久坐中"
        case .overdue:
            return "该起来了"
        }
    }

    private func dial(status: SitStatus, now: Date) -> some View {
        let progress: Double
        let mainText: String
        let caption: String

        switch status {
        case .idle:
            progress = 0
            mainText = TimeFormat.clock(model.settings.sitDuration)
            caption = "坐下后 \(model.settings.sitDurationMinutes) 分钟提醒你起身"
        case .sitting(let since, let due):
            let total = max(due.timeIntervalSince(since), 1)
            progress = min(max(now.timeIntervalSince(since) / total, 0), 1)
            mainText = TimeFormat.clock(due.timeIntervalSince(now))
            caption = "已坐 " + TimeFormat.clock(now.timeIntervalSince(since))
        case .overdue(let since, let due):
            progress = 1
            mainText = "+" + TimeFormat.clock(now.timeIntervalSince(due))
            caption = "超时了，已坐 " + TimeFormat.clock(now.timeIntervalSince(since))
        }

        let tint = status.isOverdue ? Theme.warn : Theme.accent
        return ZStack {
            Circle()
                .stroke(Color.primary.opacity(0.07), lineWidth: 20)
            Circle()
                .trim(from: 0, to: progress)
                .stroke(tint.gradient, style: StrokeStyle(lineWidth: 20, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .animation(.easeOut(duration: 0.35), value: progress)
            VStack(spacing: 6) {
                Text(mainText)
                    .font(.system(size: 44, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                Text(caption)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(width: 262, height: 262)
        .padding(.vertical, 4)
    }

    private func actionButton(status: SitStatus) -> some View {
        let idle = status == .idle
        return VStack(spacing: 10) {
            Button {
                if idle {
                    model.sitDown()
                } else {
                    model.standUp()
                }
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: idle ? "arrow.down.circle.fill" : "figure.walk")
                    Text(idle ? "坐下打卡" : "起来打卡")
                }
                .font(.title3.weight(.semibold))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 17)
            }
            .buttonStyle(.borderedProminent)
            .tint(idle ? Theme.accent : Theme.warn)
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .accessibilityHint(idle ? "开始一次久坐计时" : "结束本次久坐并取消提醒")

            Text(idle ? "坐下后开始计时" : "起身后提醒会自动取消")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    private func overdueBanner(now: Date) -> some View {
        let session = model.currentSession
        let overtime = session.map { now.timeIntervalSince($0.sitAt) - model.settings.sitDuration } ?? 0
        return HStack(spacing: 10) {
            Image(systemName: "exclamationmark.triangle.fill")
            Text("已超时 " + TimeFormat.clock(overtime))
                .font(.subheadline.weight(.medium))
            Spacer()
            Text("起来打卡")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
        }
        .foregroundStyle(Theme.warn)
        .padding(14)
        .background(Theme.warn.opacity(0.10), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private var permissionTip: some View {
        Button {
            AppLinks.openSystemSettings()
        } label: {
            HStack(spacing: 10) {
                Image(systemName: "bell.slash.fill")
                VStack(alignment: .leading, spacing: 2) {
                    Text("通知权限未开启")
                        .font(.subheadline.weight(.semibold))
                    Text("到点将无法提醒你，点此去系统设置开启。")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .foregroundStyle(.primary)
            .padding(14)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private func todayCard(now: Date) -> some View {
        let summary = StatsCalculator().summary(for: now, sessions: model.state.sessions, now: now)
        return VStack(alignment: .leading, spacing: 12) {
            Text("今天")
                .font(.headline)
            HStack(spacing: 0) {
                metric("坐姿时长", TimeFormat.minutes(summary.seatedDuration))
                metricDivider
                metric("起身次数", "\(summary.standCount) 次")
                metricDivider
                metric("最长一次", TimeFormat.minutes(summary.longestSession))
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private func metric(_ title: String, _ value: String) -> some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.subheadline.weight(.semibold))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }

    private var metricDivider: some View {
        Rectangle()
            .fill(Color.primary.opacity(0.08))
            .frame(width: 1, height: 30)
    }
}

private extension SitStatus {
    var isOverdue: Bool {
        if case .overdue = self { return true }
        return false
    }
}
