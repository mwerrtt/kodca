import Foundation

/// İlerlemeyi App Group içinde saklar; uygulama ve widget buradan okur.
public struct LearnerStore {
    /// Config/Kodca.xcconfig içindeki kimlikten türetilir, Info.plist üzerinden gelir.
    public static let appGroup = Bundle.main.object(forInfoDictionaryKey: "KodcaAppGroup") as? String

    private let defaults: UserDefaults
    private let learnerKey = "learner"
    private let skipsKey = "wordSkips"

    public init(defaults: UserDefaults? = LearnerStore.appGroup.flatMap { UserDefaults(suiteName: $0) }) {
        self.defaults = defaults ?? .standard
    }

    public func load() -> Learner {
        guard let data = defaults.data(forKey: learnerKey),
              let learner = try? JSONDecoder().decode(Learner.self, from: data)
        else { return Learner() }
        return learner
    }

    public func save(_ learner: Learner) {
        guard let data = try? JSONEncoder().encode(learner) else { return }
        defaults.set(data, forKey: learnerKey)
    }

    /// Ayrı anahtarda durur, çünkü widget da yazar; ilerleme kaydının üstüne basmasın.
    public var skips: Int { defaults.integer(forKey: skipsKey) }

    public func skipWord() { defaults.set(skips + 1, forKey: skipsKey) }

    public func reset() {
        defaults.removeObject(forKey: learnerKey)
        defaults.removeObject(forKey: skipsKey)
    }

    public func currentWord(at date: Date = .now, glossary: Glossary = .shared) -> Term {
        WordPicker.word(at: date, learner: load(), skips: skips, glossary: glossary)
    }
}
