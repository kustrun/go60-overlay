import Go60OverlayCore
import SwiftUI

/// The keyboard drawn in its physical shape, showing one layer.
struct KeyboardView: View {
    let keymap: Keymap
    let layer: Int
    var pressed: Set<Int> = []
    var highlighted: Int?
    let labels: KeyLabels

    static let unit: CGFloat = 50

    var body: some View {
        let layout = PhysicalLayout.layout(for: keymap.model, keyCount: keymap.keyCount)
        let bindings = keymap.layers[layer].bindings
        ZStack(alignment: .topLeading) {
            ForEach(layout.trackpads, id: \.self) { trackpad in
                TrackpadView(label: trackpad.label)
                    .frame(width: trackpad.diameter * Self.unit, height: trackpad.diameter * Self.unit)
                    .position(point(trackpad.center))
            }
            ForEach(Array(zip(bindings.indices, layout.keys)), id: \.0) { position, key in
                let own = bindings[position]
                let shown = keymap.effectiveBinding(layer: layer, position: position) ?? own
                KeyCapView(label: labels.label(for: shown.tap) ?? shown.label,
                           detail: shown.detail,
                           shifted: layer == 0 ? (labels.label(for: shown.tap, shifted: true) ?? shown.shiftedLabel) : nil,
                           style: style(position: position, binding: shown),
                           isDimmed: own.isTransparent && layer != 0)
                    .frame(width: Self.unit * 0.9, height: Self.unit * 0.9)
                    .rotationEffect(.degrees(key.angle))
                    .position(point(key.center))
            }
        }
        .frame(width: layout.width * Self.unit, height: layout.height * Self.unit)
    }

    private func point(_ p: PhysicalLayout.Point) -> CGPoint { CGPoint(x: p.x * Self.unit, y: p.y * Self.unit) }

    private func style(position: Int, binding: KeyBinding) -> KeyCapView.Style {
        if highlighted == position { return .highlighted }
        if pressed.contains(position) { return .pressed }
        return binding.isLayerKey ? .layer : .regular
    }
}

/// A flat, see-through key.
struct KeyCapView: View {
    enum Style { case regular, layer, pressed, highlighted }

    let label: String
    var detail: String?
    var shifted: String?
    var style = Style.regular
    var isDimmed = false

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 7, style: .continuous)
        VStack(spacing: 0) {
            if let shifted, shifted != label {
                Text(shifted).font(.system(size: 10, weight: .medium)).opacity(0.6)
            }
            Text(label)
                .font(.system(size: label.count > 3 ? 11 : 16, weight: .medium))
                .lineLimit(1)
                .minimumScaleFactor(0.5)
            if let detail {
                Text(detail).font(.system(size: 7.5, weight: .medium)).opacity(0.65)
                    .lineLimit(1).minimumScaleFactor(0.6)
            }
        }
        .padding(3)
        .foregroundStyle(style == .highlighted ? .black : .white.opacity(0.92))
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(shape.fill(fill))
        .overlay(shape.stroke(style == .highlighted ? .yellow : .white.opacity(0.18),
                              lineWidth: style == .highlighted ? 2 : 1))
        .opacity(isDimmed ? 0.4 : 1)
    }

    private var fill: Color {
        switch style {
        case .regular: .white.opacity(0.12)
        case .layer: Color(red: 0.2, green: 0.65, blue: 0.42).opacity(0.45)
        case .pressed: Color(red: 0.25, green: 0.55, blue: 1).opacity(0.85)
        case .highlighted: .yellow.opacity(0.6)
        }
    }
}

struct TrackpadView: View {
    let label: String

    var body: some View {
        VStack(spacing: 8) {
            Text(label).font(.system(size: 10, weight: .semibold)).tracking(1)
            Image(systemName: "computermouse").font(.system(size: 18))
        }
        .foregroundStyle(.white.opacity(0.45))
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Circle().fill(.white.opacity(0.07)))
        .overlay(Circle().stroke(.white.opacity(0.15)))
    }
}
