import KodcaKit
import SwiftUI

/// Bir haftanın günleri. Test çözülen günlerin üstünden kesintisiz tek bir kalem çizgisi geçer.
struct StreakRow: View {
    let days: [Date?]
    let run: ClosedRange<Date>?
    let today: Date
    let tint: Color
    var height: CGFloat = 44
    /// Seri geçen haftadan geliyorsa çizgi ekranın kenarından girer.
    var reachesEdge = false

    var body: some View {
        HStack(spacing: 0) {
            // Hep yedi sütun var, sıraları değişmez.
            ForEach(days.indices, id: \.self) { index in
                StreakDay(day: days[index], isMarked: isMarked(days[index]), isToday: days[index] == today, height: height)
            }
        }
        .frame(height: height)
        .background(alignment: .leading) {
            GeometryReader { proxy in line(in: proxy) }
        }
    }

    private func isMarked(_ day: Date?) -> Bool {
        guard let day, let run else { return false }
        return run.contains(day)
    }

    @ViewBuilder private func line(in proxy: GeometryProxy) -> some View {
        if let first = days.firstIndex(where: isMarked), let last = days.lastIndex(where: isMarked) {
            let column = proxy.size.width / 7
            let continues = reachesEdge && first == 0 && isBeforeWeek
            // Geniş ekranda sayfa ortada durur; çizgi kenara kadar uzayıp yandaki kartın üstüne binmesin.
            let margin = proxy.frame(in: .scrollView).minX
            let overhang = continues && margin <= 24 ? max(0, margin) : 0
            let leading = continues ? 0 : height / 2
            UnevenRoundedRectangle(
                topLeadingRadius: leading, bottomLeadingRadius: leading,
                bottomTrailingRadius: height / 2, topTrailingRadius: height / 2
            )
            .fill(tint)
            .frame(width: column * CGFloat(last - first + 1) + overhang)
            .offset(x: column * CGFloat(first) - overhang)
        }
    }

    private var isBeforeWeek: Bool {
        guard let run, let monday = days.first ?? nil else { return false }
        return run.lowerBound < monday
    }
}

private struct StreakDay: View {
    let day: Date?
    let isMarked: Bool
    let isToday: Bool
    let height: CGFloat

    var body: some View {
        Text(day.map { "\(Calendar.turkish.component(.day, from: $0))" } ?? "")
            .font(.kodca(isMarked || isToday ? .semibold : .medium, 17))
            .foregroundStyle(ink)
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background {
                if isToday {
                    if isMarked {
                        Circle().fill(Palette.inkOnMarker).padding(height * 0.11)
                    } else {
                        Circle().strokeBorder(Palette.ink, lineWidth: 2)
                    }
                }
            }
    }

    private var ink: Color {
        switch (isMarked, isToday) {
        case (true, true): .white
        case (true, false): Palette.inkOnMarker
        case (false, true): Palette.ink
        case (false, false): Palette.faded
        }
    }
}

/// Haftanın gün adları. Verilen gün varsa onun yerine "Bugün" yazar.
struct WeekdayNames: View {
    private static let names = ["Pt", "Sa", "Ça", "Pe", "Cu", "Ct", "Pz"]
    var todayIndex: Int?

    var body: some View {
        HStack(spacing: 0) {
            ForEach(Self.names.indices, id: \.self) { index in
                let isToday = index == todayIndex
                Text(isToday ? "Bugün" : Self.names[index])
                    .font(.kodca(isToday ? .semibold : .medium, 13, relativeTo: .footnote))
                    .foregroundStyle(isToday ? Palette.ink : Palette.faded)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .frame(maxWidth: .infinity)
            }
        }
    }
}

/// Bu haftanın çizgisi ve altındaki tek cümle. Bugün'de ve test sonucunda görünür.
struct StreakStrip: View {
    /// Bugünün testi az önce bittiyse çizgi gözün önünde bugüne uzar.
    var growsToToday = false
    @Environment(AppModel.self) private var model
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var hasGrown = false

    var body: some View {
        let calendar = Calendar.turkish
        let week = calendar.week(of: model.now)
        let today = calendar.startOfDay(for: model.now)
        VStack(alignment: .leading, spacing: 8) {
            VStack(spacing: 5) {
                WeekdayNames(todayIndex: week.firstIndex(of: today))
                StreakRow(
                    days: week, run: run(until: today, calendar: calendar), today: today,
                    tint: model.learner.level.marker, reachesEdge: true
                )
            }
            // Yedi sütun daha büyük yazıya sığmaz; aynı bilgi alttaki cümlede büyüyerek yazıyor.
            .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
            Text(model.streakLine)
                .font(.small)
                .foregroundStyle(Palette.faded)
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(.rect)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(model.streak > 0 ? "\(model.streak) günlük seri" : "Seri")
        .accessibilityValue(model.streakLine)
        .accessibilityIdentifier("streak-strip")
        .onAppear {
            withAnimation(reduceMotion ? nil : .snappy(duration: 0.6).delay(0.45)) { hasGrown = true }
        }
    }

    private func run(until today: Date, calendar: Calendar) -> ClosedRange<Date>? {
        guard let run = model.learner.streakDays(calendar: calendar) else { return nil }
        guard growsToToday, !hasGrown, run.upperBound == today else { return run }
        guard run.lowerBound < today, let yesterday = calendar.date(byAdding: .day, value: -1, to: today) else { return nil }
        return run.lowerBound...yesterday
    }
}
