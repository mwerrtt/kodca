import Foundation

extension Learner {
    /// Son serinin ilk ve son günü. Seri kopmuş olsa da bilinir; yenisi başlayınca onun günleri gelir.
    public func streakDays(calendar: Calendar = .current) -> ClosedRange<Date>? {
        guard streak > 0, let lastQuiz else { return nil }
        let last = calendar.startOfDay(for: lastQuiz)
        let first = calendar.date(byAdding: .day, value: 1 - streak, to: last) ?? last
        return first...last
    }
}

extension Calendar {
    /// Telefonun bölgesi ne olursa olsun haftası pazartesi başlayan, ayları Türkçe takvim.
    public static var turkish: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.locale = Locale(identifier: "tr_TR")
        calendar.firstWeekday = 2
        return calendar
    }

    /// Günün haftası: yedi günün başlangıcı.
    public func week(of day: Date) -> [Date] {
        guard let start = dateInterval(of: .weekOfYear, for: day)?.start else { return [] }
        return (0..<7).compactMap { date(byAdding: .day, value: $0, to: start) }
    }

    /// Ayın haftaları. Aya ait olmayan günler boş (`nil`) gelir.
    public func weeks(ofMonth month: Date) -> [[Date?]] {
        guard let month = dateInterval(of: .month, for: month) else { return [] }
        var weeks: [[Date?]] = []
        var start = month.start
        while start < month.end {
            let days = week(of: start)
            weeks.append(days.map { $0 >= month.start && $0 < month.end ? $0 : nil })
            guard let last = days.last, let next = date(byAdding: .day, value: 1, to: last) else { break }
            start = next
        }
        return weeks
    }
}
