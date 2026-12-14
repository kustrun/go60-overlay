/// Detects two quick taps of a modifier key (Option by default) with no other key in between.
public struct DoubleTapDetector: Sendable {
    public var modifier: Modifier
    public var maxTapDuration = 0.3
    public var maxGap = 0.45

    private var downAt: Double?
    private var lastTapAt: Double?

    public init(modifier: Modifier = .option) { self.modifier = modifier }

    /// Returns true when this event completes a double tap.
    public mutating func handle(_ event: InputEvent) -> Bool {
        switch event.kind {
        case .keyDown, .systemDefined:
            reset()
            return false
        case .keyUp:
            return false
        case .flagsChanged:
            guard let (key, isDown) = event.modifierTransition, key.modifier == modifier else {
                reset()
                return false
            }
            if isDown {
                let othersHeld = !event.modifiers.subtracting([modifier]).isEmpty
                downAt = othersHeld ? nil : event.timestamp
                return false
            }
            guard let down = downAt else { return false }
            downAt = nil
            guard event.timestamp - down < maxTapDuration else {
                lastTapAt = nil
                return false
            }
            if let last = lastTapAt, event.timestamp - last < maxGap {
                lastTapAt = nil
                return true
            }
            lastTapAt = event.timestamp
            return false
        }
    }

    private mutating func reset() {
        downAt = nil
        lastTapAt = nil
    }
}
