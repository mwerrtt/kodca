import AVFoundation
import KodcaKit

/// Terimi telefonun kendi sesiyle okur. İnternet kullanmaz.
@MainActor
enum Speaker {
    private static let synthesizer = AVSpeechSynthesizer()

    static func say(_ term: Term) {
        synthesizer.stopSpeaking(at: .immediate)
        let isTurkish = term.name.contains { "çğıöşüÇĞİÖŞÜ".contains($0) }
        let utterance = AVSpeechUtterance(string: term.name)
        utterance.voice = AVSpeechSynthesisVoice(language: isTurkish ? "tr-TR" : "en-US")
        utterance.rate = 0.42
        synthesizer.speak(utterance)
    }
}
