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
                    Tab("Bugün", systemImage: "highlighter") { TodayView() }
                    Tab("Sözlük", systemImage: "character.book.closed") { GlossaryView() }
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
            if phase == .active { model.refresh() }
        }
    }
}

#if DEBUG
/// Mağaza görselleri için birkaç haftadır kullanılan bir telefon.
private enum Demo {
    static func fill(_ store: LearnerStore) {
        store.eraseAll()
        var learner = Learner(level: .juniorVibecoder, surveyDone: true)
        let glossary = Glossary.shared
        let learned = glossary.terms(at: .vibecoder).prefix(43) + glossary.terms(at: .juniorVibecoder).prefix(23)
        for daysAgo in (1..<13).reversed() {
            let day = Calendar.current.date(byAdding: .day, value: -daysAgo, to: .now) ?? .now
            if daysAgo == 9 || daysAgo == 1 {
                learned.forEach { learner.record($0.id, correct: true, now: day) }
            }
            learner.finishQuiz(now: day)
        }
        store.save(learner, cards: learner.cards.keys)
        for id in ["crud", "nodejs", "api"] { store.setSaved(true, id: id) }
    }
}
#endif
