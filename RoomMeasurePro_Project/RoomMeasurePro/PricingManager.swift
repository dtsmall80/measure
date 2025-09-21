import Foundation
import CoreLocation

final class PricingManager: NSObject, CLLocationManagerDelegate {
    static let shared = PricingManager()
    enum LocationMode { case manual, automatic }
    
    private let lm = CLLocationManager()
    private let geocoder = CLGeocoder()
    
    var locationMode: LocationMode {
        get { (UserDefaults.standard.string(forKey: "loc_mode") == "auto") ? .automatic : .manual }
        set { UserDefaults.standard.set(newValue == .automatic ? "auto" : "manual", forKey: "loc_mode") }
    }
    var manualRegion: String {
        get { UserDefaults.standard.string(forKey: "manual_region") ?? "Orlando, FL" }
        set { UserDefaults.standard.set(newValue, forKey: "manual_region") }
    }
    var autoRegion: String {
        get { UserDefaults.standard.string(forKey: "auto_region") ?? "Unknown" }
        set { UserDefaults.standard.set(newValue, forKey: "auto_region") }
    }
    
    private(set) var unitPrices: [String: Double] = [
        "concrete_sqft": 8.00,
        "pavers_sqft": 12.00,
        "stucco_sqft": 6.00,
        "paint_sqft": 1.50
    ]
    func setUnitPrice(key: String, value: Double) { unitPrices[key] = value }
    
    func requestAutoRegion() {
        lm.delegate = self
        lm.requestWhenInUseAuthorization()
        lm.startUpdatingLocation()
    }
    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let loc = locations.last else { return }
        geocoder.reverseGeocodeLocation(loc) { placemarks, _ in
            if let p = placemarks?.first {
                let city = p.locality ?? ""
                let state = p.administrativeArea ?? ""
                self.autoRegion = [city, state].filter{!$0.isEmpty}.joined(separator: ", ")
            }
        }
        lm.stopUpdatingLocation()
    }
}
