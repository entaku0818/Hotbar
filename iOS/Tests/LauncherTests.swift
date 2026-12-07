import XCTest
@testable import HotbarIOS

final class LauncherTests: XCTestCase {
    func testAcceptsHTTPSAndExplicitAppURLButRejectsPayloads() {
        XCTAssertNotNil(LaunchItem.validatedURL(" https://example.com/path "))
        XCTAssertNotNil(LaunchItem.validatedURL("example-app://open"))
        for address in ["http://example.com", "javascript:alert(1)", "file:///tmp/data", "data:text/plain,hi",
                        "https://user:password@example.com", "https://example.com/?prompt=test",
                        "https://example.com/#text", "https://", "tel:123", "hotbar-ios://launch/test", "app://bad space"] {
            XCTAssertNil(LaunchItem.validatedURL(address), address)
        }
    }

    func testWidgetRouteOnlyResolvesRegisteredIdentifierShape() throws {
        let item = LaunchItem(name: "Test", address: "https://example.com", symbol: "globe")
        XCTAssertEqual(LaunchItem.identifier(from: try XCTUnwrap(item.widgetURL)), item.id)
        for address in ["hotbar-ios://launch/no-id", "https://launch/\(item.id)",
                        "hotbar-ios://launch/\(item.id)/extra", "hotbar-ios://launch/\(item.id)?url=https://example.com"] {
            XCTAssertNil(LaunchItem.identifier(from: try XCTUnwrap(URL(string: address))))
        }
    }

    func testSaveEditMoveDeleteAndRelaunch() throws {
        let suite = "HotbarTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let store = LauncherStore(defaults: defaults)
        var first = LaunchItem(name: "First", address: "https://example.com", symbol: "globe")
        let second = LaunchItem(name: "Second", address: "example-app://", symbol: "app.fill")
        XCTAssertTrue(store.items.isEmpty)
        try store.save(first)
        try store.save(second)
        first.name = "Edited"
        try store.save(first)
        XCTAssertEqual(store.items.count, 2)
        try store.move(from: IndexSet(integer: 0), to: 2)
        XCTAssertEqual(LauncherStore(defaults: defaults).items.map(\.id), [second.id, first.id])
        try store.delete(at: IndexSet(integer: 0))
        XCTAssertEqual(try LaunchStorage.read(from: defaults), [first])
    }

    func testCorruptDataIsNotOverwritten() throws {
        let suite = "HotbarTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let data = Data("corrupt".utf8)
        defaults.set(data, forKey: LaunchStorage.key)
        let store = LauncherStore(defaults: defaults)
        XCTAssertTrue(store.loadFailed)
        XCTAssertThrowsError(try store.save(LaunchItem(name: "New", address: "https://example.com", symbol: "globe")))
        XCTAssertEqual(defaults.data(forKey: LaunchStorage.key), data)
    }

    func testInvalidEntryDoesNotPersistAndDuplicateIdentifiersAreRejected() throws {
        let suite = "HotbarTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let store = LauncherStore(defaults: defaults)
        XCTAssertThrowsError(try store.save(LaunchItem(name: " ", address: "https://example.com", symbol: "globe")))
        XCTAssertTrue(store.items.isEmpty)
        let item = LaunchItem(name: "One", address: "https://example.com", symbol: "unknown-symbol")
        XCTAssertEqual(item.icon, "app.fill")
        defaults.set(try JSONEncoder().encode([item, item]), forKey: LaunchStorage.key)
        XCTAssertThrowsError(try LaunchStorage.read(from: defaults))
    }
}
