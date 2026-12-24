import KodcaKit
import SwiftUI

struct ProfileView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.openURL) private var openURL
    @Environment(\.scenePhase) private var scenePhase
    @AppStorage("reminderOn") private var reminderOn = false
    @AppStorage("reminderMinutes") private var reminderMinutes = 20 * 60
    @State private var isPermissionDenied = false
    @State private var isConfirmingErase = false

    var body: some View {
        NavigationStack {
            List {
                Group {
                    Section { levels } footer: { note(totals) }
                    reminderSection
                    Section {
                        NavigationLink("Widget nasıl eklenir?") { WidgetGuide() }
                        Button("Anketi yeniden çöz") { model.cover = .survey }
                            .accessibilityIdentifier("retake-survey")
                    } footer: {
                        note("Anket yalnızca unvanını değiştirir, öğrendiğin kelimeler silinmez.")
                    }
                    Section {
                        NavigationLink("Gizlilik ve KVKK") { PrivacyView() }
                            .accessibilityIdentifier("privacy")
                        Link(destination: Links.support) {
                            HStack {
                                Text("Hata bildir, terim öner")
                                Spacer()
                                Image(systemName: "arrow.up.right").font(.footnote.bold()).foregroundStyle(Palette.faded)
                            }
                        }
                        NavigationLink("Kodca hakkında") { AboutView() }
                    }
                    Section {
                        Button("Bütün verilerimi sil", role: .destructive) { isConfirmingErase = true }
                            .foregroundStyle(Palette.wrong)
                            .accessibilityIdentifier("erase")
                    } footer: {
                        note(AppModel.syncsWithICloud
                            ? "İlerlemen telefonunda ve kendi iCloud hesabında durur. Silince ikisinden de kalkar."
                            : "İlerlemen yalnızca bu telefonda durur.")
                    }
                }
                .font(.copy)
                .foregroundStyle(Palette.ink)
                .listRowBackground(Palette.surface)
            }
            .scrollContentBackground(.hidden)
            .background(Palette.paper)
            .navigationTitle("Profil")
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
            .alert("Bütün verilerin silinsin mi?", isPresented: $isConfirmingErase) {
                Button("Sil", role: .destructive) {
                    reminderOn = false
                    reminderMinutes = 20 * 60
                    model.eraseEverything()
                }
                Button("Vazgeç", role: .cancel) {}
            } message: {
                Text("Unvanın, öğrendiğin ve kaydettiğin terimler silinir. Bu işlem geri alınamaz.")
            }
        }
    }

    private func note(_ text: String) -> some View { Text(text).font(.note).foregroundStyle(Palette.faded) }

    // MARK: - Unvanlar

    private var levels: some View {
        ForEach(Level.allCases) { level in
            VStack(alignment: .leading, spacing: 6) {
                LevelProgress(
                    level: level, marker: level.marker,
                    learned: model.learned(at: level), needed: model.needed(at: level),
                    font: .lead
                )
                Text(status(of: level)).font(.small).foregroundStyle(Palette.faded)
            }
            .padding(.vertical, 4)
            .accessibilityElement(children: .combine)
        }
    }

    private func status(of level: Level) -> String {
        let count = "\(model.glossary.terms(at: level).count) terimden \(model.learned(at: level)) tanesi öğrenildi"
        return level == model.learner.level ? "Şu anki unvanın. \(count)" : count
    }

    private var totals: String {
        let learner = model.learner
        guard learner.quizCount > 0 else { return "Bir unvanı tamamen boyamak için o seviyeden \(Learner.promotionGoal) terim öğren." }
        return "Bir unvanı boyamak için \(Learner.promotionGoal) terim yeter. Toplam \(learner.quizCount) test çözdün, \(learner.learnedTotal) terim öğrendin."
    }

    // MARK: - Hatırlatma

    private var reminderSection: some View {
        Section {
            Toggle("Günlük test hatırlatması", isOn: reminder).tint(Palette.right)
            if reminderOn {
                DatePicker("Saat", selection: reminderTime, displayedComponents: .hourAndMinute)
            }
        } footer: {
            note("Günde bir kez, yalnızca test için. Reklam ya da kampanya bildirimi gönderilmez.")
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
