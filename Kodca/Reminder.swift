import Foundation
import KodcaKit
import UserNotifications

/// Günlük test hatırlatması. Bildirim telefonun içinde kurulur, sunucu yoktur.
/// iPhone yinelenen bir bildirimin tek gününü atlayamadığı için günler ayrı ayrı kurulur.
@MainActor
enum Reminder {
    static let onKey = "reminderOn"
    static let minutesKey = "reminderMinutes"
    static let defaultMinutes = 20 * 60

    static func requestPermission() async -> Bool {
        (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])) == true
    }

    static func isBlocked() async -> Bool {
        await UNUserNotificationCenter.current().notificationSettings().authorizationStatus == .denied
    }

    /// Hatırlatma açıksa önümüzdeki günleri yeniden kurar. Uygulama açılınca, test bitince ve saat değişince çağrılır.
    static func update(for learner: Learner, now: Date = .now) {
        let defaults = UserDefaults.standard
        guard defaults.bool(forKey: onKey) else { return }
        let minutes = defaults.object(forKey: minutesKey) == nil ? defaultMinutes : defaults.integer(forKey: minutesKey)

        cancel()
        let center = UNUserNotificationCenter.current()
        for slot in learner.reminders(hour: minutes / 60, minute: minutes % 60, now: now) {
            let content = UNMutableNotificationContent()
            content.title = "Bugünün testi hazır"
            content.body = slot.keepsStreak ? "8 soru, iki dakika. Serin bozulmasın." : "8 soru, iki dakika."
            content.sound = .default
            content.threadIdentifier = "daily-quiz"
            let time = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: slot.date)
            center.add(UNNotificationRequest(
                identifier: "daily-quiz-\(time.year ?? 0)-\(time.month ?? 0)-\(time.day ?? 0)",
                content: content,
                trigger: UNCalendarNotificationTrigger(dateMatching: time, repeats: false)
            ))
        }
    }

    /// Kurulmuş ve ekranda bekleyen hatırlatmaları kaldırır. Kodca'nın başka bildirimi yoktur.
    static func cancel() {
        let center = UNUserNotificationCenter.current()
        center.removeAllPendingNotificationRequests()
        center.removeAllDeliveredNotifications()
    }

    /// Hatırlatmayı kaldırır, saatini de unutur.
    static func reset() {
        cancel()
        for key in [onKey, minutesKey] { UserDefaults.standard.removeObject(forKey: key) }
    }
}
