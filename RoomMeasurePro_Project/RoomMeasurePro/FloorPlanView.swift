import UIKit

final class FloorPlanView: UIView {
    struct RectShape { let rect: CGRect; let color: UIColor }
    var planeRects: [RectShape] = [] { didSet { setNeedsDisplay() } }
    var openings: [Opening] = [] { didSet { setNeedsDisplay() } }
    var scaleLabel: String = "" { didSet { setNeedsDisplay() } }
    
    override func draw(_ rect: CGRect) {
        super.draw(rect)
        guard let ctx = UIGraphicsGetCurrentContext() else { return }
        ctx.setFillColor(UIColor.systemBackground.cgColor)
        ctx.fill(bounds)
        for shape in planeRects {
            ctx.setStrokeColor(shape.color.withAlphaComponent(0.9).cgColor)
            ctx.setLineWidth(1.0)
            ctx.stroke(shape.rect)
        }
        for opening in openings {
            let r = CGRect(x: min(opening.startX, opening.endX), y: opening.y, width: abs(opening.endX - opening.startX), height: 8)
            UIColor.systemRed.setFill(); UIBezierPath(rect: r).fill()
            let label = String(format: "%.2f m", opening.widthMeters)
            let attrs: [NSAttributedString.Key: Any] = [.font: UIFont.systemFont(ofSize: 11, weight: .medium), .foregroundColor: UIColor.label]
            let size = (label as NSString).size(withAttributes: attrs)
            let labelRect = CGRect(x: r.midX - size.width/2, y: r.minY - size.height - 2, width: size.width, height: size.height)
            (label as NSString).draw(in: labelRect, withAttributes: attrs)
        }
        if !scaleLabel.isEmpty {
            let attrs: [NSAttributedString.Key: Any] = [.font: UIFont.systemFont(ofSize: 11), .foregroundColor: UIColor.secondaryLabel]
            (scaleLabel as NSString).draw(at: CGPoint(x: 8, y: 8), withAttributes: attrs)
        }
    }
}
