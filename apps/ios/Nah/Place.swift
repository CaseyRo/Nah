import CoreLocation
import MapKit

/// A spot as it is shared: words only.
nonisolated struct Spot: Hashable {
    let name: String
    let area: String?
}

/// Where the person is, as words for the composer's place (Casey, 2026-12-22). The phone is asked once per composer, Apple's lookup turns
/// the coordinate into a name, and the coordinate is dropped here: nothing but the words leaves this file.
enum Place {
    /// Nil when location is refused or off, or the lookup fails: the person types a place, or posts without one.
    static func here() async -> String? {
        #if DEBUG
        // `-demoPlace "Prenzlauer Berg"` stands in for the phone's location; `-demoPlace ""` finds nothing, so a UI test never meets the permission alert.
        if let demo = UserDefaults.standard.string(forKey: "demoPlace") { return demo.nilIfEmpty }
        #endif
        guard let position = await location() else { return nil }
        return await hood(position)?.name
    }

    /// The neighbourhood of a position, with its city.
    private static func hood(_ position: CLLocation) async -> Spot? {
        guard let item = try? await MKReverseGeocodingRequest(location: position)?.mapItems.first,
              let name = Self.name(of: item, precise: position.horizontalAccuracy < 1000) else { return nil }
        let city = item.addressRepresentations?.cityName
        return Spot(name: name, area: city == name ? nil : city)
    }

    private static func name(of item: MKMapItem, precise: Bool) -> String? {
        // shortcut: MapKit has no replacement for the deprecated placemark's district, move over when it gets one.
        name(short: item.address?.shortAddress, full: item.address?.fullAddress, city: item.addressRepresentations?.cityName, street: item.placemark.thoroughfare,
             district: item.placemark.subLocality, precise: precise)
    }

    /// A point of interest or a search result as words: its own name, and its neighbourhood and city.
    private static func spot(_ item: MKMapItem) -> Spot? {
        guard let name = item.name?.nilIfEmpty else { return nil }
        let parts = [Self.name(of: item, precise: true), item.addressRepresentations?.cityName].compactMap { $0 }.filter { $0 != name }
        return Spot(name: name, area: NSOrderedSet(array: parts).array.compactMap { $0 as? String }.joined(separator: ", ").nilIfEmpty)
    }

    /// One of each, in the order given, `limit` at most.
    nonisolated static func unique(_ spots: [Spot], limit: Int = .max) -> [Spot] {
        var seen = Set<String>()
        return Array(spots.filter { seen.insert("\($0.name)|\($0.area ?? "")".lowercased()).inserted }.prefix(limit))
    }

    /// Lookup results with their distances: nearest first, no duplicates, eight at most.
    nonisolated static func nearest(_ found: [(spot: Spot, distance: Double)]) -> [Spot] {
        unique(found.sorted { $0.distance < $1.distance }.map(\.spot), limit: 8)
    }

    /// The composer's list: what was typed, as it stands, then what is around and what was found further that fits it.
    nonisolated static func rows(typed: String, around: [Spot], found: [Spot]) -> [Spot] {
        let words = typed.trimmed
        guard !words.isEmpty else { return around }
        let own = Spot(name: words, area: nil)
        return unique([own] + around.filter { $0.name.localizedStandardContains(words) } + found)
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
    /// and the name people use stands in the short address: "Prenzlauer Allee 194, Prenzlauer Berg, Berlin". A point of interest's short
    /// address leaves it out, and then it stands before the postcode in the full one: "..., Prenzlauer Berg, 10405 Berlin, Germany".
    /// A rough location (the person shares only an approximate one) is good for the city alone.
    nonisolated static func name(short: String?, full: String? = nil, city: String?, street: String?, district: String?, precise: Bool) -> String? {
        let parts = (short ?? "").components(separatedBy: ", ")
        let long = (full ?? "").components(separatedBy: ", ")
        let post = city.flatMap { city in long.lastIndex { $0.contains(city) && $0.contains(where: \.isNumber) } } ?? 0
        let hoods = [parts.count >= 3 && parts.last == city ? parts[parts.count - 2] : nil, post >= 2 ? long[post - 1] : nil]
        if precise, let hood = hoods.compactMap({ $0 }).first(where: { $0 != street && $0 != city && !$0.contains(where: \.isNumber) }) { return hood }
        return (precise ? district : nil) ?? city
    }

    /// One per spot composer: it asks the phone once and keeps the position to itself.
    final class Nearby {
        private var position: CLLocation?
        private var running: MKLocalSearch?
        #if DEBUG
        /// `-demoSpots YES` stands in for the lookup with six places in Berlin; with `-demoPlace` there is nothing beyond its words, so a test meets no alert and no network.
        private let demo = UserDefaults.standard.bool(forKey: "demoSpots") || UserDefaults.standard.string(forKey: "demoPlace") != nil
        #endif

        /// The neighbourhood first, then what is close by.
        func around() async -> [Spot] {
            #if DEBUG
            if UserDefaults.standard.bool(forKey: "demoSpots") {
                return [Spot(name: "Wedding", area: "Berlin")] + [("Plötzensee", "Wedding"), ("Volkspark Rehberge", "Wedding"), ("Café Pförtner", "Gesundbrunnen"), ("Westhafen", "Moabit"), ("Tempelhofer Feld", "Neukölln")]
                    .map { Spot(name: $0.0, area: "\($0.1), Berlin") }
            }
            if demo { return await Place.here().map { [Spot(name: $0, area: nil)] } ?? [] }
            #endif
            guard let here = await Place.location() else { return [] }
            position = here
            let request = MKLocalPointsOfInterestRequest(center: here.coordinate, radius: 400)
            request.pointOfInterestFilter = MKPointOfInterestFilter(including: [
                .amusementPark, .aquarium, .bakery, .beach, .brewery, .cafe, .fitnessCenter, .foodMarket, .library, .marina, .movieTheater, .museum,
                .musicVenue, .nationalPark, .nightlife, .park, .publicTransport, .restaurant, .stadium, .theater, .university, .winery, .zoo,
            ])
            async let hood = Place.hood(here)
            let items = (try? await MKLocalSearch(request: request).start().mapItems) ?? []
            let close = Place.nearest(items.compactMap { item in Place.spot(item).map { ($0, item.location.distance(from: here)) } })
            return Place.unique((await hood).map { [$0] + close.filter { [name = $0.name] in $0.name != name } } ?? close)
        }

        /// Further than what is around: the city and its edge, or anywhere when the person's position is unknown. A newer search cancels the one under way.
        func search(_ words: String) async -> [Spot] {
            running?.cancel()
            #if DEBUG
            if demo { return [] }
            #endif
            let request = MKLocalSearch.Request()
            request.naturalLanguageQuery = words
            if let position {  // a region alone is only a hint, and "cafe" in Prenzlauer Berg then finds Potsdam
                request.region = MKCoordinateRegion(center: position.coordinate, latitudinalMeters: 30_000, longitudinalMeters: 30_000)
                request.regionPriority = .required
            }
            let search = MKLocalSearch(request: request)
            running = search
            return Place.unique(((try? await search.start().mapItems) ?? []).compactMap(Place.spot), limit: 8)
        }
    }
}
