import KodcaKit
import SwiftUI

/// Serinin kaç gün sürdüğü ve takvimdeki yeri.
struct StreakPage: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                StreakCount(days: model.learner.streak, isRunning: model.streak > 0)
                StreakMonth(
                    run: model.learner.streakDays(calendar: .turkish),
                    today: Calendar.turkish.startOfDay(for: model.now),
                    tint: model.learner.level.marker
                )
                if !model.hasQuizzedToday {
                    Button("Bugünün testini çöz") { model.cover = .quiz }
                        .buttonStyle(.ink)
                        .accessibilityIdentifier("streak-quiz")
                }
                VStack(spacing: 12) { ReminderRows() }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                    .background(Palette.surface, in: .rect(cornerRadius: 26))
                Text("Her gün bir test yeter. Bir gün kaçırırsan seri baştan başlar, öğrendiğin kelimeler silinmez.")
                    .font(.small)
                    .foregroundStyle(Palette.faded)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.top, 4)
            .padding(.bottom, 32)
            .page()
        }
        .belowTopBar()
        .background(Palette.paper)
        .foregroundStyle(Palette.ink)
        .navigationTitle("Seri")
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// Test sonucundan açılan hali.
struct StreakSheet: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            StreakPage()
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Kapat") { dismiss() }
                    }
                }
        }
    }
}

private struct StreakCount: View {
    let days: Int
    let isRunning: Bool
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 0))
            : AnyLayout(HStackLayout(spacing: 16))
        layout {
            Text("\(days)")
                .font(.kodca(.heavy, 112, relativeTo: .largeTitle))
                .tracking(-6)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
            Text(caption)
                .font(.kodca(.semibold, 24, relativeTo: .title2))
                .fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
        .accessibilityIdentifier("streak-count")
    }

    private var caption: String {
        if isRunning { return "gündür\nara vermedin" }
        return days > 0 ? "günlük serin\nbitti" : "gün, serin\nhenüz başlamadı"
    }
}

/// Bir ayın takvimi. Seri önceki aylara uzanıyorsa oklarla geriye gidilir.
private struct StreakMonth: View {
    let run: ClosedRange<Date>?
    let today: Date
    let tint: Color
    @State private var monthsBack = 0

    var body: some View {
        let calendar = Calendar.turkish
        let reach = reach(in: calendar)
        let back = min(monthsBack, reach)
        let month = calendar.date(byAdding: .month, value: -back, to: today) ?? today
        VStack(alignment: .leading, spacing: 4) {
            SectionHeader(title: title(of: month, in: calendar)) {
                if reach > 0 {
                    HStack(spacing: 4) {
                        arrow("chevron.backward", "Önceki ay", to: back + 1, isEnabled: back < reach)
                        arrow("chevron.forward", "Sonraki ay", to: back - 1, isEnabled: back > 0)
                    }
                } else if let run {
                    Text("İlk gün \(dayAndMonth(run.lowerBound))").font(.label).foregroundStyle(Palette.faded)
                }
            }
            VStack(spacing: 6) {
                WeekdayNames()
                // Ayın haftaları yer değiştirmez.
                let weeks = calendar.weeks(ofMonth: month)
                ForEach(weeks.indices, id: \.self) { index in
                    StreakRow(days: weeks[index], run: run, today: today, tint: tint, height: 38)
                }
            }
            .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Takvim")
            .accessibilityValue(summary)
        }
    }

    private func arrow(_ symbol: String, _ label: String, to target: Int, isEnabled: Bool) -> some View {
        Button { monthsBack = target } label: {
            Image(systemName: symbol)
                .font(.body.weight(.semibold))
                .frame(width: 44, height: 44)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .disabled(!isEnabled)
        .accessibilityLabel(label)
    }

    /// Serinin ilk günü kaç ay geride kalıyor.
    private func reach(in calendar: Calendar) -> Int {
        guard let run,
              let first = calendar.dateInterval(of: .month, for: run.lowerBound)?.start,
              let current = calendar.dateInterval(of: .month, for: today)?.start else { return 0 }
        return max(0, calendar.dateComponents([.month], from: first, to: current).month ?? 0)
    }

    private func title(of month: Date, in calendar: Calendar) -> String {
        let style = Date.FormatStyle(locale: Locale(identifier: "tr_TR")).month(.wide)
        return month.formatted(calendar.isDate(month, equalTo: today, toGranularity: .year) ? style : style.year())
    }

    private func dayAndMonth(_ day: Date) -> String {
        day.formatted(Date.FormatStyle(locale: Locale(identifier: "tr_TR")).day().month(.wide))
    }

    private var summary: String {
        guard let run else { return "Henüz test çözülen gün yok" }
        return run.lowerBound == run.upperBound
            ? "\(dayAndMonth(run.lowerBound)) günü test çözdün"
            : "\(dayAndMonth(run.lowerBound)) ile \(dayAndMonth(run.upperBound)) arasında her gün test çözdün"
    }
}
