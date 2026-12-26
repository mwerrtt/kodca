import Foundation
import UserNotifications

/// Günlük test hatırlatması. Bildirim telefonun içinde kurulur, sunucu yoktur.
enum Reminder {
    static let onKey = "reminderOn"
    static let minutesKey = "reminderMinutes"
    static let defaultMinutes = 20 * 60
    private static let id = "daily-quiz"

    /// İzin verilmediyse `false` döner.
    static func schedule(hour: Int, minute: Int) async -> Bool {
        let center = UNUserNotificationCenter.current()
        guard (try? await center.requestAuthorization(options: [.alert, .sound])) == true else { return false }

        let content = UNMutableNotificationContent()
        content.title = "Bugünün testi hazır"
        content.body = "8 soru, iki dakika. Serin bozulmasın."
        content.sound = .default
        let trigger = UNCalendarNotificationTrigger(
            dateMatching: DateComponents(hour: hour, minute: minute), repeats: true
        )
        do {
            try await center.add(UNNotificationRequest(identifier: id, content: content, trigger: trigger))
            return true
        } catch {
            return false
        }
    }

    static func isBlocked() async -> Bool {
        await UNUserNotificationCenter.current().notificationSettings().authorizationStatus == .denied
    }

    /// Hatırlatmayı kaldırır, saatini de unutur.
    static func reset() {
        cancel()
        for key in [onKey, minutesKey] { UserDefaults.standard.removeObject(forKey: key) }
    }

    static func cancel() {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [id])
        center.removeDeliveredNotifications(withIdentifiers: [id])
    }
}
