import Foundation
import SwiftUI
import SitUpCore

struct HistoryView: View {
    @EnvironmentObject private var model: SitViewModel

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    todayCard
                    weekChart
                    recentList
                }
                .padding(16)
            }
            .background(Theme.background.ignoresSafeArea())
            .navigationTitle("记录")
        }
    }

    private var todayCard: some View {
        let now = Date()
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

    private var weekChart: some View {
        let summaries = model.weekSummaries
        let maxMinutes = max(summaries.map { $0.seatedDuration / 60 }.max() ?? 0, 1)
        return VStack(alignment: .leading, spacing: 14) {
            Text("近 7 天坐姿时长")
                .font(.headline)
            HStack(alignment: .bottom, spacing: 8) {
                ForEach(summaries) { summary in
                    VStack(spacing: 6) {
                        Text("\(Int(summary.seatedDuration / 60))")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                            .monospacedDigit()
                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                            .fill(Theme.accent.gradient)
                            .frame(height: max(4, CGFloat(summary.seatedDuration / 60 / maxMinutes) * 110))
                        Text(summary.day, format: .dateTime.weekday(.narrow))
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            .frame(height: 150, alignment: .bottom)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private var recentList: some View {
        let sessions = model.recentSessions
        let now = Date()
        return VStack(alignment: .leading, spacing: 12) {
            Text("最近记录")
                .font(.headline)
            if sessions.isEmpty {
                Text("还没有记录，去首页点「坐下打卡」开始吧。")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .padding(.vertical, 8)
            } else {
                VStack(spacing: 0) {
                    ForEach(Array(sessions.prefix(50))) { session in
                        sessionRow(session, now: now)
                        if session.id != sessions.prefix(50).last?.id {
                            Divider()
                        }
                    }
                }
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private func sessionRow(_ session: SeatSession, now: Date) -> some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 3) {
                Text(session.sitAt.formatted(date: .abbreviated, time: .shortened))
                    .font(.subheadline)
                HStack(spacing: 6) {
                    Text(session.standAt == nil ? "进行中" : "已起身")
                        .foregroundStyle(session.standAt == nil ? Theme.accent : Color.secondary)
                    Text("·")
                    Text(TimeFormat.clock(session.duration(at: now)))
                }
                .font(.caption)
                .foregroundStyle(.secondary)
            }
            Spacer()
            if let standAt = session.standAt {
                Text(standAt.formatted(date: .omitted, time: .shortened))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
            }
        }
        .padding(.vertical, 10)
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
