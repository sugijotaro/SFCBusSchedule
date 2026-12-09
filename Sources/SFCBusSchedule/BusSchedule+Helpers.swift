import Foundation

// MARK: - 駅・乗り場

extension RouteCode {
    /// この路線がSFCと結ぶ駅。不明な路線は `nil`
    public var station: BusStation? {
        switch self {
        case .sho19, .sho23, .sho24, .sho25, .sho28: .shonandai
        case .tsuji34, .tsuji35: .tsujido
        case .unknown: nil
        }
    }
}

/// SFC構内のバス停
public enum SFCStop: String, Codable, Sendable, CaseIterable {
    /// 慶応大学（ロータリー）
    case rotary = "慶応大学"
    /// 慶応大学本館前
    case campus = "慶応大学本館前"
}

extension BusSchedule {
    /// この便がSFCと結ぶ駅。不明な路線は `nil`
    public var station: BusStation? {
        routeCode.station
    }

    /// SFC発の便が出発するSFC構内のバス停。SFC行きの便や構内以外から出る便は `nil`
    public var sfcBoardingStop: SFCStop? {
        guard sfcDirection == .fromSFC else { return nil }
        return SFCStop(rawValue: origin)
    }

    /// 途中停留所に停まらない直行便か
    public var isDirect: Bool {
        via == "直行"
    }

    /// 0時からの経過分（出発時刻の並べ替え用）
    var minutesSinceMidnight: Int {
        time * 60 + minute
    }
}

// MARK: - 並べ替え・絞り込み

extension Sequence where Element == BusSchedule {
    /// 出発時刻の早い順
    public func sortedByDeparture() -> [BusSchedule] {
        sorted { $0.minutesSinceMidnight < $1.minutesSinceMidnight }
    }

    /// `date` より後に出発する便を、出発時刻の早い順に返す
    public func upcoming(after date: Date = Date()) -> [BusSchedule] {
        filter { ($0.departureDate(basedOn: date) ?? .distantPast) > date }
            .sortedByDeparture()
    }
}

// MARK: - プレビュー・テスト用のサンプル

extension BusSchedule {
    /// 湘南台駅西口発 SFC行き（湘25）のサンプル
    public static let sample = BusSchedule(
        id: "sho250710",
        time: 7,
        minute: 10,
        scheduleType: .weekday,
        routeCode: .sho25,
        routeName: "湘25",
        name: "ツインライナー 急行・慶応大学行",
        origin: "湘南台駅西口",
        destination: "慶応中高等部前",
        via: "ツインライナー急行・南大山",
        sfcDirection: .toSFC,
        metadata: Metadata(stops: [
            Stop(name: "湘南台駅西口", cumulativeTime: 0, arrival: Arrival(time: 7, minute: 10)),
            Stop(name: "南大山", cumulativeTime: 5, arrival: Arrival(time: 7, minute: 15)),
            Stop(name: "慶応大学", cumulativeTime: 9, arrival: Arrival(time: 7, minute: 19)),
            Stop(name: "慶応大学本館前", cumulativeTime: 12, arrival: Arrival(time: 7, minute: 22)),
            Stop(name: "慶応中高等部前", cumulativeTime: 15, arrival: Arrival(time: 7, minute: 25)),
        ])
    )

    /// 慶応大学本館前発 辻堂駅北口行き（辻34）のサンプル
    public static let tsujidoSample = BusSchedule(
        id: "tsuji341010",
        time: 10,
        minute: 10,
        scheduleType: .weekday,
        routeCode: .tsuji34,
        routeName: "辻34",
        name: "辻堂駅北口行",
        origin: "慶応大学本館前",
        destination: "辻堂駅北口",
        via: "駒寄・大庭隧道",
        sfcDirection: .fromSFC,
        metadata: Metadata(stops: [
            Stop(name: "慶応大学本館前", cumulativeTime: 0, arrival: Arrival(time: 10, minute: 10)),
            Stop(name: "慶応大学", cumulativeTime: 1, arrival: Arrival(time: 10, minute: 11)),
            Stop(name: "駒寄", cumulativeTime: 9, arrival: Arrival(time: 10, minute: 19)),
            Stop(name: "大庭隧道", cumulativeTime: 17, arrival: Arrival(time: 10, minute: 27)),
            Stop(name: "辻堂駅北口", cumulativeTime: 26, arrival: Arrival(time: 10, minute: 36)),
        ])
    )
}
