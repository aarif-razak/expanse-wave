import Foundation

struct DebugOutput: Sendable {
    var activeGesture: String?
    var gestureCount: Int?
    var lastResetReason: String?
    var wristSpeed: CGFloat?
}

struct DebugInfo: Sendable {
    var handShape: String = "None"
    var openness: CGFloat?
    var wristSpeed: CGFloat?
    var activeGesture: String?
    var gestureCount: Int?
    var lastResetReason: String?
}

nonisolated final class GestureCoordinator: @unchecked Sendable {
    let openClose = OpenCloseRecognizer()
    let swipe = SwipeRecognizer()
    let tap = TapRecognizer()
    let circle = CircleRecognizer()

    private var allRecognizers: [GestureRecognizing] {
        [openClose, swipe, tap, circle]
    }

    private var activeRecognizer: GestureRecognizing?
    private var lastCommandTime: TimeInterval?
    private var cooldownActive = false
    private var previousSnapshot: HandSnapshot?
    private var lastHandSeenTime: TimeInterval?
    private var _debugOutput = DebugOutput()
    private var _lastResetReason: String?

    var debugOutput: DebugOutput { _debugOutput }

    struct Output: Sendable {
        let event: GestureEvent?
        let progress: GestureProgress?
    }

    func process(_ snapshot: HandSnapshot) -> Output {
        defer { previousSnapshot = snapshot }

        let hasWrist = snapshot.position(of: .wrist) != nil

        // Compute wrist speed for routing and debug
        let wristSpeed: CGFloat? = previousSnapshot.flatMap {
            HandAnalysis.wristSpeed(current: snapshot, previous: $0)
        }
        _debugOutput.wristSpeed = wristSpeed

        // Rule 10: dropout tolerance
        if !hasWrist {
            if let lastSeen = lastHandSeenTime {
                let gap = snapshot.timestamp - lastSeen
                if gap > GestureConfig.dropoutTolerance {
                    _lastResetReason = "Hand lost (\(String(format: "%.2f", gap))s)"
                    resetAll(except: nil)
                    activeRecognizer = nil
                    lastHandSeenTime = nil
                }
            }
            updateDebugActive()
            return Output(event: nil, progress: nil)
        }

        lastHandSeenTime = snapshot.timestamp

        // Cooldown
        if cooldownActive, let lastTime = lastCommandTime {
            let elapsed = snapshot.timestamp - lastTime
            if elapsed < GestureConfig.cooldownDuration {
                updateDebugActive()
                return Output(event: nil, progress: nil)
            }
            if let speed = wristSpeed, speed > GestureConfig.wristStillMaxSpeed {
                updateDebugActive()
                return Output(event: nil, progress: nil)
            }
            cooldownActive = false
        }

        let wristStill = wristSpeed.map { $0 < GestureConfig.wristStillMaxSpeed } ?? true
        let wristMovingFast = wristSpeed.map { $0 >= GestureConfig.wristMovingMinSpeed } ?? false

        // Rule 8: if a recognizer is active, keep feeding only it
        if let active = activeRecognizer {
            let output = active.process(snapshot)
            if let event = output.event {
                triggerCooldown(at: event.timestamp)
                updateDebugActive()
                return Output(event: event, progress: nil)
            }
            if !output.isActive {
                _lastResetReason = "Gesture timed out"
                activeRecognizer = nil
            }
            updateDebugActive()
            return Output(event: nil, progress: output.progress)
        }

        // No recognizer active — route by hand shape
        let isOpen = HandAnalysis.isRelaxedOpenHand(snapshot)
        let isPointing = HandAnalysis.isPointingHand(snapshot)

        var candidateOutput: GestureRecognizerOutput?
        var candidateRecognizer: GestureRecognizing?

        // Swipe: needs open hand. Feed it even when wrist is still so it can
        // track the hand between strokes. The recognizer itself checks speed.
        if isOpen && !isPointing {
            let output = swipe.process(snapshot)
            if let event = output.event {
                triggerCooldown(at: event.timestamp)
                resetAll(except: swipe)
                updateDebugActive()
                return Output(event: event, progress: nil)
            }
            if output.isActive {
                candidateOutput = output
                candidateRecognizer = swipe
            }
        }

        // Open/close: needs still wrist, not a pointing hand, and wrist must
        // not be moving quickly. Don't start open/close if swipe is in progress.
        // Open/close never becomes the activeRecognizer — its routing conditions
        // (still wrist) naturally prevent it from receiving frames during a swipe.
        if wristStill && !wristMovingFast && !isPointing && candidateRecognizer !== swipe {
            let state = HandAnalysis.handState(snapshot)
            if state != .indeterminate {
                let output = openClose.process(snapshot)
                if let event = output.event {
                    triggerCooldown(at: event.timestamp)
                    updateDebugActive()
                    return Output(event: event, progress: nil)
                }
                if output.isActive && candidateRecognizer == nil {
                    candidateOutput = output
                    // Don't set candidateRecognizer to openClose — let routing
                    // decide each frame, so swipe can take over when wrist moves
                }
            }
        }

        // Tap: needs pointing hand
        if isPointing {
            let output = tap.process(snapshot)
            if let event = output.event {
                triggerCooldown(at: event.timestamp)
                resetAll(except: tap)
                updateDebugActive()
                return Output(event: event, progress: nil)
            }
            if output.isActive {
                candidateOutput = output
                candidateRecognizer = tap
            }
        }

        // Circle: needs pointing hand
        if isPointing {
            let output = circle.process(snapshot)
            if let event = output.event {
                triggerCooldown(at: event.timestamp)
                resetAll(except: circle)
                updateDebugActive()
                return Output(event: event, progress: nil)
            }
            if output.isActive && candidateRecognizer == nil {
                candidateOutput = output
                candidateRecognizer = circle
            }
        }

        if let recognizer = candidateRecognizer {
            activeRecognizer = recognizer
            resetAll(except: recognizer)
        }

        updateDebugActive()
        return Output(event: candidateOutput?.event, progress: candidateOutput?.progress)
    }

    func reset() {
        for r in allRecognizers { r.reset() }
        activeRecognizer = nil
        cooldownActive = false
        lastCommandTime = nil
        previousSnapshot = nil
        lastHandSeenTime = nil
        _lastResetReason = nil
        _debugOutput = DebugOutput()
    }

    private func triggerCooldown(at time: TimeInterval) {
        lastCommandTime = time
        cooldownActive = true
        _lastResetReason = "Cooldown"
        resetAll(except: nil)
        activeRecognizer = nil
    }

    private func resetAll(except keeper: GestureRecognizing?) {
        for r in allRecognizers where r !== keeper {
            r.reset()
        }
    }

    private func updateDebugActive() {
        if let active = activeRecognizer {
            switch active {
            case is OpenCloseRecognizer: _debugOutput.activeGesture = "Open/Close"
            case is SwipeRecognizer: _debugOutput.activeGesture = "Swipe"
            case is TapRecognizer: _debugOutput.activeGesture = "Tap"
            case is CircleRecognizer: _debugOutput.activeGesture = "Circle"
            default: _debugOutput.activeGesture = "Unknown"
            }
        } else {
            _debugOutput.activeGesture = nil
        }
        _debugOutput.lastResetReason = _lastResetReason
    }
}
