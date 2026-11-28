import Foundation
@testable import LooseningWorry

/// Stands in for the voice and the vibration: every clip lasts `clipLength`, and what was asked for is kept in order.
@MainActor
final class FakeCuriousVoice: CuriousVoice {
    enum Call: Equatable {
        case play(String), pause, resume, stop, vibrate
    }

    var clipLength = Duration.seconds(4)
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

    func length(of _: String) -> Duration {
        clipLength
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
