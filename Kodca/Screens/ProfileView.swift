import KodcaKit
import SwiftUI

struct ProfileView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.openURL) private var openURL
    @AppStorage("reminderOn") private var reminderOn = false
    @AppStorage("reminderMinutes") private var reminderMinutes = 20 * 60
    @State private var isPermissionDenied = false

    var body: some View {
        NavigationStack {
            List {
                Group {
                    Section("Unvanlar") {
                        ForEach(Level.allCases) { levelRow($0) }
                    }
                    Section {
                        Toggle("Günlük test hatırlatması", isOn: reminder).tint(.green)
                        if reminderOn {
                            DatePicker("Saat", selection: reminderTime, displayedComponents: .hourAndMinute)
                        }
                    } footer: {
                        Text("Bildirim telefonunda kurulur. Kodca hiçbir bilgini internete göndermez.")
                    }
                    Section("Widget nasıl eklenir?") {
                        Text("Ana ekranda Kodca ikonuna basılı tut ve istediğin boyutu seç. Kilit ekranı için kilit ekranına basılı tut, Özelleştir'e dokun ve Kodca'yı ekle.")
                    }
                    Section {
                        Button("Anketi yeniden çöz") { model.cover = .survey }
                            .accessibilityIdentifier("retake-survey")
                        Link("GitHub'da aç, terim öner", destination: URL(string: "https://github.com/mwerrtt/kodca")!)
                    } footer: {
                        Text("Anket yalnızca unvanını değiştirir, öğrendiğin kelimeler silinmez.")
                    }
                }
                .listRowBackground(Palette.surface)
            }
            .scrollContentBackground(.hidden)
            .background(Palette.paper)
            .navigationTitle("Profil")
            .alert("Bildirim izni kapalı", isPresented: $isPermissionDenied) {
                Button("Ayarları aç") { openURL(URL(string: UIApplication.openSettingsURLString)!) }
                Button("Vazgeç", role: .cancel) {}
            } message: {
                Text("Hatırlatma için Ayarlar'da Kodca bildirimlerine izin ver, sonra yeniden aç.")
            }
        }
    }

    private let titleFont = Font.system(.callout, design: .monospaced, weight: .bold)

    private func levelRow(_ level: Level) -> some View {
        let isCurrent = level == model.learner.level
        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                // Fosforlu iz yalnızca kazanılmış unvanlarda.
                if level <= model.learner.level {
                    MarkedText(text: level.title, marker: level.marker, font: titleFont)
                } else {
                    Text(level.title).font(titleFont).foregroundStyle(Palette.faded).padding(.vertical, 4)
                }
                Spacer()
                Text("\(model.learned(at: level)) / \(model.glossary.terms(at: level).count)")
                    .font(.subheadline.monospacedDigit())
                    .foregroundStyle(Palette.faded)
                    .accessibilityLabel("\(model.learned(at: level)) terim öğrenildi")
            }
            if isCurrent { Text("Şu anki unvanın").font(.footnote).foregroundStyle(Palette.faded) }
        }
        .padding(.vertical, 2)
        .accessibilityElement(children: .combine)
    }

    // MARK: - Hatırlatma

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
            }
        }
    }
}
