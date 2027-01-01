import Foundation

/// Günlük hatırlatmanın geleceği bir an.
public struct ReminderSlot: Equatable, Sendable {
    public let date: Date
    /// O an korunacak bir seri varsa `true`.
    public let keepsStreak: Bool
}

extension Learner {
    /// Hatırlatma en fazla bu kadar gün ileriye kurulur; uygulamayı bırakan kullanıcı sonsuza dek dürtülmez.
    public static let reminderDays = 14

    /// Sıradaki hatırlatmalar. Test çözülmüş gün ve saati geçmiş gün atlanır.
    public func reminders(
        hour: Int, minute: Int, now: Date = .now, calendar: Calendar = .current
    ) -> [ReminderSlot] {
        let today = calendar.startOfDay(for: now)
        let slots = (0...Self.reminderDays).compactMap { offset -> ReminderSlot? in
            guard let day = calendar.date(byAdding: .day, value: offset, to: today),
                  !hasQuizzed(on: day, calendar: calendar),
                  let date = calendar.date(bySettingHour: hour, minute: minute, second: 0, of: day), date > now
            else { return nil }
            return ReminderSlot(date: date, keepsStreak: currentStreak(now: date, calendar: calendar) > 0)
        }
        return Array(slots.prefix(Self.reminderDays))
    }
}
