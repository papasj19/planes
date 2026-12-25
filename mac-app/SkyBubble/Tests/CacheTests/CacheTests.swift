import XCTest

final class CacheTests: XCTestCase {
    func testSnapshotCacheSavesLoadsRecordsFailureAndClears() async throws {
        let suiteName = "SkyBubbleTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defaults.removePersistentDomain(forName: suiteName)

        let cache = FlightSnapshotCache(defaults: UserDefaultsContainer(defaults))
        let location = SavedLocation.barcelona
        let snapshot = MockPreviewData.oneSnapshot

        await cache.save(snapshot: snapshot, for: location.id)

        let loaded = await cache.loadSnapshot(for: location.id)
        XCTAssertEqual(loaded?.snapshot.aircraft.count, 1)
        XCTAssertEqual(loaded?.failureCount, 0)

        await cache.recordFailure(.networkUnavailable, for: location.id)
        let failed = await cache.loadSnapshot(for: location.id)
        XCTAssertEqual(failed?.failureCount, 1)
        XCTAssertEqual(failed?.lastError, .networkUnavailable)
        XCTAssertNotNil(failed?.nextRetryAfter)

        await cache.clear()
        let cleared = await cache.loadSnapshot(for: location.id)
        XCTAssertNil(cleared)

        defaults.removePersistentDomain(forName: suiteName)
    }

    func testSavedLocationStoreSeedsDefaultsAndPersistsChanges() async throws {
        let suiteName = "SkyBubbleLocationTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defaults.removePersistentDomain(forName: suiteName)

        let store = SavedLocationStore(defaults: UserDefaultsContainer(defaults))
        let seeded = await store.seedDefaultsIfNeeded()

        XCTAssertGreaterThanOrEqual(seeded.count, 4)

        let custom = SavedLocation(
            id: UUID(),
            name: "Test Bay",
            latitude: 10,
            longitude: 20,
            radiusKilometers: 25
        )

        let updated = await store.upsert(custom)
        XCTAssertTrue(updated.contains(custom))

        let loaded = await store.load()
        XCTAssertTrue(loaded.contains(custom))

        defaults.removePersistentDomain(forName: suiteName)
    }
}
