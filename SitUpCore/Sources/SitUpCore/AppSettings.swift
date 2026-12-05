import Foundation

/// 全部设置项；任何来源（默认值、解码、UI 输入）都会先收敛到合法范围。
public struct AppSettings: Codable, Equatable, Sendable {
    public static let sitDurationRange: ClosedRange<Int> = 15...180
    public static let nagIntervalRange: ClosedRange<Int> = 1...60
    public static let maxNagsRange: ClosedRange<Int> = 0...10
    public static let quietHourRange: ClosedRange<Int> = 0...23

    public var sitDurationMinutes: Int
    public var nagIntervalMinutes: Int
    public var maxNags: Int
    public var soundEnabled: Bool
    public var quietHoursEnabled: Bool
    public var quietStartHour: Int
    public var quietEndHour: Int

    public init(
        sitDurationMinutes: Int = 45,
        nagIntervalMinutes: Int = 5,
        maxNags: Int = 3,
        soundEnabled: Bool = true,
        quietHoursEnabled: Bool = false,
        quietStartHour: Int = 22,
        quietEndHour: Int = 8
    ) {
        self.sitDurationMinutes = Self.clamp(sitDurationMinutes, Self.sitDurationRange)
        self.nagIntervalMinutes = Self.clamp(nagIntervalMinutes, Self.nagIntervalRange)
        self.maxNags = Self.clamp(maxNags, Self.maxNagsRange)
        self.soundEnabled = soundEnabled
        self.quietHoursEnabled = quietHoursEnabled
        self.quietStartHour = Self.clamp(quietStartHour, Self.quietHourRange)
        self.quietEndHour = Self.clamp(quietEndHour, Self.quietHourRange)
    }

    public static let `default` = AppSettings()

    public var sitDuration: TimeInterval { TimeInterval(sitDurationMinutes * 60) }
    public var nagInterval: TimeInterval { TimeInterval(nagIntervalMinutes * 60) }

    public func clamped() -> AppSettings {
        AppSettings(
            sitDurationMinutes: sitDurationMinutes,
            nagIntervalMinutes: nagIntervalMinutes,
            maxNags: maxNags,
            soundEnabled: soundEnabled,
            quietHoursEnabled: quietHoursEnabled,
            quietStartHour: quietStartHour,
            quietEndHour: quietEndHour
        )
    }

    static func clamp(_ value: Int, _ range: ClosedRange<Int>) -> Int {
        min(max(value, range.lowerBound), range.upperBound)
    }

    enum CodingKeys: String, CodingKey {
        case sitDurationMinutes
        case nagIntervalMinutes
        case maxNags
        case soundEnabled
        case quietHoursEnabled
        case quietStartHour
        case quietEndHour
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let duration = try container.decodeIfPresent(Int.self, forKey: .sitDurationMinutes) ?? 45
        let nagInterval = try container.decodeIfPresent(Int.self, forKey: .nagIntervalMinutes) ?? 5
        let maxNags = try container.decodeIfPresent(Int.self, forKey: .maxNags) ?? 3
        let sound = try container.decodeIfPresent(Bool.self, forKey: .soundEnabled) ?? true
        let quietEnabled = try container.decodeIfPresent(Bool.self, forKey: .quietHoursEnabled) ?? false
        let quietStart = try container.decodeIfPresent(Int.self, forKey: .quietStartHour) ?? 22
        let quietEnd = try container.decodeIfPresent(Int.self, forKey: .quietEndHour) ?? 8
        self.init(
            sitDurationMinutes: duration,
            nagIntervalMinutes: nagInterval,
            maxNags: maxNags,
            soundEnabled: sound,
            quietHoursEnabled: quietEnabled,
            quietStartHour: quietStart,
            quietEndHour: quietEnd
        )
    }
}
