import UIKit

final class LocationSettingsViewController: UIViewController {
    private let modeControl = UISegmentedControl(items: ["Manual", "Automatic"])
    private let regionField = UITextField()
    private let applyButton = UIButton(type: .system)
    
    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
        
        modeControl.selectedSegmentIndex = (PricingManager.shared.locationMode == .manual) ? 0 : 1
        modeControl.addTarget(self, action: #selector(modeChanged), for: .valueChanged)
        
        regionField.placeholder = "City, ST (e.g., Orlando, FL)"
        regionField.borderStyle = .roundedRect
        regionField.text = PricingManager.shared.manualRegion
        
        applyButton.setTitle("Apply", for: .normal)
        applyButton.addTarget(self, action: #selector(applyTapped), for: .touchUpInside)
        
        let v = UIStackView(arrangedSubviews: [modeControl, regionField, applyButton])
        v.axis = .vertical; v.spacing = 12
        v.translatesAutoresizingMaskIntoConstraints = False
        view.addSubview(v)
        NSLayoutConstraint.activate([
            v.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 20),
            v.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 20),
            v.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -20)
        ])
        modeChanged()
    }
    @objc private func modeChanged() {
        let manual = (modeControl.selectedSegmentIndex == 0)
        regionField.isEnabled = manual
        PricingManager.shared.locationMode = manual ? .manual : .automatic
        if !manual { PricingManager.shared.requestAutoRegion() }
    }
    @objc private func applyTapped() {
        if modeControl.selectedSegmentIndex == 0 {
            let region = regionField.text ?? ""
            if !region.isEmpty { PricingManager.shared.manualRegion = region }
        }
        dismiss(animated: true)
    }
}
