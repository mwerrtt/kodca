import Foundation
import SwiftData

// iCloud kuralları: benzersizlik koşulu yok, her alanın varsayılan değeri var.
// Aynı kayıt iki cihazda ayrı ayrı oluşabilir; tekilleştirme LearnerStore'da yapılır.

@Model
final class CardRecord {
    var termID = ""
    var box = 0
    var due = Date.distantPast
    var updatedAt = Date.distantPast

    init(termID: String, box: Int, due: Date, updatedAt: Date) {
        self.termID = termID
        self.box = box
        self.due = due
        self.updatedAt = updatedAt
    }
}

@Model
final class ProfileRecord {
    var level = 0
    var surveyDone = false
    var streak = 0
    var lastQuiz: Date?
    var quizCount = 0
    var updatedAt = Date.distantPast

    init() {}
}

@Model
final class SavedRecord {
    var termID = ""
    var savedAt = Date.distantPast

    init(termID: String, savedAt: Date) {
        self.termID = termID
        self.savedAt = savedAt
    }
}

enum Database {
    static let schema = Schema([CardRecord.self, ProfileRecord.self, SavedRecord.self])

    /// Uygulama için: yazılabilir. iCloud açılamazsa yerelde, dosya bozuksa temiz bir dosyayla devam eder.
    static func open(at url: URL, iCloudContainer: String?) -> ModelContainer {
        try? FileManager.default.createDirectory(
            at: url.deletingLastPathComponent(), withIntermediateDirectories: true
        )
        if let iCloudContainer, let synced = try? container(url, .private(iCloudContainer)) { return synced }
        if let local = try? container(url, .none) { return local }
        setAside(url)
        if let fresh = try? container(url, .none) { return fresh }
        // Diske hiç yazılamıyorsa uygulama yine açılsın.
        return try! ModelContainer(
            for: schema, configurations: ModelConfiguration(schema: schema, isStoredInMemoryOnly: true, cloudKitDatabase: .none)
        )
    }

    /// Widget için: yalnızca okur, veritabanı henüz yoksa oluşturmaz.
    static func openReadOnly(at url: URL) -> ModelContainer? {
        guard FileManager.default.fileExists(atPath: url.path) else { return nil }
        return try? container(url, .none, allowsSave: false)
    }

    private static func container(
        _ url: URL, _ cloud: ModelConfiguration.CloudKitDatabase, allowsSave: Bool = true
    ) throws -> ModelContainer {
        try opening.withLock {
            try ModelContainer(for: schema, configurations: ModelConfiguration(
                schema: schema, url: url, allowsSave: allowsSave, cloudKitDatabase: cloud
            ))
        }
    }

    /// Core Data aynı şemayla aynı anda iki veritabanı açılınca çökebiliyor (birkaç widget birden yenilenirken olabilir).
    private static let opening = NSLock()

    /// Okunamayan dosyayı silmez, kenara alır.
    private static func setAside(_ url: URL) {
        removeSetAside(url)
        for suffix in suffixes {
            try? FileManager.default.moveItem(
                at: URL(fileURLWithPath: url.path + suffix), to: setAsideURL(url, suffix)
            )
        }
    }

    /// Kullanıcı verilerini sildiğinde kenarda duran eski kopya da gitmeli.
    static func removeSetAside(_ url: URL) {
        for suffix in suffixes { try? FileManager.default.removeItem(at: setAsideURL(url, suffix)) }
    }

    private static let suffixes = ["", "-wal", "-shm"]

    static func setAsideURL(_ url: URL, _ suffix: String = "") -> URL {
        URL(fileURLWithPath: url.path + ".bozuk" + suffix)
    }
}
