import UIKit

protocol LineItemsDelegate: AnyObject {
    func lineItemsDidUpdate(includeWalls: Bool, includeCeiling: Bool, includeFloor: Bool, includeExterior: Bool, materialType: String)
}

final class LineItemsViewController: UIViewController {
    weak var delegate: LineItemsDelegate?
    private let wallsSwitch = UISwitch()
    private let ceilingSwitch = UISwitch()
    private let floorSwitch = UISwitch()
    private let exteriorSwitch = UISwitch()
    private let materialControl = UISegmentedControl(items: ["Concrete", "Pavers"])
    private let saveButton = UIButton(type: .system)
    
    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
        
        let grid = UIStackView(); grid.axis = .vertical; grid.spacing = 12
        func row(_ title: String, _ control: UIView) -> UIStackView {
            let l = UILabel(); l.text = title
            let s = UIStackView(arrangedSubviews: [l, control])
            s.axis = .horizontal; s.distribution = .equalSpacing
            return s
        }
        grid.addArrangedSubview(row("Include Walls (sqft)", wallsSwitch))
        grid.addArrangedSubview(row("Include Ceiling (sqft)", ceilingSwitch))
        grid.addArrangedSubview(row("Include Floor (sqft)", floorSwitch))
        grid.addArrangedSubview(row("Exterior Objects (sqft)", exteriorSwitch))
        materialControl.selectedSegmentIndex = 0
        grid.addArrangedSubview(row("Material", materialControl))
        
        saveButton.setTitle("Apply", for: .normal)
        saveButton.addTarget(self, action: #selector(applyTapped), for: .touchUpInside)
        
        let v = UIStackView(arrangedSubviews: [grid, saveButton])
        v.axis = .vertical; v.spacing = 20
        v.translatesAutoresizingMaskIntoConstraints = False
        view.addSubview(v)
        NSLayoutConstraint.activate([
            v.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 20),
            v.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 20),
            v.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -20)
        ])
    }
    @objc private func applyTapped() {
        let mat = (materialControl.selectedSegmentIndex == 0) ? "concrete" : "pavers"
        delegate?.lineItemsDidUpdate(includeWalls: wallsSwitch.isOn,
                                     includeCeiling: ceilingSwitch.isOn,
                                     includeFloor: floorSwitch.isOn,
                                     includeExterior: exteriorSwitch.isOn,
                                     materialType: mat)
        dismiss(animated: true)
    }
}
