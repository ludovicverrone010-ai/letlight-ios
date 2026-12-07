import DeviceActivity
import ManagedSettings

// Runs in the background: when the pause time is over, the apps open again.
class LetlightMonitor: DeviceActivityMonitor {
    let store = ManagedSettingsStore(named: .letlight)

    override func intervalDidEnd(for activity: DeviceActivityName) {
        super.intervalDidEnd(for: activity)
        if activity == .letlightPause {
            store.clearAllSettings()
        }
    }
}
