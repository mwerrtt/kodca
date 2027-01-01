import KodcaKit
import SwiftUI

struct ProfileView: View {
    @Environment(AppModel.self) private var model
    @State private var isConfirmingErase = false
    @State private var isSharing = false
    @State private var isPickingLevel = false

    var body: some View {
        NavigationStack {
            List {
                Section {
                    VStack(spacing: 12) {
                        RankCard(summary: model.rankSummary)
                        Button { isSharing = true } label: {
                            // Listedeki `Label` büyük yazıda metni simgenin altına sarıp kesiyor.
                            HStack(spacing: 10) {
                                Image(systemName: "square.and.arrow.up").accessibilityHidden(true)
                                Text("Unvanını paylaş")
                            }
                        }
                        .buttonStyle(.ink)
                        .accessibilityIdentifier("share-rank")
                    }
                    .plainRow()
                }
                Section {
                    RankPath().plainRow()
                } header: {
                    header("Unvan yolun")
                } footer: {
                    if model.learner.level.next != nil {
                        note("Bir sonraki unvan için o seviyeden \(Learner.promotionGoal) kelime öğrenmen yeter.")
                            .padding(.leading, -16)
                    }
                }
                Group {
                    Section {
                        ReminderRows()
                        NavigationLink { WidgetGuide() } label: {
                            SettingLabel(title: "Ana ekrana widget ekle", symbol: "square.grid.2x2.fill", tint: Level.juniorDeveloper.marker)
                        }
                        Button { model.cover = .survey } label: {
                            SettingLabel(title: "Seviye testini yeniden çöz", symbol: "arrow.counterclockwise", tint: Level.developer.marker)
                        }
                        .accessibilityIdentifier("retake-survey")
                        Button { isPickingLevel = true } label: {
                            SettingLabel(title: "Unvanını kendin seç", symbol: "slider.horizontal.3", tint: Level.seniorDeveloper.marker)
                        }
                        .accessibilityIdentifier("choose-level")
                    } header: {
                        header("Ayarlar")
                    } footer: {
                        note("Hatırlatma günde bir kez gelir; o gün test çözdüysen gelmez. Unvanın değişince öğrendiğin kelimeler silinmez.")
                    }
                    Section {
                        Link(destination: Links.support) {
                            HStack {
                                SettingLabel(title: "Hata bildir, terim öner", symbol: "bubble.left.fill", tint: Palette.line)
                                Spacer()
                                Image(systemName: "arrow.up.right").font(.footnote.bold()).foregroundStyle(Palette.faded)
                            }
                        }
                        NavigationLink { PrivacyView() } label: {
                            SettingLabel(title: "Gizlilik ve KVKK", symbol: "lock.fill", tint: Palette.line)
                        }
                        .accessibilityIdentifier("privacy")
                        NavigationLink { AboutView() } label: {
                            SettingLabel(title: "Kodca hakkında", symbol: "info", tint: Palette.line)
                        }
                    } header: {
                        header("Yardım")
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
            .contentMargins(.top, 8, for: .scrollContent)
            .scrollContentBackground(.hidden)
            .belowTopBar()
            .background(Palette.paper)
            .navigationTitle("Profil")
            .toolbarTitleDisplayMode(.inlineLarge)
            .sheet(isPresented: $isSharing) { SharePicker(content: model.shareContent) }
            .sheet(isPresented: $isPickingLevel) {
                LevelPicker(current: model.learner.level) { model.finishSurvey(level: $0) }
            }
            .alert("Bütün verilerin silinsin mi?", isPresented: $isConfirmingErase) {
                Button("Sil", role: .destructive) { model.eraseEverything() }
                Button("Vazgeç", role: .cancel) {}
            } message: {
                Text("Unvanın, öğrendiğin ve kaydettiğin terimler silinir. Bu işlem geri alınamaz.")
            }
        }
    }

    private func note(_ text: String) -> some View { Text(text).font(.note).foregroundStyle(Palette.faded) }

    private func header(_ text: String) -> some View {
        Text(text).font(.lead).foregroundStyle(Palette.ink).textCase(nil).padding(.leading, -16)
    }
}

private extension View {
    /// Listenin içinde ama satır zemini ve çizgisi olmayan bölüm.
    func plainRow() -> some View {
        listRowInsets(EdgeInsets())
            .listRowBackground(Color.clear)
            .listRowSeparator(.hidden)
    }
}
