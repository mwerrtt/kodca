import AVFoundation
import KodcaKit

/// Terimi telefonun kendi sesiyle okur. İnternet kullanmaz.
/// Sessiz modda da duyulur; çalan müziği kesmez, okurken kısar.
@MainActor
final class Speaker: NSObject {
    private static let shared = Speaker()
    private let synthesizer = AVSpeechSynthesizer()

    override private init() {
        super.init()
        synthesizer.delegate = self
    }

    static func say(_ term: Term) { shared.say(term) }

    private func say(_ term: Term) {
        synthesizer.stopSpeaking(at: .immediate)
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.playback, options: .duckOthers)
        try? session.setActive(true)

        let isTurkish = term.name.contains { "çğıöşüÇĞİÖŞÜ".contains($0) }
        let utterance = AVSpeechUtterance(string: term.name)
        utterance.voice = AVSpeechSynthesisVoice(language: isTurkish ? "tr-TR" : "en-US")
        utterance.rate = 0.42
        synthesizer.speak(utterance)
    }

    /// Kısılan müzik eski sesine döner. Bu arada yeni bir terim okunuyorsa onun bitmesi beklenir.
    private func releaseAudio() {
        guard !synthesizer.isSpeaking else { return }
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }
}

extension Speaker: AVSpeechSynthesizerDelegate {
    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        Task { @MainActor in releaseAudio() }
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
        Task { @MainActor in releaseAudio() }
    }
}
