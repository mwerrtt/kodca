import KodcaKit
import SwiftUI

@main
struct KodcaApp: App {
    @State private var model: AppModel

    init() {
        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("-uitest-reset") { LearnerStore().reset() }
        #endif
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
            } else {
                SurveyView(isRetake: false)
            }
        }
        .tint(Palette.ink)
        .onOpenURL(perform: model.open)
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { model.refresh() }
        }
    }
}
