import Foundation

enum AlarmRules {
    static func validTime(hour: Int, minute: Int) -> Bool {
        guard let h = Int32(exactly: hour), let m = Int32(exactly: minute) else { return false }
        return music_alarm_valid_time(h, m) == 1
    }
    static func normalizedDays(_ days: [Int]) -> [Int] {
        let bits = days.filter { (1...7).contains($0) }.reduce(UInt32(0)) {
            $0 | (UInt32(1) << ($1 - 1))
        }
        let mask = music_alarm_day_mask(bits)
        return (1...7).filter { mask & (UInt32(1) << ($0 - 1)) != 0 }
    }
}
