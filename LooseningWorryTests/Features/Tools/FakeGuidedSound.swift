import Foundation
@testable import LooseningWorry

/// Stands in for the voice, the ocean and the vibration: every clip lasts `clipLength` unless `clipLengths` says
/// otherwise, and what was asked for is kept in order.
@MainActor
final class FakeGuidedSound: GuidedSound {
    enum Call: Equatable {
        case play(String), pause, resume, stop, vibrate, doubleTap, queue(String), queueFrom(String, Duration)
        case rest(Duration), clearTones
    }

    var clipLength = Duration.seconds(4)
    var clipLengths: [String: Duration] = [:]
    private(set) var calls: [Call] = []

    /// Just the clips played, in order.
    var played: [String] {
        calls.compactMap {
            if case let .play(clip) = $0 {
                clip
            } else {
                nil
            }
        }
    }

    func length(of clip: String) -> Duration {
        clipLengths[clip] ?? clipLength
    }

    /// Just the ocean and chime files queued, in order.
    var queued: [String] {
        calls.compactMap {
            if case let .queue(file) = $0 {
                file
            } else {
                nil
            }
        }
    }

    /// Whether the audio can start; `false` as if the system refused it.
    var canStart = true
    /// Whether the audio is running, from the first line played or `prepare()` until it's let go.
    private(set) var isActive = false

    func prepare() {
        isActive = canStart
    }

    func play(_ clip: String) {
        calls.append(.play(clip))
        isActive = canStart
    }

    func pause() {
        calls.append(.pause)
    }

    func resume() {
        calls.append(.resume)
        isActive = canStart
    }

    func stop() {
        calls.append(.stop)
    }

    func vibrate() {
        calls.append(.vibrate)
    }

    func doubleTap() {
        calls.append(.doubleTap)
    }

    func queue(_ file: String) {
        calls.append(.queue(file))
        isActive = canStart
    }

    func queue(_ file: String, from offset: Duration) {
        calls.append(.queueFrom(file, offset))
        isActive = canStart
    }

    func queueRest(_ duration: Duration) {
        calls.append(.rest(duration))
    }

    func clearTones() {
        calls.append(.clearTones)
    }

    func forgetCalls() {
        calls = []
    }

    func release() {
        isActive = false
    }

    private var interrupted: (@MainActor () -> Void)?

    func onInterruption(_ handler: @escaping @MainActor () -> Void) {
        interrupted = handler
    }

    /// As if the headphones were unplugged or a call came in.
    func interrupt() {
        interrupted?()
    }
}
