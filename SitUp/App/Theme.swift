import Foundation
import SwiftUI

enum Theme {
    static let accent = Color(red: 0.05, green: 0.45, blue: 0.42)
    static let warn = Color(red: 0.85, green: 0.30, blue: 0.16)
    static let background = Color(uiColor: .systemGroupedBackground)
    static let card = Color(uiColor: .secondarySystemGroupedBackground)
}

enum TimeFormat {
    /// 秒级时钟：mm:ss 或 h:mm:ss。
    static func clock(_ interval: TimeInterval) -> String {
        let total = Int(max(0, interval).rounded())
        let hours = total / 3600
        let minutes = (total % 3600) / 60
        let seconds = total % 60
        if hours > 0 {
            return String(format: "%d:%02d:%02d", hours, minutes, seconds)
        }
        return String(format: "%02d:%02d", minutes, seconds)
    }

    /// 人类可读时长：x 分钟 / x 小时 y 分钟。
    static func minutes(_ interval: TimeInterval) -> String {
        let total = Int(max(0, interval) / 60)
        if total < 60 {
            return "\(total) 分钟"
        }
        return "\(total / 60) 小时 \(total % 60) 分钟"
    }
}
