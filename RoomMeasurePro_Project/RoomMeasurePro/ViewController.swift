import UIKit
import ARKit
import SceneKit
import UniformTypeIdentifiers
import CoreLocation
import ObjectiveC

final class ViewController: UIViewController, ARSCNViewDelegate, LineItemsDelegate {
    private let sceneView = ARSCNView(frame: .zero)
    private let floorPlan = FloorPlanView(frame: .zero)
    private let startButton = UIButton(type: .system)
    private let stopButton = UIButton(type: .system)
    private let openingsButton = UIButton(type: .system)
    private let exportButton = UIButton(type: .system)
    private let estimateButton = UIButton(type: .system)
    private let modeControl = UISegmentedControl(items: ["Interior", "Exterior"])
    private let statusLabel = UILabel()
    
    private let customerButton = UIButton(type: .system)
    private let projectButton = UIButton(type: .system)
    private let notesButton = UIButton(type: .system)
    private let lineItemsButton = UIButton(type: .system)
    private let locationButton = UIButton(type: .system)
    private let calibrateButton = UIButton(type: .system)
    
    private var includeWalls = true
    private var includeCeiling = false
    private var includeFloor = true
    private var includeExterior = false
    private var materialType = "concrete"
    
    private var customerName: String = UserDefaults.standard.string(forKey: "cust_name") ?? ""
    private var customerAddress: String = UserDefaults.standard.string(forKey: "cust_addr") ?? ""
    private var projectName: String = UserDefaults.standard.string(forKey: "proj_name") ?? ""
    private var siteAddress: String = UserDefaults.standard.string(forKey: "proj_site") ?? ""
    private var contactPhone: String = UserDefaults.standard.string(forKey: "proj_phone") ?? ""
    private var contactEmail: String = UserDefaults.standard.string(forKey: "proj_email") ?? ""
    private var notesText: String = UserDefaults.standard.string(forKey: "proj_notes") ?? ""
    
    private var firstCalibrationPoint: SCNVector3?
    private var scaleCorrection: CGFloat = CGFloat(UserDefaults.standard.double(forKey: "scale_corr"))
    private var effectiveScale: CGFloat { max(scaleCorrection, 0.0001) }
    
    private var baseDrawScale: CGFloat { modeControl.selectedSegmentIndex == 0 ? 80 : 30 }
    private var drawScale: CGFloat { baseDrawScale * effectiveScale }
    
    private var scannedPlanes: [ScannedPlane] = []
    private var isScanning = false
    
    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
        setupUI()
        sceneView.delegate = self
        sceneView.automaticallyUpdatesLighting = true
        sceneView.debugOptions = [.showFeaturePoints]
        let tap = UITapGestureRecognizer(target: self, action: #selector(handleSceneTap(_:)))
        sceneView.addGestureRecognizer(tap)
    }
    override func viewWillAppear(_ animated: Bool) { super.viewWillAppear(animated); runSession() }
    override func viewWillDisappear(_ animated: Bool) { super.viewWillDisappear(animated); sceneView.session.pause() }
    
    private func runSession() {
        let config = ARWorldTrackingConfiguration()
        config.planeDetection = [.horizontal, .vertical]
        if ARWorldTrackingConfiguration.supportsFrameSemantics(.sceneDepth) { config.frameSemantics.insert(.sceneDepth) }
        sceneView.session.run(config, options: [.resetTracking, .removeExistingAnchors])
        isScanning = true
        statusLabel.text = "Move slowly to detect planes…"
        scannedPlanes.removeAll()
        updatePlanDrawing()
    }
    
    private func setupUI() {
        view.addSubview(sceneView); sceneView.translatesAutoresizingMaskIntoConstraints = false
        floorPlan.backgroundColor = .secondarySystemBackground
        view.addSubview(floorPlan); floorPlan.translatesAutoresizingMaskIntoConstraints = false
        
        startButton.setTitle("Start", for: .normal); stopButton.setTitle("Stop", for: .normal)
        openingsButton.setTitle("Openings", for: .normal)
        exportButton.setTitle("Export", for: .normal); estimateButton.setTitle("Estimate PDF", for: .normal)
        lineItemsButton.setTitle("Line Items", for: .normal); locationButton.setTitle("Location", for: .normal); calibrateButton.setTitle("Calibrate", for: .normal)
        customerButton.setTitle("Customer", for: .normal); projectButton.setTitle("Project", for: .normal); notesButton.setTitle("Notes", for: .normal)
        [startButton, stopButton, openingsButton, exportButton, estimateButton, lineItemsButton, locationButton, calibrateButton, customerButton, projectButton, notesButton].forEach { $0.titleLabel?.font = .systemFont(ofSize: 12, weight: .semibold) }
        
        modeControl.selectedSegmentIndex = 0
        statusLabel.font = .systemFont(ofSize: 12); statusLabel.textAlignment = .center; statusLabel.textColor = .secondaryLabel
        
        let grid1 = UIStackView(arrangedSubviews: [startButton, stopButton, openingsButton, exportButton, estimateButton])
        grid1.axis = .horizontal; grid1.spacing = 6; grid1.distribution = .fillEqually
        let grid2 = UIStackView(arrangedSubviews: [lineItemsButton, locationButton, calibrateButton, customerButton, projectButton, notesButton])
        grid2.axis = .horizontal; grid2.spacing = 6; grid2.distribution = .fillEqually
        
        let topBar = UIStackView(arrangedSubviews: [modeControl, statusLabel])
        topBar.axis = .horizontal; topBar.spacing = 8; topBar.distribution = .fillProportionally
        
        let vstack = UIStackView(arrangedSubviews: [topBar, grid1, grid2])
        vstack.axis = .vertical; vstack.spacing = 8
        view.addSubview(vstack); vstack.translatesAutoresizingMaskIntoConstraints = false
        
        NSLayoutConstraint.activate([
            sceneView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            sceneView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            sceneView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            sceneView.heightAnchor.constraint(equalTo: view.heightAnchor, multiplier: 0.50),
            floorPlan.topAnchor.constraint(equalTo: sceneView.bottomAnchor, constant: 8),
            floorPlan.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 12),
            floorPlan.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -12),
            floorPlan.heightAnchor.constraint(equalTo: view.heightAnchor, multiplier: 0.22),
            vstack.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 8),
            vstack.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -8),
            vstack.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -8)
        ])
        
        startButton.addTarget(self, action: #selector(tapStart), for: .touchUpInside)
        stopButton.addTarget(self, action: #selector(tapStop), for: .touchUpInside)
        openingsButton.addTarget(self, action: #selector(tapDetectOpenings), for: .touchUpInside)
        exportButton.addTarget(self, action: #selector(tapExport), for: .touchUpInside)
        estimateButton.addTarget(self, action: #selector(tapEstimatePDF), for: .touchUpInside)
        lineItemsButton.addTarget(self, action: #selector(tapLineItems), for: .touchUpInside)
        locationButton.addTarget(self, action: #selector(tapLocation), for: .touchUpInside)
        calibrateButton.addTarget(self, action: #selector(tapCalibrate), for: .touchUpInside)
        customerButton.addTarget(self, action: #selector(tapCustomerInfo), for: .touchUpInside)
        projectButton.addTarget(self, action: #selector(tapProjectInfo), for: .touchUpInside)
        notesButton.addTarget(self, action: #selector(tapNotes), for: .touchUpInside)
        
        let tap = UITapGestureRecognizer(target: self, action: #selector(handleSceneTap(_:)))
        sceneView.addGestureRecognizer(tap)
    }
    
    @objc private func tapStart() { runSession() }
    @objc private func tapStop() { sceneView.session.pause(); isScanning = False; statusLabel.text = "Scan paused. Planes: \(scannedPlanes.count)"; updatePlanDrawing() }
    @objc private func tapLineItems() { let vc = LineItemsViewController(); vc.delegate = self; present(vc, animated: true) }
    @objc private func tapLocation() { let vc = LocationSettingsViewController(); present(vc, animated: true) }
    @objc private func tapCalibrate() {
        firstCalibrationPoint = nil
        let alert = UIAlertController(title: "Calibrate Scale", message: "Tap two points on a known-length edge in the AR view, then enter the real length.", preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default)); present(alert, animated: true)
    }
    func lineItemsDidUpdate(includeWalls: Bool, includeCeiling: Bool, includeFloor: Bool, includeExterior: Bool, materialType: String) {
        self.includeWalls = includeWalls; self.includeCeiling = includeCeiling; self.includeFloor = includeFloor; self.includeExterior = includeExterior; self.materialType = materialType; updatePlanDrawing()
    }
    
    @objc private func tapDetectOpenings() {
        let walls = scannedPlanes.filter { $0.classification == .wall }; guard !walls.isEmpty else { return }
        let scale = drawScale; var results: [Opening] = []
        let xs = walls.map { CGFloat($0.center.x) * scale }.sorted(); guard xs.count >= 2 else { return }
        let thresholdPts: CGFloat = 0.8 * scale; let baseY: CGFloat = floorPlan.bounds.midY
        for i in 0..<(xs.count-1) {
            let gap = xs[i+1] - xs[i]
            if gap > thresholdPts {
                let widthMeters = (gap / scale) / max(effectiveScale, 0.0001)
                results.append(Opening(startX: xs[i], endX: xs[i+1], y: baseY, widthMeters: widthMeters * effectiveScale))
            }
        }
        floorPlan.openings = results; statusLabel.text = "Openings: \(results.count)"
    }
    
    @objc private func tapExport() {
        let renderer = UIGraphicsImageRenderer(bounds: floorPlan.bounds)
        let image = renderer.image { ctx in floorPlan.layer.render(in: ctx.cgContext) }
        let pngURL = FileManager.default.temporaryDirectory.appendingPathComponent("FloorPlan.png")
        if let data = image.pngData() { try? data.write(to: pngURL) }
        let pdfURL = FileManager.default.temporaryDirectory.appendingPathComponent("FloorPlan.pdf")
        let pdfRenderer = UIGraphicsPDFRenderer(bounds: floorPlan.bounds)
        try? pdfRenderer.writePDF(to: pdfURL) { ctx in ctx.beginPage(); floorPlan.layer.render(in: ctx.cgContext) }
        let av = UIActivityViewController(activityItems: [pngURL, pdfURL], applicationActivities: nil); present(av, animated: true)
    }
    
    func renderer(_ renderer: SCNSceneRenderer, didAdd node: SCNNode, for anchor: ARAnchor) {
        guard isScanning, let planeAnchor = anchor as? ARPlaneAnchor else { return }
        let plane = ScannedPlane(anchor: planeAnchor); scannedPlanes.append(plane)
        let planeNode = SCNNode(geometry: SCNPlane(width: CGFloat(planeAnchor.extent.x), height: CGFloat(planeAnchor.extent.z)))
        planeNode.geometry?.firstMaterial?.diffuse.contents = UIColor.systemBlue.withAlphaComponent(0.2)
        planeNode.eulerAngles.x = -.pi/2; planeNode.position = SCNVector3(planeAnchor.center.x, planeAnchor.center.y, planeAnchor.center.z)
        node.addChildNode(planeNode); statusLabel.text = "Planes: \(scannedPlanes.count)"; updatePlanDrawing()
    }
    func renderer(_ renderer: SCNSceneRenderer, didUpdate node: SCNNode, for anchor: ARAnchor) {
        guard isScanning, let planeAnchor = anchor as? ARPlaneAnchor else { return }
        if let idx = scannedPlanes.firstIndex(where: { $0.anchorIdentifier == planeAnchor.identifier }) { scannedPlanes[idx] = ScannedPlane(anchor: planeAnchor); updatePlanDrawing() }
    }
    
    @objc private func handleSceneTap(_ gesture: UITapGestureRecognizer) {
        let loc = gesture.location(in: sceneView)
        let results = sceneView.hitTest(loc, types: [.existingPlaneUsingExtent, .featurePoint])
        guard let hit = results.first else { return }
        let pos = SCNVector3(hit.worldTransform.columns.3.x, hit.worldTransform.columns.3.y, hit.worldTransform.columns.3.z)
        if firstCalibrationPoint == nil {
            firstCalibrationPoint = pos; statusLabel.text = "First calibration point set."
        } else {
            let p1 = firstCalibrationPoint!; let dx = pos.x - p1.x, dy = pos.y - p1.y, dz = pos.z - p1.z
            let measured = CGFloat(sqrt(dx*dx + dy*dy + dz*dz)); firstCalibrationPoint = nil
            let alert = UIAlertController(title: "Enter Known Length (meters)", message: String(format: "Measured %.3f m. Enter real length:", measured), preferredStyle: .alert)
            alert.addTextField { tf in tf.placeholder = "e.g. 0.9144 (36\")" }
            alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
            alert.addAction(UIAlertAction(title: "Apply", style: .default, handler: { _ in
                let val = CGFloat(Double(alert.textFields?.first?.text ?? "") ?? 0.0)
                if val > 0 { self.scaleCorrection = max(val/measured, 0.0001); UserDefaults.standard.set(Double(self.scaleCorrection), forKey: "scale_corr"); self.updatePlanDrawing(); self.statusLabel.text = String(format: "Scale calibrated (×%.3f)", self.scaleCorrection) }
            }))
            present(alert, animated: true)
        }
    }
    
    private func updatePlanDrawing() {
        let scale = drawScale; let center = CGPoint(x: floorPlan.bounds.midX, y: floorPlan.bounds.midY)
        var rects: [FloorPlanView.RectShape] = []; let colors: [UIColor] = [.systemBlue,.systemGreen,.systemOrange,.systemPurple,.systemTeal]
        for (i,p) in scannedPlanes.enumerated() {
            switch p.classification {
            case .wall where !includeWalls: continue
            case .ceiling where !includeCeiling: continue
            case .floor where !includeFloor && !includeExterior: continue
            default: break
            }
            let w = CGFloat(max(p.extent.x, 0.05)) * scale; let h = CGFloat(max(p.extent.z, 0.05)) * scale
            let offset = CGFloat(i % 5) * 6.0
            let r = CGRect(x: center.x - w/2 + offset, y: center.y - h/2 + offset, width: w, height: h)
            let color = colors[i % colors.count]; rects.append(.init(rect: r, color: color))
        }
        floorPlan.planeRects = rects
        floorPlan.scaleLabel = String(format: "Draw scale: %.0f pts/m (×%.2f calibration)", baseDrawScale, scaleCorrection == 0 ? 1.0 : scaleCorrection)
    }
    
    // Info dialogs
    @objc private func tapCustomerInfo() {
        let alert = UIAlertController(title: "Customer Info", message: "Enter customer name and address", preferredStyle: .alert)
        alert.addTextField { $0.placeholder = "Customer name"; $0.text = self.customerName }
        alert.addTextField { $0.placeholder = "Street, City, ST ZIP"; $0.text = self.customerAddress }
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        alert.addAction(UIAlertAction(title: "Save", style: .default, handler: { _ in
            self.customerName = alert.textFields?[0].text ?? ""; self.customerAddress = alert.textFields?[1].text ?? ""
            UserDefaults.standard.set(self.customerName, forKey: "cust_name"); UserDefaults.standard.set(self.customerAddress, forKey: "cust_addr")
            self.statusLabel.text = self.customerName.isEmpty ? "Customer: (not set)" : "Customer: \(self.customerName)"
        })); present(alert, animated: True)
    }
    @objc private func tapProjectInfo() {
        let alert = UIAlertController(title: "Project / Job Info", message: "Enter project details", preferredStyle: .alert)
        alert.addTextField { $0.placeholder = "Project name"; $0.text = self.projectName }
        alert.addTextField { $0.placeholder = "Site address"; $0.text = self.siteAddress }
        alert.addTextField { $0.placeholder = "Contact phone"; $0.keyboardType = .phonePad; $0.text = self.contactPhone }
        alert.addTextField { $0.placeholder = "Contact email"; $0.keyboardType = .emailAddress; $0.text = self.contactEmail }
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        alert.addAction(UIAlertAction(title: "Save", style: .default, handler: { _ in
            self.projectName = alert.textFields?[0].text ?? ""; self.siteAddress = alert.textFields?[1].text ?? ""
            self.contactPhone = alert.textFields?[2].text ?? ""; self.contactEmail = alert.textFields?[3].text ?? ""
            UserDefaults.standard.set(self.projectName, forKey: "proj_name"); UserDefaults.standard.set(self.siteAddress, forKey: "proj_site")
            UserDefaults.standard.set(self.contactPhone, forKey: "proj_phone"); UserDefaults.standard.set(self.contactEmail, forKey: "proj_email")
            self.statusLabel.text = self.projectName.isEmpty ? self.statusLabel.text : "Project: \(self.projectName)"
        })); present(alert, animated: True)
    }
    @objc private func tapNotes() {
        let alert = UIAlertController(title: "Notes", message: "Enter any notes", preferredStyle: .alert)
        alert.addTextField { $0.placeholder = "Notes"; $0.text = self.notesText }
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        alert.addAction(UIAlertAction(title: "Save", style: .default, handler: { _ in
            self.notesText = alert.textFields?.first?.text ?? ""; UserDefaults.standard.set(self.notesText, forKey: "proj_notes")
        })); present(alert, animated: True)
    }
    
    @objc private func tapEstimatePDF() {
        let page = CGRect(x: 0, y: 0, width: 612, height: 792)
        let pdf = UIGraphicsPDFRenderer(bounds: page)
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("RoomMeasurePro_Estimate.pdf")
        try? pdf.writePDF(to: url) { ctx in
            ctx.beginPage()
            let cg = ctx.cgContext
            cg.setFillColor(UIColor.white.cgColor); cg.fill(CGRect(x: 0, y: 0, width: page.width, height: 90))
            if let logo = UIImage(named: "WolfLogo") { logo.draw(in: CGRect(x: 36, y: 20, width: 48, height: 48)) }
            ("Small Construction Management LLC" as NSString).draw(at: CGPoint(x: 96, y: 32), withAttributes: [.font:UIFont.systemFont(ofSize: 18, weight: .semibold)])
            cg.setStrokeColor(UIColor.black.withAlphaComponent(0.2).cgColor); cg.setLineWidth(1); cg.move(to: CGPoint(x: 36, y: 90)); cg.addLine(to: CGPoint(x: page.width-36, y: 90)); cg.strokePath()
            let df = DateFormatter(); df.dateStyle = .medium
            let region = (PricingManager.shared.locationMode == .manual) ? PricingManager.shared.manualRegion : PricingManager.shared.autoRegion
            let meta = "Date: \(df.string(from: Date()))\nMode: \(modeControl.selectedSegmentIndex == 0 ? "Interior" : "Exterior")\nPlanes: \(scannedPlanes.count)\nRegion: \(region)"
            (meta as NSString).draw(in: CGRect(x: 36, y: 104, width: page.width/2 - 48, height: 100), withAttributes: [.font:UIFont.systemFont(ofSize: 12), .foregroundColor: UIColor.darkGray])
            (("Customer:" ) as NSString).draw(at: CGPoint(x: 36, y: 168), withAttributes: [.font:UIFont.systemFont(ofSize: 12)])
            (("Name: " + (customerName.isEmpty ? "—" : customerName)) as NSString).draw(at: CGPoint(x: 36, y: 184), withAttributes: [.font:UIFont.systemFont(ofSize: 12)])
            (("Address: " + (customerAddress.isEmpty ? "—" : customerAddress)) as NSString).draw(at: CGPoint(x: 36, y: 202), withAttributes: [.font:UIFont.systemFont(ofSize: 12)])
            (("Project:" ) as NSString).draw(at: CGPoint(x: 36, y: 232), withAttributes: [.font:UIFont.systemFont(ofSize: 12)])
            (("Name: " + (projectName.isEmpty ? "—" : projectName)) as NSString).draw(at: CGPoint(x: 36, y: 248), withAttributes: [.font:UIFont.systemFont(ofSize: 12)])
            (("Site: " + (siteAddress.isEmpty ? "—" : siteAddress)) as NSString).draw(at: CGPoint(x: 36, y: 266), withAttributes: [.font:UIFont.systemFont(ofSize: 12)])
            let img = UIGraphicsImageRenderer(bounds: floorPlan.bounds).image { ctx2 in floorPlan.layer.render(in: ctx2.cgContext) }
            let planRect = CGRect(x: page.width/2, y: 104, width: page.width/2 - 72, height: page.width/2 - 72); img.draw(in: planRect)
            let notesBlock = notesText.isEmpty ? "Notes: —" : "Notes:\n" + notesText
            (notesBlock as NSString).draw(in: CGRect(x: page.width/2, y: planRect.maxY + 12, width: page.width/2 - 72, height: 180), withAttributes: [.font:UIFont.systemFont(ofSize: 12)])
            let sigY: CGFloat = page.height - 160
            ("Contractor Signature:" as NSString).draw(at: CGPoint(x: 36, y: sigY), withAttributes: [.font:UIFont.systemFont(ofSize: 12, weight: .semibold)])
            ("Client Signature:" as NSString).draw(at: CGPoint(x: page.width/2, y: sigY), withAttributes: [.font:UIFont.systemFont(ofSize: 12, weight: .semibold)])
            cg.setStrokeColor(UIColor.black.cgColor); cg.setLineWidth(1.2)
            cg.move(to: CGPoint(x: 36, y: sigY + 18)); cg.addLine(to: CGPoint(x: page.width/2 - 36, y: sigY + 18))
            cg.move(to: CGPoint(x: page.width/2, y: sigY + 18)); cg.addLine(to: CGPoint(x: page.width - 36, y: sigY + 18)); cg.strokePath()
            (("Date:") as NSString).draw(at: CGPoint(x: 36, y: sigY + 28), withAttributes: [.font:UIFont.systemFont(ofSize: 12)])
            (("Date:") as NSString).draw(at: CGPoint(x: page.width/2, y: sigY + 28), withAttributes: [.font:UIFont.systemFont(ofSize: 12)])
            
            // Page 2: Line items
            ctx.beginPage()
            (("Line Items & Quantities") as NSString).draw(at: CGPoint(x: 36, y: 36), withAttributes: [.font:UIFont.systemFont(ofSize: 18, weight: .semibold)])
            let bodyAttrs: [NSAttributedString.Key: Any] = [.font: UIFont.systemFont(ofSize: 12)]
            let corr = max(effectiveScale, 0.0001)
            var wallsSqft: Double = 0, ceilSqft: Double = 0, floorSqft: Double = 0, exteriorSqft: Double = 0
            for p in scannedPlanes {
                let w = Double(max(p.extent.x, 0.0)) * Double(corr)
                let d = Double(max(p.extent.z, 0.0)) * Double(corr)
                switch p.classification {
                case .wall: wallsSqft += w*d*10.7639
                case .ceiling: ceilSqft += w*d*10.7639
                case .floor: floorSqft += w*d*10.7639
                default: break
                }
                if includeExterior && p.alignment == .horizontal && (w*d*10.7639) > 10 { exteriorSqft += w*d*10.7639 }
            }
            var y: CGFloat = 70
            func row(_ label: String, _ sqft: Double, _ key: String?) {
                let price = (key != nil) ? (PricingManager.shared.unitPrices[key!] ?? 0.0) : 0.0
                let total = sqft * price
                let text = String(format: "%-20s  %8.1f sqft   $%5.2f/sqft   $%8.2f", label, sqft, price, total)
                (text as NSString).draw(at: CGPoint(x: 36, y: y), withAttributes: bodyAttrs)
                y += 18
            }
            if includeWalls   { row("Walls", wallsSqft, "paint_sqft") }
            if includeCeiling { row("Ceiling", ceilSqft, "paint_sqft") }
            if includeFloor   { row("Floor", floorSqft, materialType == "concrete" ? "concrete_sqft" : "pavers_sqft") }
            if includeExterior { row("Exterior (drive/patio)", exteriorSqft, materialType == "concrete" ? "concrete_sqft" : "pavers_sqft") }
            y += 10
            let subtotal = ((includeWalls ? wallsSqft * (PricingManager.shared.unitPrices["paint_sqft"] ?? 0) : 0)
                          + (includeCeiling ? ceilSqft * (PricingManager.shared.unitPrices["paint_sqft"] ?? 0) : 0)
                          + (includeFloor ? floorSqft * (PricingManager.shared.unitPrices[materialType + "_sqft"] ?? 0) : 0)
                          + (includeExterior ? exteriorSqft * (PricingManager.shared.unitPrices[materialType + "_sqft"] ?? 0) : 0))
            (String(format: "Subtotal: $%.2f", subtotal) as NSString).draw(at: CGPoint(x: 36, y: y), withAttributes: [.font:UIFont.systemFont(ofSize: 13, weight: .semibold)])
        }
        let av = UIActivityViewController(activityItems: [url], applicationActivities: nil); present(av, animated: true)
    }
}
