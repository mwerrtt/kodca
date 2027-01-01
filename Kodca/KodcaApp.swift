import CoreData
import KodcaKit
import SwiftUI

@main
struct KodcaApp: App {
    @State private var model: AppModel

    init() {
        #if DEBUG
        let arguments = ProcessInfo.processInfo.arguments
        if arguments.contains("-uitest-reset") { LearnerStore(.app).eraseAll() }
        if arguments.contains("-demo") { Demo.fill(LearnerStore(.app)) }
        #endif
        Appearance.apply()
        _model = State(initialValue: AppModel())
    }

    var body: some Scene {
        WindowGroup {
            RootView().environment(model)
        }
    }
}

struct RootView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.legibilityWeight) private var legibilityWeight

    var body: some View {
        @Bindable var model = model
        Group {
            if model.learner.surveyDone {
                TabView {
                    Tab("Bugün", systemImage: "calendar") { TodayView() }
                    Tab("Sözlük", systemImage: "book") { GlossaryView() }
                    Tab("Profil", systemImage: "person") { ProfileView() }
                }
                .sheet(item: $model.openedTerm) { TermSheet(term: $0) }
                .fullScreenCover(item: $model.cover) { cover in
                    switch cover {
                    case .quiz: QuizView(questions: model.makeQuiz())
                    case .survey: SurveyView(isRetake: true)
                    }
                }
                .transition(.opacity)
            } else {
                SurveyView(isRetake: false).transition(.opacity)
            }
        }
        .font(.copy)
        .tint(Palette.ink)
        .onOpenURL(perform: model.open)
        .onChange(of: legibilityWeight) { Appearance.apply() }
        .id(legibilityWeight)
        .onReceive(NotificationCenter.default.publisher(for: .NSPersistentStoreRemoteChange).receive(on: RunLoop.main)) { _ in
            if AppModel.syncsWithICloud { model.reloadFromDatabase() }
        }
        .onChange(of: model.cover) { _, cover in
            if cover == nil, AppModel.syncsWithICloud { model.reloadFromDatabase() }
        }
        .onChange(of: scenePhase) { _, phase in
            guard phase == .active else { return }
            model.refresh()
            model.updateReminder()
        }
    }
}

#if DEBUG
/// Mağaza görselleri için birkaç haftadır kullanılan bir telefon.
/// `-demoStreak 40` serinin uzunluğunu, `-demoMissed 1` kaç gündür test çözülmediğini değiştirir.
private enum Demo {
    static func fill(_ store: LearnerStore) {
        store.eraseAll()
        var learner = Learner(level: .juniorVibecoder, surveyDone: true)
        let glossary = Glossary.shared
        let learned = glossary.terms(at: .vibecoder).prefix(43) + glossary.terms(at: .juniorVibecoder).prefix(23)
        let missed = UserDefaults.standard.integer(forKey: "demoMissed")
        let streak = UserDefaults.standard.object(forKey: "demoStreak") == nil ? 12 : UserDefaults.standard.integer(forKey: "demoStreak")
        for daysAgo in (1 + missed..<1 + missed + max(1, streak)).reversed() {
            let day = Calendar.current.date(byAdding: .day, value: -daysAgo, to: .now) ?? .now
            if daysAgo == 9 + missed || daysAgo == 1 + missed {
                learned.forEach { learner.record($0.id, correct: true, now: day) }
            }
            learner.finishQuiz(now: day)
        }
        store.save(learner, cards: learner.cards.keys)
        for id in ["crud", "nodejs", "api"] { store.setSaved(true, id: id) }
    }
}
#endif
