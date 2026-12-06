import AVFoundation
import os
import UIKit

/// Get curious's and Breathe's voice: the bundled clips, played through an audio engine that runs for the whole
/// session, so the quiet between lines keeps the app awake with the screen locked. Breathe's ocean and chime play on a
/// second player under the voice, each phase queued straight after the last so it never breaks. It plays with the ring
/// switch on silent, as the person started it, and pauses another app's audio until the session is over. Silent
/// mode's light vibration comes from here too.
@MainActor
final class GuidedAudio: GuidedSound {
    private let engine = AVAudioEngine()
    private let node = AVAudioPlayerNode()
    /// The ocean and chime.
    private let bed = AVAudioPlayerNode()
    private var files: [String: AVAudioFile] = [:]
    private let haptics = UIImpactFeedbackGenerator(style: .light)
    private var interrupted: (@MainActor () -> Void)?
    private var observers: [any NSObjectProtocol] = []
    /// Whether the session holds the audio, from the first sound until it's let go.
    private var isTaken = false

    init() {
        engine.attach(node)
        engine.attach(bed)
        let center = NotificationCenter.default
        let session = AVAudioSession.sharedInstance()
        observers = [
            center
                .addObserver(
                    forName: AVAudioSession.interruptionNotification,
                    object: session,
                    queue: .main,
                ) { [weak self] note in
                    let began = (note.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt)
                        == AVAudioSession.InterruptionType.began.rawValue
                    if began {
                        MainActor.assumeIsolated { self?.interrupted?() }
                    }
                },
            center
                .addObserver(
                    forName: AVAudioSession.routeChangeNotification,
                    object: session,
                    queue: .main,
                ) { [weak self] note in
                    // Headphones unplugged: pause rather than carry on out loud.
                    let unplugged = (note.userInfo?[AVAudioSessionRouteChangeReasonKey] as? UInt)
                        == AVAudioSession.RouteChangeReason.oldDeviceUnavailable.rawValue
                    if unplugged {
                        MainActor.assumeIsolated { self?.interrupted?() }
                    }
                },
            // The engine stops itself when the output changes, such as headphones plugged in, and drops what was
            // queued: the session pauses, and Play starts it again in step.
            center
                .addObserver(
                    forName: .AVAudioEngineConfigurationChange,
                    object: engine,
                    queue: .main,
                ) { [weak self] _ in
                    MainActor.assumeIsolated {
                        if self?.isTaken == true {
                            self?.interrupted?()
                        }
                    }
                },
        ]
    }

    isolated deinit {
        observers.forEach(NotificationCenter.default.removeObserver)
    }

    func length(of clip: String) -> Duration {
        guard let file = file(clip) else { return .zero }
        return .seconds(Double(file.length) / file.processingFormat.sampleRate)
    }

    var isActive: Bool {
        engine.isRunning
    }

    func prepare() {
        guard let file = file("curious_01") else { return }
        _ = start(with: file.processingFormat)
    }

    func play(_ clip: String) {
        guard let file = file(clip), start(with: file.processingFormat) else { return }
        node.stop()
        node.scheduleFile(file, at: nil)
        node.play()
    }

    func pause() {
        node.pause()
        bed.pause()
    }

    /// After a call the system has stopped the engine and taken the audio, so both are taken back first.
    func resume() {
        guard engine.isRunning || startAgain() else { return }
        node.play()
        bed.play()
    }

    func queue(_ file: String) {
        queue(file, from: .zero)
    }

    func queue(_ file: String, from offset: Duration) {
        guard let file = self.file(file), start(with: file.processingFormat) else { return }
        let start = AVAudioFramePosition(offset / .seconds(1) * file.processingFormat.sampleRate)
        guard start < file.length else { return }
        bed.scheduleSegment(file, startingFrame: start, frameCount: AVAudioFrameCount(file.length - start), at: nil)
        if !bed.isPlaying {
            bed.play()
        }
    }

    func queueRest(_ duration: Duration) {
        let format = bed.outputFormat(forBus: 0)
        let frames = AVAudioFrameCount(duration / .seconds(1) * format.sampleRate)
        guard
            engine.isRunning, frames > 0,
            let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frames)
        else { return }
        // Silence that holds the place, so the next phase starts on time.
        buffer.frameLength = frames
        for channel in 0 ..< Int(format.channelCount) {
            buffer.floatChannelData?[channel].update(repeating: 0, count: Int(frames))
        }
        bed.scheduleBuffer(buffer, at: nil)
    }

    func clearTones() {
        bed.stop()
    }

    func doubleTap() {
        haptics.impactOccurred()
        Task { [haptics] in
            try? await Task.sleep(for: .milliseconds(150))
            haptics.impactOccurred()
        }
    }

    func stop() {
        node.stop()
    }

    func vibrate() {
        haptics.impactOccurred()
    }

    func release() {
        node.stop()
        bed.stop()
        engine.stop()
        isTaken = false
        do {
            try AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
        } catch {
            Self.logger.error("Couldn't hand the audio back: \(error)")
        }
    }

    func onInterruption(_ handler: @escaping @MainActor () -> Void) {
        interrupted = handler
    }

    private func startAgain() -> Bool {
        do {
            try AVAudioSession.sharedInstance().setActive(true)
            try engine.start()
            return true
        } catch {
            Self.logger.error("Couldn't start the audio again: \(error)")
            return false
        }
    }

    /// Takes the audio for the session the first time a line plays, then keeps the engine running between lines.
    private func start(with format: AVAudioFormat) -> Bool {
        if engine.isRunning {
            return true
        }
        do {
            try AVAudioSession.sharedInstance().setCategory(.playback, mode: .spokenAudio)
            try AVAudioSession.sharedInstance().setActive(true)
            engine.connect(node, to: engine.mainMixerNode, format: format)
            engine.connect(bed, to: engine.mainMixerNode, format: format)
            try engine.start()
            isTaken = true
            return true
        } catch {
            Self.logger.error("Couldn't start the voice: \(error)")
            return false
        }
    }

    private func file(_ clip: String) -> AVAudioFile? {
        if let file = files[clip] {
            return file
        }
        guard let url = Bundle.main.url(forResource: clip, withExtension: "m4a") else {
            Self.logger.error("No clip named \(clip)")
            return nil
        }
        do {
            let file = try AVAudioFile(forReading: url)
            files[clip] = file
            return file
        } catch {
            Self.logger.error("Couldn't read \(clip): \(error)")
            return nil
        }
    }

    private static let logger = Logger(subsystem: Bundle.main.bundleIdentifier ?? "LooseningWorry", category: "Tools")
}
