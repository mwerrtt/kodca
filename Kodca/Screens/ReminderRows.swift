import KodcaKit
import SwiftUI

/// Günlük hatırlatma düğmesi ve açıkken saati. Profil'de ve seri sayfasında aynı satırlar durur.
struct ReminderRows: View {
    @Environment(\.openURL) private var openURL
    @Environment(\.scenePhase) private var scenePhase
    @AppStorage(Reminder.onKey) private var reminderOn = false
    @AppStorage(Reminder.minutesKey) private var reminderMinutes = Reminder.defaultMinutes
    @State private var isPermissionDenied = false

    var body: some View {
        Toggle(isOn: reminder) {
            SettingLabel(title: "Günlük hatırlatma", symbol: "bell.fill", tint: Level.vibecoder.marker)
        }
        .tint(Palette.right)
        .task(id: scenePhase) {
            // İzin sonradan Ayarlar'dan kapatıldıysa düğme açık görünmesin.
            if reminderOn, scenePhase == .active, await Reminder.isBlocked() { reminderOn = false }
        }
        .alert("Bildirim izni kapalı", isPresented: $isPermissionDenied) {
            Button("Ayarları aç") { openURL(URL(string: UIApplication.openSettingsURLString)!) }
            Button("Vazgeç", role: .cancel) {}
        } message: {
            Text("Hatırlatma için Ayarlar'da Kodca bildirimlerine izin ver, sonra yeniden aç.")
        }
        if reminderOn {
            DatePicker("Hatırlatma saati", selection: reminderTime, displayedComponents: .hourAndMinute)
        }
    }

    private var reminder: Binding<Bool> {
        Binding(get: { reminderOn }, set: { isOn in
            reminderOn = isOn
            if isOn { schedule() } else { Reminder.cancel() }
        })
    }

    private var reminderTime: Binding<Date> {
        Binding(get: {
            Calendar.current.date(
                bySettingHour: reminderMinutes / 60, minute: reminderMinutes % 60, second: 0, of: .now
            ) ?? .now
        }, set: { date in
            let parts = Calendar.current.dateComponents([.hour, .minute], from: date)
            reminderMinutes = (parts.hour ?? 20) * 60 + (parts.minute ?? 0)
            schedule()
        })
    }

    private func schedule() {
        Task {
            if await !Reminder.schedule(hour: reminderMinutes / 60, minute: reminderMinutes % 60) {
                reminderOn = false
                isPermissionDenied = true
            } else if !reminderOn {
                // İzin beklenirken kapatıldıysa kurulan bildirim geride kalmasın.
                Reminder.cancel()
            }
        }
    }
}
