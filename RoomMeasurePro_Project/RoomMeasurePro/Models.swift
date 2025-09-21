import Foundation
import ARKit

struct ScannedPlane: Identifiable {
    let id = UUID()
    let anchorIdentifier: UUID
    let classification: Classification
    let center: SIMD3<Float>
    let extent: SIMD3<Float>
    let alignment: ARPlaneAnchor.Alignment
    
    enum Classification: String { case floor, wall, ceiling, unknown }
    
    init(anchor: ARPlaneAnchor) {
        self.anchorIdentifier = anchor.identifier
        self.center = anchor.center
        self.extent = anchor.extent
        self.alignment = anchor.alignment
        switch anchor.alignment {
        case .horizontal:
            if anchor.center.y < -0.5 { self.classification = .floor }
            else if anchor.center.y > 0.5 { self.classification = .ceiling }
            else { self.classification = .floor }
        case .vertical: self.classification = .wall
        @unknown default: self.classification = .unknown
        }
    }
}

struct Opening: Identifiable {
    let id = UUID()
    let startX: CGFloat
    let endX: CGFloat
    let y: CGFloat
    var widthMeters: CGFloat
}
