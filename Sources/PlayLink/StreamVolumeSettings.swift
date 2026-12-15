import Foundation

struct StreamVolumeSettings {
    var defaults: UserDefaults = .standard

    var rememberedVolume: Double? {
        guard let value = defaults.object(forKey: "rememberedStreamVolume") as? Double,
              value.isFinite else { return nil }
        return min(2, max(0, value))
    }

    var resetVolume: Double { rememberedVolume ?? 1 }

    func remember(_ volume: Double) {
        guard volume.isFinite else { return }
        defaults.set(min(2, max(0, volume)), forKey: "rememberedStreamVolume")
    }

    func forget() { defaults.removeObject(forKey: "rememberedStreamVolume") }
}
