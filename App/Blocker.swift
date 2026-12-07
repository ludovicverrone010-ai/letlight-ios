import SwiftUI
import WebKit
import FamilyControls
import ManagedSettings
import DeviceActivity

// Does the real blocking through Apple's Screen Time.
@MainActor
final class Blocker: ObservableObject {
    @Published var selection = FamilyActivitySelection() {
        didSet { persist() }
    }
    @Published var showPicker = false
    weak var webView: WKWebView?

    private let store = ManagedSettingsStore(named: .letlight)
    private let center = DeviceActivityCenter()
    private let key = "letlight.selection"

    init() {
        if let data = UserDefaults.standard.data(forKey: key),
           let saved = try? JSONDecoder().decode(FamilyActivitySelection.self, from: data) {
            selection = saved
        }
    }

    var chosenCount: Int {
        selection.applicationTokens.count + selection.categoryTokens.count + selection.webDomainTokens.count
    }

    var isAuthorized: Bool {
        AuthorizationCenter.shared.authorizationStatus == .approved
    }

    private func persist() {
        if let data = try? JSONEncoder().encode(selection) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }

    private func authorize() async -> Bool {
        if isAuthorized { return true }
        do {
            try await AuthorizationCenter.shared.requestAuthorization(for: .individual)
        } catch {
            return false
        }
        return isAuthorized
    }

    func pickApps() {
        Task {
            if await authorize() {
                showPicker = true
            } else {
                send(["type": "error", "message": "Letlight needs Screen Time permission to pause apps. You can allow it in Settings > Screen Time."])
            }
        }
    }

    func block(minutes: Int) {
        Task {
            guard await authorize() else {
                send(["type": "blockFailed", "message": "Letlight needs Screen Time permission to pause apps."])
                return
            }
            guard chosenCount > 0 else {
                send(["type": "blockFailed", "message": "First choose which apps to pause."])
                showPicker = true
                return
            }
            store.shield.applications = selection.applicationTokens.isEmpty ? nil : selection.applicationTokens
            store.shield.applicationCategories = selection.categoryTokens.isEmpty ? nil : .specific(selection.categoryTokens)
            store.shield.webDomains = selection.webDomainTokens.isEmpty ? nil : selection.webDomainTokens

            // Apple needs a schedule of at least 15 minutes.
            let start = Date()
            let end = start.addingTimeInterval(TimeInterval(max(15, minutes) * 60))
            let parts: Set<Calendar.Component> = [.hour, .minute, .second]
            let schedule = DeviceActivitySchedule(
                intervalStart: Calendar.current.dateComponents(parts, from: start),
                intervalEnd: Calendar.current.dateComponents(parts, from: end),
                repeats: false
            )
            center.stopMonitoring([.letlightPause])
            do {
                try center.startMonitoring(.letlightPause, during: schedule)
            } catch {
                send(["type": "error", "message": "The timer could not be set. Your apps stay paused until you unlock them in Letlight."])
            }
            send(["type": "blocked"])
        }
    }

    func unblock() {
        store.clearAllSettings()
        center.stopMonitoring([.letlightPause])
        send(["type": "unblocked"])
    }

    func sendStatus() {
        send(["type": "status", "authorized": isAuthorized, "count": chosenCount])
    }

    func send(_ payload: [String: Any]) {
        guard let webView = webView,
              let data = try? JSONSerialization.data(withJSONObject: payload),
              let json = String(data: data, encoding: .utf8) else { return }
        webView.evaluateJavaScript("window.letlightNative && window.letlightNative.onEvent(\(json))", completionHandler: nil)
    }
}
