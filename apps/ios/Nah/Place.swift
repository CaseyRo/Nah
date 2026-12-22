import CoreLocation
import MapKit

/// Where the person is, as words for the composer's place (Casey, 2026-12-22). The phone is asked once per composer, Apple's lookup turns
/// the coordinate into a name, and the coordinate is dropped here: nothing but the words leaves this file.
enum Place {
    /// Nil when location is refused or off, or the lookup fails: the person types a place, or posts without one.
    static func here() async -> String? {
        #if DEBUG
        // `-demoPlace "Prenzlauer Berg"` stands in for the phone's location; `-demoPlace ""` finds nothing, so a UI test never meets the permission alert.
        if let demo = UserDefaults.standard.string(forKey: "demoPlace") { return demo.nilIfEmpty }
        #endif
        guard let spot = await location(), let item = try? await MKReverseGeocodingRequest(location: spot)?.mapItems.first else { return nil }
        // shortcut: MapKit has no replacement for the deprecated placemark's district, move over when it gets one.
        return name(short: item.address?.shortAddress, city: item.addressRepresentations?.cityName, street: item.placemark.thoroughfare,
                    district: item.placemark.subLocality, precise: spot.horizontalAccuracy < 1000)
    }

    /// The first update asks for permission when it has not been asked for yet.
    private static func location() async -> CLLocation? {
        do {
            for try await update in CLLocationUpdate.liveUpdates() {
                if update.authorizationDenied || update.authorizationDeniedGlobally || update.authorizationRestricted { return nil }
                if let spot = update.location, spot.timestamp.timeIntervalSinceNow > -300 { return spot }  // not where the phone was an hour ago
            }
        } catch {}
        return nil
    }

    /// The neighbourhood, else the district, else the city; never a street or a house number. Berlin's district is the borough ("Pankow"),
    /// and the name people use stands only in the short address: "Prenzlauer Allee 194, Prenzlauer Berg, Berlin".
    /// A rough location (the person shares only an approximate one) is good for the city alone.
    nonisolated static func name(short: String?, city: String?, street: String?, district: String?, precise: Bool) -> String? {
        let parts = (short ?? "").components(separatedBy: ", ")
        if precise, parts.count >= 3, parts.last == city, let hood = parts.dropLast().last,
           hood != street, !hood.contains(where: \.isNumber) { return hood }
        return (precise ? district : nil) ?? city
    }
}
