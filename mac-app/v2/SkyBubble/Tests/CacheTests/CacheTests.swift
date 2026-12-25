import XCTest

final class CacheTests: XCTestCase {
    func testCompatibleSnapshotSurvivesFailureAndClear() async throws {
        let (cache, defaults, suite) = try makeCache(); defer { defaults.removePersistentDomain(forName: suite) }
        let identity = FlightRequestIdentity(location: .barcelona, preferences: .defaults)
        await cache.save(snapshot: MockPreviewData.oneSnapshot, for: identity)
        await cache.recordFailure(.networkUnavailable, for: identity)
        let failed = await cache.loadSnapshot(for: identity)
        XCTAssertEqual(failed?.snapshot?.aircraft.count, 1)
        XCTAssertEqual(failed?.lastError, .networkUnavailable)
        XCTAssertNotNil(failed?.nextRetryAfter)
        await cache.clear()
        let cleared = await cache.loadSnapshot(for: identity)
        XCTAssertNil(cleared)
    }

    func testIncompatibleRadiusProviderAndFiltersNeverReuseCache() async throws {
        let (cache, defaults, suite) = try makeCache(); defer { defaults.removePersistentDomain(forName: suite) }
        let base = SavedLocation.barcelona
        await cache.save(snapshot: MockPreviewData.oneSnapshot, for: FlightRequestIdentity(location: base, preferences: .defaults))
        var radius = base; radius.radiusKilometers = 100
        var proxy = UserPreferences.defaults; proxy.dataProviderMode = .productionProxy
        var filtered = UserPreferences.defaults; filtered.excludeGroundAircraft = false
        let changedRadius = await cache.loadSnapshot(for: FlightRequestIdentity(location: radius, preferences: .defaults))
        let changedProvider = await cache.loadSnapshot(for: FlightRequestIdentity(location: base, preferences: proxy))
        let changedFilter = await cache.loadSnapshot(for: FlightRequestIdentity(location: base, preferences: filtered))
        XCTAssertNil(changedRadius); XCTAssertNil(changedProvider); XCTAssertNil(changedFilter)
    }

    func testFirstFailureHasNoSyntheticZeroAndValidZeroIsKept() async throws {
        let (cache, defaults, suite) = try makeCache(); defer { defaults.removePersistentDomain(forName: suite) }
        let identity = FlightRequestIdentity(location: .barcelona, preferences: .defaults)
        await cache.recordFailure(.networkUnavailable, for: identity)
        let firstFailure = await cache.loadSnapshot(for: identity)
        XCTAssertNil(firstFailure?.snapshot)
        await cache.save(snapshot: FlightSnapshot.empty(center: SavedLocation.barcelona.coordinate, radiusKilometers: 50), for: identity)
        let zeroResult = await cache.loadSnapshot(for: identity)
        XCTAssertEqual(zeroResult?.snapshot?.aircraft.count, 0)
    }

    func testCoordinatorDoesNotCoalesceIncompatibleRequestsAndEnforcesSpacing() async throws {
        let (cache, defaults, suite) = try makeCache(); defer { defaults.removePersistentDomain(forName: suite) }
        let coordinator = FlightRefreshCoordinator(); let calls = CallCounter(); let provider = CountingProvider(counter: calls)
        let location = SavedLocation.barcelona; let mockIdentity = FlightRequestIdentity(location: location, preferences: .defaults)
        var alternate = UserPreferences.defaults; alternate.excludeGroundAircraft = false
        async let first = coordinator.refresh(location: location, identity: mockIdentity, provider: provider, cache: cache, options: .unfiltered())
        async let second = coordinator.refresh(location: location, identity: FlightRequestIdentity(location: location, preferences: alternate), provider: provider, cache: cache, options: .unfiltered())
        _ = try await (first, second)
        let callCount = await calls.value
        let canRefresh = await cache.canRefresh(identity: mockIdentity)
        XCTAssertEqual(callCount, 2)
        XCTAssertFalse(canRefresh)
    }

    func testRadiusPersistsOnSavedLocation() async throws {
        let (_, defaults, suite) = try makeCache(); defer { defaults.removePersistentDomain(forName: suite) }
        let store = SavedLocationStore(defaults: UserDefaultsContainer(defaults)); var location = SavedLocation.barcelona; location.radiusKilometers = 125
        _ = await store.upsert(location)
        let loaded = await store.load()
        XCTAssertEqual(loaded.first { $0.id == location.id }?.radiusKilometers, 125)
    }

    private func makeCache() throws -> (FlightSnapshotCache, UserDefaults, String) {
        let suite = "SkyBubbleTests.\(UUID().uuidString)"; let defaults = try XCTUnwrap(UserDefaults(suiteName: suite)); defaults.removePersistentDomain(forName: suite)
        return (FlightSnapshotCache(defaults: UserDefaultsContainer(defaults)), defaults, suite)
    }
}

private actor CallCounter { private(set) var value = 0; func increment() { value += 1 } }
private struct CountingProvider: FlightDataProviding {
    let counter: CallCounter
    func aircraft(near center: Coordinate, radiusKilometers: Double) async throws -> FlightSnapshot {
        await counter.increment(); try? await Task.sleep(for: .milliseconds(40))
        return FlightSnapshot.empty(center: center, radiusKilometers: radiusKilometers)
    }
}
