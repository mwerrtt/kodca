import AVFoundation

/// Test ekranının kısa sesleri. Telefon sessizdeyken çalmaz, çalan müziği kesmez.
/// Dosyaları `scripts/quiz-sounds.py` üretir.
@MainActor
enum QuizSound: String, CaseIterable {
    case tap, right, wrong, finish

    private static let players = Dictionary(uniqueKeysWithValues: allCases.compactMap { sound in
        Bundle.main.url(forResource: "quiz-\(sound.rawValue)", withExtension: "wav")
            .flatMap { try? AVAudioPlayer(contentsOf: $0) }
            .map { (sound, $0) }
    })

    /// Sesleri önceden yükler ki ilk dokunuşta gecikmesin.
    static func prepare() {
        try? AVAudioSession.sharedInstance().setCategory(.ambient)
        players.values.forEach { $0.prepareToPlay() }
    }

    static func play(_ sound: QuizSound) {
        // Terim sesli okunduysa oturum onun ayarında kalmıştır.
        try? AVAudioSession.sharedInstance().setCategory(.ambient)
        let player = players[sound]
        player?.currentTime = 0
        player?.play()
    }
}
