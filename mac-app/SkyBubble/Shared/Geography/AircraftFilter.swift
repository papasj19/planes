import Foundation

struct ProviderAircraftRecord: Codable, Hashable, Sendable {
    let id: String
    let callsign: String?
    let latitude: Double?
    let longitude: Double?
    let altitudeMeters: Double?
    let groundSpeedMetersPerSecond: Double?
    let headingDegrees: Double?
    let onGround: Bool?
    let lastContact: Date?

    func aircraftPosition() -> AircraftPosition? {
        guard let latitude, let longitude else {
            return nil
        }

        let coordinate = Coordinate(latitude: latitude, longitude: longitude)
        guard coordinate.isValid, !id.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return nil
        }

        return AircraftPosition(
            id: id,
            callsign: callsign,
            coordinate: coordinate,
            altitudeMeters: altitudeMeters?.isFinite == true ? altitudeMeters : nil,
            groundSpeedMetersPerSecond: groundSpeedMetersPerSecond?.isFinite == true ? groundSpeedMetersPerSecond : nil,
            headingDegrees: headingDegrees?.isFinite == true ? headingDegrees : nil,
            onGround: onGround,
            lastContact: lastContact
        )
    }
}

enum AircraftFilter {
    static func normalizedSnapshot(
        center: Coordinate,
        radiusKilometers: Double,
        observedAt: Date,
        fetchedAt: Date,
        records: [ProviderAircraftRecord],
        attribution: String,
        coverageNote: String?,
        options: AircraftFilterOptions = .unfiltered()
    ) throws -> FlightSnapshot {
        guard center.isValid, radiusKilometers.isFinite, radiusKilometers > 0 else {
            throw FlightDataError.invalidCoordinates
        }

        let aircraft = filter(
            records.compactMap { $0.aircraftPosition() },
            center: center,
            radiusKilometers: radiusKilometers,
            observedAt: observedAt,
            options: options
        )

        return FlightSnapshot(
            center: center,
            radiusKilometers: radiusKilometers,
            aircraft: aircraft,
            observedAt: observedAt,
            fetchedAt: fetchedAt,
            attribution: attribution,
            coverageNote: coverageNote
        )
    }

    static func filteredSnapshot(
        _ snapshot: FlightSnapshot,
        options: AircraftFilterOptions
    ) -> FlightSnapshot {
        let aircraft = filter(
            snapshot.aircraft,
            center: snapshot.center,
            radiusKilometers: snapshot.radiusKilometers,
            observedAt: snapshot.observedAt,
            options: options
        )

        return FlightSnapshot(
            center: snapshot.center,
            radiusKilometers: snapshot.radiusKilometers,
            aircraft: aircraft,
            observedAt: snapshot.observedAt,
            fetchedAt: snapshot.fetchedAt,
            attribution: snapshot.attribution,
            coverageNote: snapshot.coverageNote
        )
    }

    static func filter(
        _ aircraft: [AircraftPosition],
        center: Coordinate,
        radiusKilometers: Double,
        observedAt: Date,
        options: AircraftFilterOptions
    ) -> [AircraftPosition] {
        var byIdentifier: [String: AircraftPosition] = [:]

        for position in aircraft {
            guard position.coordinate.isValid else {
                continue
            }

            let distance = GeoCalculator.distanceKilometers(from: center, to: position.coordinate)
            guard distance <= radiusKilometers else {
                continue
            }

            if options.excludeGroundAircraft, position.onGround == true {
                continue
            }

            if let altitudeFilter = options.altitudeFilter, !altitudeFilter.contains(position.altitudeMeters) {
                continue
            }

            if let staleThreshold = options.staleThreshold {
                let contactDate = position.lastContact ?? observedAt
                guard options.referenceDate.timeIntervalSince(contactDate) <= staleThreshold else {
                    continue
                }
            }

            if let existing = byIdentifier[position.id] {
                let existingContact = existing.lastContact ?? .distantPast
                let newContact = position.lastContact ?? .distantPast
                if newContact >= existingContact {
                    byIdentifier[position.id] = position
                }
            } else {
                byIdentifier[position.id] = position
            }
        }

        return byIdentifier.values.sorted { left, right in
            if left.displayName == right.displayName {
                return left.id < right.id
            }
            return left.displayName < right.displayName
        }
    }
}

