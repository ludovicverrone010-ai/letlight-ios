import ManagedSettings
import DeviceActivity

// Names shared by the app and the monitor extension, so both work on the same pause.
extension ManagedSettingsStore.Name {
    static let letlight = Self("letlight")
}

extension DeviceActivityName {
    static let letlightPause = Self("letlight.pause")
}
