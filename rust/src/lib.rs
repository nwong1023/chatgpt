//! Platform-independent alarm calculations. Weekdays use Sunday = 1 through Saturday = 7.

pub fn valid_time(hour: u8, minute: u8) -> bool {
    hour < 24 && minute < 60
}

/// C ABI used by the iOS application. Returns 1 for a valid wall-clock time.
#[no_mangle]
pub extern "C" fn music_alarm_valid_time(hour: i32, minute: i32) -> i32 {
    if (0..24).contains(&hour) && (0..60).contains(&minute)
        && valid_time(hour as u8, minute as u8) { 1 } else { 0 }
}

/// Returns a seven-bit mask, with Sunday in bit zero.
#[no_mangle]
pub extern "C" fn music_alarm_day_mask(days: u32) -> u32 {
    days & 0x7f
}

pub fn normalized_days(days: &[u8]) -> Vec<u8> {
    let mut result: Vec<u8> = days.iter().copied().filter(|d| (1..=7).contains(d)).collect();
    result.sort_unstable();
    result.dedup();
    result
}

/// Minutes until the next matching wall-clock time. The caller resolves time zones and DST.
pub fn minutes_until_next(
    current_day: u8, current_minute: u16, hour: u8, minute: u8, days: &[u8],
) -> Option<u32> {
    if !(1..=7).contains(&current_day) || current_minute >= 1440 || !valid_time(hour, minute) {
        return None;
    }
    let days = normalized_days(days);
    let target = u32::from(hour) * 60 + u32::from(minute);
    for offset in 0..=7u32 {
        let day = ((u32::from(current_day) - 1 + offset) % 7 + 1) as u8;
        if !days.is_empty() && !days.contains(&day) { continue; }
        let absolute = offset * 1440 + target;
        if absolute > u32::from(current_minute) {
            return Some(absolute - u32::from(current_minute));
        }
    }
    None
}

#[cfg(test)]
mod tests {
    use super::*;
    #[test]
    fn validates_and_normalizes() {
        assert!(valid_time(23, 59));
        assert!(!valid_time(24, 0));
        assert_eq!(normalized_days(&[7, 2, 2, 0, 8]), vec![2, 7]);
        assert_eq!(music_alarm_valid_time(23, 59), 1);
        assert_eq!(music_alarm_valid_time(-1, 0), 0);
        assert_eq!(music_alarm_day_mask(0xff), 0x7f);
    }
    #[test]
    fn next_occurrence() {
        assert_eq!(minutes_until_next(2, 420, 7, 30, &[]), Some(30));
        assert_eq!(minutes_until_next(2, 420, 7, 0, &[2]), Some(10080));
        assert_eq!(minutes_until_next(7, 1430, 0, 0, &[1]), Some(10));
        assert_eq!(minutes_until_next(0, 0, 7, 0, &[]), None);
    }
    #[test]
    fn weekly_occurrences_are_in_the_future_and_match_the_day() {
        for current_day in 1..=7 {
            for selected_day in 1..=7 {
                for current_minute in [0, 420, 1439] {
                    for target_minute in [0u16, 420, 1439] {
                        let delay = minutes_until_next(
                            current_day, current_minute, (target_minute / 60) as u8,
                            (target_minute % 60) as u8, &[selected_day],
                        ).unwrap();
                        assert!((1..=10080).contains(&delay));
                        let absolute = u32::from(current_minute) + delay;
                        let day = ((u32::from(current_day) - 1 + absolute / 1440) % 7 + 1) as u8;
                        assert_eq!(day, selected_day);
                        assert_eq!(absolute % 1440, u32::from(target_minute));
                    }
                }
            }
        }
    }
}
