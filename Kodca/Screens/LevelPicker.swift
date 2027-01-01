import KodcaKit
import SwiftUI

/// Test sonucuna katılmayan unvanını buradan kendisi seçer.
struct LevelPicker: View {
    let current: Level
    let choose: (Level) -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Seni en iyi hangisi anlatıyor? Kelimeler seçtiğin seviyeden gelir, istediğin zaman değiştirebilirsin.")
                        .font(.copy)
                        .foregroundStyle(Palette.faded)
                        .padding(.bottom, 8)
                    ForEach(Level.allCases) { level in
                        Button {
                            choose(level)
                            dismiss()
                        } label: { row(level) }
                            .buttonStyle(.plain)
                            .accessibilityAddTraits(level == current ? .isSelected : [])
                            .accessibilityIdentifier("pick-level-\(level.rawValue)")
                    }
                }
                .padding(.top, 8)
                .padding(.bottom, 32)
                .page()
            }
            .belowTopBar()
            .background(Palette.paper)
            .foregroundStyle(Palette.ink)
            .navigationTitle("Unvanını seç")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Kapat") { dismiss() }
                }
            }
        }
    }

    private func row(_ level: Level) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(level.title).font(.lead).foregroundStyle(level.cardTitle)
                Spacer()
                if level == current { Image(systemName: "checkmark").fontWeight(.bold).accessibilityHidden(true) }
            }
            Text(level.summary).font(.small).lineSpacing(2)
        }
        .multilineTextAlignment(.leading)
        .fixedSize(horizontal: false, vertical: true)
        .levelCard(level)
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }
}
