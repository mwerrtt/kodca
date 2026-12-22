import Foundation

/// Belirli bir anda hangi terimin gösterileceğini hesaplar.
/// Uygulama ve widget aynı hesabı yaptığı için ikisi hep aynı terimi gösterir.
public enum WordPicker {
    public static let hoursPerSlot = 4
    private static let slotsPerDay = 24 / hoursPerSlot

    /// 4 saatlik dilimin sıra numarası; her gün 00, 04, 08, 12, 16 ve 20'de artar.
    static func slot(at date: Date, calendar: Calendar = .current) -> Int {
        let origin = calendar.date(from: DateComponents(year: 2026, month: 1, day: 1))!
        let days = calendar.dateComponents([.day], from: origin, to: calendar.startOfDay(for: date)).day ?? 0
        return days * slotsPerDay + calendar.component(.hour, from: date) / hoursPerSlot
    }

    /// Widget'ın yenileneceği anlar: şimdi ve sonraki dilim başlangıçları.
    public static func slotStarts(from date: Date, count: Int, calendar: Calendar = .current) -> [Date] {
        var starts = [date]
        var cursor = date
        while starts.count < count {
            let nextHour = (calendar.component(.hour, from: cursor) / hoursPerSlot + 1) * hoursPerSlot
            let day = calendar.startOfDay(for: cursor)
            let next = nextHour < 24
                ? calendar.date(bySettingHour: nextHour, minute: 0, second: 0, of: day)
                : calendar.date(byAdding: .day, value: 1, to: day)
            guard let next, next > cursor else { break }
            starts.append(next)
            cursor = next
        }
        return starts
    }

    /// `skips`: kullanıcının "sonraki kelime" düğmesine kaç kez bastığı.
    public static func word(
        at date: Date, learner: Learner, skips: Int, glossary: Glossary, calendar: Calendar = .current
    ) -> Term {
        var rng = SeededGenerator(seed: UInt64(learner.level.rawValue + 1))
        let all = glossary.terms(at: learner.level).shuffled(using: &rng)
        // Öğrenilenler sıradan çıkar; az kelime kalınca hep aynıları dönmesin diye hepsi geri gelir.
        let unlearned = all.filter { !learner.isLearned($0.id) }
        let pool = unlearned.count >= 5 ? unlearned : all
        let position = (slot(at: date, calendar: calendar) + skips) % pool.count
        return pool[position < 0 ? position + pool.count : position]
    }
}

/// Aynı tohumla her cihazda aynı sırayı üreten SplitMix64.
struct SeededGenerator: RandomNumberGenerator {
    private var state: UInt64
    init(seed: UInt64) { state = seed }

    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}
