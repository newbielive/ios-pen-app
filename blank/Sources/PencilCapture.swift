import SwiftUI

struct PencilCaptureRepresentable: UIViewRepresentable {
    var absoluteMode: Bool
    var areaNorm: CGRect                       // active area as fractions (0-1) of the view
    var onDelta: (CGFloat, CGFloat) -> Void
    var onAbsolute: (Double, Double) -> Void

    func makeUIView(context: Context) -> PencilCaptureUIView {
        let view = PencilCaptureUIView()
        view.backgroundColor = .clear
        return view
    }

    func updateUIView(_ uiView: PencilCaptureUIView, context: Context) {
        uiView.absoluteMode = absoluteMode
        uiView.areaNorm = areaNorm
        uiView.onDelta = onDelta
        uiView.onAbsolute = onAbsolute
    }
}

class PencilCaptureUIView: UIView {
    var absoluteMode = false
    var areaNorm = CGRect(x: 0, y: 0, width: 1, height: 1)
    var onDelta: ((CGFloat, CGFloat) -> Void)?
    var onAbsolute: ((Double, Double) -> Void)?
    private var lastPoint: CGPoint?

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = pencilTouch(in: touches) else { return }
        let point = touch.location(in: self)
        lastPoint = point
        if absoluteMode { sendAbsolute(point) }   // cursor jumps to the pencil
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = pencilTouch(in: touches) else { return }

        if absoluteMode {
            if let coalesced = event?.coalescedTouches(for: touch) {
                for t in coalesced { sendAbsolute(t.location(in: self)) }
            } else {
                sendAbsolute(touch.location(in: self))
            }
            if let predicted = event?.predictedTouches(for: touch)?.last {
                sendAbsolute(predicted.location(in: self))
            }
            return
        }

        // Trackpad mode (unchanged)
        if let coalesced = event?.coalescedTouches(for: touch) {
            for t in coalesced { processTouch(t) }
        } else {
            processTouch(touch)
        }
        if let predicted = event?.predictedTouches(for: touch)?.last {
            processTouch(predicted, isPrediction: true)
        }
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        if absoluteMode, let touch = pencilTouch(in: touches) {
            // Settle on the real final position, not a prediction
            sendAbsolute(touch.location(in: self))
        }
        lastPoint = nil
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        lastPoint = nil
    }

    private func sendAbsolute(_ p: CGPoint) {
        guard bounds.width > 0, bounds.height > 0 else { return }
        let area = CGRect(x: areaNorm.minX * bounds.width,
                          y: areaNorm.minY * bounds.height,
                          width: areaNorm.width * bounds.width,
                          height: areaNorm.height * bounds.height)
        guard area.width > 0, area.height > 0 else { return }
        let nx = min(max((p.x - area.minX) / area.width, 0), 1)
        let ny = min(max((p.y - area.minY) / area.height, 0), 1)
        onAbsolute?(Double(nx), Double(ny))
    }

    private func processTouch(_ touch: UITouch, isPrediction: Bool = false) {
        let point = touch.location(in: self)
        guard let last = lastPoint else {
            lastPoint = point
            return
        }
        onDelta?(point.x - last.x, point.y - last.y)
        if !isPrediction {
            lastPoint = point
        }
    }

    private func pencilTouch(in touches: Set<UITouch>) -> UITouch? {
        touches.first { $0.type == .pencil }
    }
}
