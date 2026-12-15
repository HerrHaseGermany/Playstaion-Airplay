import XCTest
@testable import PlayLink

final class StreamVolumeSettingsTests: XCTestCase {
    func testUnrememberedAdjustmentsFromPreviousVersionsDoNotOverrideDefault() {
        let name = "PlayLinkVolumeTests-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        defer { defaults.removePersistentDomain(forName: name) }
        defaults.set(1.5, forKey: "streamVolume")
        let settings = StreamVolumeSettings(defaults: defaults)
        XCTAssertNil(settings.rememberedVolume)
        XCTAssertEqual(settings.resetVolume, 1)
        settings.remember(2)
        XCTAssertEqual(StreamVolumeSettings(defaults: defaults).resetVolume, 2)
        settings.remember(1.25)
        XCTAssertEqual(settings.resetVolume, 1.25)
        settings.forget()
        XCTAssertNil(settings.rememberedVolume)
        XCTAssertEqual(settings.resetVolume, 1)
    }
}
