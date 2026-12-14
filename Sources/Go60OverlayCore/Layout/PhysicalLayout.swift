/// Where keys sit on the physical keyboard, in key units (1 = one key pitch).
public struct PhysicalLayout: Hashable, Sendable {
    public struct Point: Hashable, Sendable {
        public var x: Double
        public var y: Double

        public init(_ x: Double, _ y: Double) {
            self.x = x
            self.y = y
        }
    }

    public struct Key: Hashable, Sendable {
        /// Center of the key.
        public var center: Point
        /// Clockwise rotation in degrees (thumb keys).
        public var angle: Double
    }

    public struct Trackpad: Hashable, Sendable {
        public var center: Point
        public var diameter: Double
        public var label: String
    }

    public var keys: [Key]
    public var trackpads: [Trackpad]
    public var width: Double
    public var height: Double

    public static func layout(for model: KeyboardModel, keyCount: Int) -> PhysicalLayout {
        switch model {
        case .go60 where keyCount == 60: go60
        case .glove80 where keyCount == 80: glove80
        default: grid(keyCount: keyCount)
        }
    }

    // MARK: - Go60

    /// Measured from the MoErgo Layout Editor. The two outer columns sit half a key lower.
    public static let go60: PhysicalLayout = {
        var keys: [Key] = []
        for row in 0..<4 {
            for column in 0..<12 {
                if column < 6 {  // left hand, column 0 = outer (C6)
                    keys.append(Key(center: Point(Double(column) + 0.5, Double(row) + (column < 2 ? 1.0 : 0.5)), angle: 0))
                } else {  // right hand, column 6 = inner (C1)
                    let fromInner = column - 6
                    keys.append(Key(center: Point(12.0 + Double(fromInner), Double(row) + (fromInner >= 4 ? 1.0 : 0.5)),
                                    angle: 0))
                }
            }
        }
        for x in [2.5, 3.5, 4.5, 13.0, 14.0, 15.0] { keys.append(Key(center: Point(x, 4.5), angle: 0)) }
        let thumbs: [(Double, Double, Double)] = [
            (5.6, 4.7, 15), (6.65, 5.05, 25), (7.65, 5.62, 40),       // left T1, T2, T3
            (9.85, 5.62, -40), (10.85, 5.05, -25), (11.9, 4.7, -15),  // right T3, T2, T1
        ]
        keys += thumbs.map { Key(center: Point($0.0, $0.1), angle: $0.2) }
        return PhysicalLayout(
            keys: keys,
            trackpads: [Trackpad(center: Point(7.3, 3.2), diameter: 1.92, label: "SCROLL"),
                        Trackpad(center: Point(10.2, 3.2), diameter: 1.92, label: "MOVE")],
            width: 17.5, height: 6.45)
    }()

    // MARK: - Glove80

    /// Approximation of the Glove80's columnar stagger and thumb arcs, in ZMK key order:
    /// R1 5+5, R2–R4 6+6, R5 6 + 3 thumbs + 3 thumbs + 6, R6 5 + 3 thumbs + 3 thumbs + 5.
    public static let glove80: PhysicalLayout = {
        let stagger: [Double] = [0.55, 0.3, 0.05, -0.1, 0.05, 0.2]  // outer (C6) → inner (C1)
        let rightStart = 11.0
        func left(_ column: Int, _ row: Int) -> Key {  // column 0 = C6 (outer)
            Key(center: Point(Double(column) + 0.5, Double(row) + 0.5 + stagger[column]), angle: 0)
        }
        func right(_ fromInner: Int, _ row: Int) -> Key {  // fromInner 0 = C1
            Key(center: Point(rightStart + Double(fromInner) + 0.5, Double(row) + 0.5 + stagger[5 - fromInner]), angle: 0)
        }
        func thumb(_ x: Double, _ y: Double, _ angle: Double) -> Key { Key(center: Point(x, y), angle: angle) }
        let width = rightStart + 6
        func mirrored(_ key: Key) -> Key { Key(center: Point(width - key.center.x, key.center.y), angle: -key.angle) }

        let upperThumbs = [thumb(6.2, 5.7, 15), thumb(7.15, 6.05, 25), thumb(7.95, 6.6, 35)]  // T1–T3
        let lowerThumbs = [thumb(5.9, 6.75, 15), thumb(6.85, 7.1, 25), thumb(7.7, 7.65, 35)]  // T4–T6
        var keys: [Key] = []
        keys += (0..<5).map { left($0, 0) }
        keys += (1..<6).map { right($0, 0) }
        for row in 1...3 {
            keys += (0..<6).map { left($0, row) }
            keys += (0..<6).map { right($0, row) }
        }
        keys += (0..<6).map { left($0, 4) }
        keys += upperThumbs
        keys += upperThumbs.reversed().map(mirrored)
        keys += (0..<6).map { right($0, 4) }
        keys += (0..<5).map { left($0, 5) }
        keys += lowerThumbs
        keys += lowerThumbs.reversed().map(mirrored)
        keys += (1..<6).map { right($0, 5) }
        return PhysicalLayout(keys: keys, trackpads: [], width: width, height: 8.3)
    }()

    // MARK: - Fallback

    /// Any other keyboard: rows of twelve keys, split into two halves.
    public static func grid(keyCount: Int) -> PhysicalLayout {
        let keys = (0..<keyCount).map { index -> Key in
            let column = index % 12
            return Key(center: Point(Double(column < 6 ? column : column + 2) + 0.5, Double(index / 12) + 0.5), angle: 0)
        }
        let rows = (keyCount + 11) / 12
        return PhysicalLayout(keys: keys, trackpads: [], width: 14, height: Double(max(rows, 1)))
    }
}
