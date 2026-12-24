import Foundation
import SwiftData

/// Kullanıcının kayıtları: ilerleme ve kaydedilen terimler veritabanında, widget sayacı UserDefaults'ta.
/// İkisi de App Group içinde durur; uygulama yazar, widget okur.
public final class LearnerStore {
    public enum Access { case app, widget }

    /// Config/Kodca.xcconfig içindeki kimlikten türetilir, Info.plist üzerinden gelir.
    public static let appGroup = Bundle.main.object(forInfoDictionaryKey: "KodcaAppGroup") as? String
    /// Yalnızca iCloud açık derlemede doludur.
    public static let iCloudContainer = Bundle.main.object(forInfoDictionaryKey: "KodcaICloudContainer") as? String

    private let defaults: UserDefaults
    private let context: ModelContext?
    private let url: URL
    private static let legacyKey = "learner"
    private static let skipsKey = "wordSkips"

    public convenience init(_ access: Access) {
        self.init(
            access, url: Self.databaseURL,
            defaults: Self.appGroup.flatMap { UserDefaults(suiteName: $0) } ?? .standard,
            iCloudContainer: Self.iCloudContainer
        )
    }

    init(_ access: Access, url: URL, defaults: UserDefaults, iCloudContainer: String? = nil) {
        self.defaults = defaults
        self.url = url
        switch access {
        case .app: context = ModelContext(Database.open(at: url, iCloudContainer: iCloudContainer))
        case .widget: context = Database.openReadOnly(at: url).map { ModelContext($0) }
        }
        context?.autosaveEnabled = false
        if access == .app { importLegacyRecord() }
    }

    private static var databaseURL: URL {
        let root = appGroup.flatMap { FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: $0) }
        return (root ?? .applicationSupportDirectory)
            .appending(path: "Library/Application Support/kodca.store")
    }

    // MARK: - İlerleme

    public func load() -> Learner {
        var learner = Learner()
        let profiles = fetch(ProfileRecord.self).sorted { $0.updatedAt > $1.updatedAt }
        if let latest = profiles.first {
            learner.level = Level(rawValue: latest.level) ?? .vibecoder
            learner.surveyDone = profiles.contains(where: \.surveyDone)
            learner.quizCount = profiles.map(\.quizCount).max() ?? 0
            // Seri, en son test çözülen cihazdan gelir.
            let lastPlayed = profiles.max { ($0.lastQuiz ?? .distantPast) < ($1.lastQuiz ?? .distantPast) }
            learner.streak = lastPlayed?.streak ?? 0
            learner.lastQuiz = lastPlayed?.lastQuiz
        }
        learner.cards = latestCards().mapValues { Card(box: $0.box, due: $0.due) }
        return learner
    }

    /// Unvan, seri ve verilen terimlerin kartlarını yazar. Yalnızca değişen kartlar verilir ki
    /// o sırada iCloud'dan gelmiş başka kartların üstüne eski hali yazılmasın.
    public func save(_ learner: Learner, cards ids: some Sequence<String>, now: Date = .now) {
        guard let context else { return }
        let profiles = fetch(ProfileRecord.self).sorted { $0.updatedAt > $1.updatedAt }
        let profile = profiles.first ?? ProfileRecord()
        if profiles.isEmpty { context.insert(profile) }
        profiles.dropFirst().forEach(context.delete)
        profile.level = learner.level.rawValue
        profile.surveyDone = learner.surveyDone
        profile.streak = learner.streak
        profile.lastQuiz = learner.lastQuiz
        profile.quizCount = learner.quizCount
        profile.updatedAt = now

        let records = latestCards(deletingDuplicates: true)
        for id in ids {
            guard let card = learner.cards[id] else { continue }
            if let record = records[id] {
                record.box = card.box
                record.due = card.due
                record.updatedAt = now
            } else {
                context.insert(CardRecord(termID: id, box: card.box, due: card.due, updatedAt: now))
            }
        }
        try? context.save()
    }

    func save(_ learner: Learner) { save(learner, cards: learner.cards.keys) }

    // MARK: - Kaydedilen terimler

    /// En son kaydedilen önce.
    public func savedIDs() -> [String] {
        var seen = Set<String>()
        return fetch(SavedRecord.self)
            .sorted { $0.savedAt > $1.savedAt }
            .map(\.termID)
            .filter { seen.insert($0).inserted }
    }

    public func setSaved(_ isSaved: Bool, id: String, now: Date = .now) {
        guard let context else { return }
        let existing = fetch(SavedRecord.self).filter { $0.termID == id }
        if !isSaved {
            existing.forEach(context.delete)
        } else if existing.isEmpty {
            context.insert(SavedRecord(termID: id, savedAt: now))
        }
        try? context.save()
    }

    // MARK: - Günün kelimesi

    /// Widget da yazdığı için veritabanında değil, ayrı bir sayaçta durur. Cihaza özeldir.
    public var skips: Int { defaults.integer(forKey: Self.skipsKey) }

    public func skipWord() { defaults.set(skips + 1, forKey: Self.skipsKey) }

    public func currentWord(at date: Date = .now, glossary: Glossary = .shared) -> Term {
        WordPicker.word(at: date, learner: load(), skips: skips, glossary: glossary)
    }

    // MARK: - Silme

    /// Kullanıcının bütün kayıtlarını siler; iCloud açıksa oradaki kopyaları da silinir.
    public func eraseAll() {
        defaults.removeObject(forKey: Self.legacyKey)
        defaults.removeObject(forKey: Self.skipsKey)
        guard let context else { return }
        fetch(CardRecord.self).forEach(context.delete)
        fetch(ProfileRecord.self).forEach(context.delete)
        fetch(SavedRecord.self).forEach(context.delete)
        try? context.save()
        Database.removeSetAside(url)
    }

    // MARK: -

    private func fetch<Record: PersistentModel>(_ type: Record.Type) -> [Record] {
        (try? context?.fetch(FetchDescriptor<Record>())) ?? []
    }

    /// Aynı terim iki cihazdan geldiyse en son güncellenen geçerlidir.
    private func latestCards(deletingDuplicates: Bool = false) -> [String: CardRecord] {
        var latest: [String: CardRecord] = [:]
        for record in fetch(CardRecord.self) {
            guard let other = latest[record.termID] else { latest[record.termID] = record; continue }
            let isNewer = record.updatedAt > other.updatedAt
            latest[record.termID] = isNewer ? record : other
            if deletingDuplicates { context?.delete(isNewer ? other : record) }
        }
        return latest
    }

    /// İlk sürüm ilerlemeyi UserDefaults'ta tutuyordu; bir kez veritabanına taşınır.
    private func importLegacyRecord() {
        guard let data = defaults.data(forKey: Self.legacyKey) else { return }
        if fetch(ProfileRecord.self).isEmpty, let learner = try? JSONDecoder().decode(Learner.self, from: data) {
            save(learner)
        }
        defaults.removeObject(forKey: Self.legacyKey)
    }
}
