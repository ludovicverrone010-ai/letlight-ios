import ManagedSettings
import ManagedSettingsUI
import UIKit

// The screen someone sees when they open a paused app.
class ShieldConfigurationExtension: ShieldConfigurationDataSource {
    private let lavender = UIColor(red: 0.965, green: 0.953, blue: 1.0, alpha: 1)
    private let ink = UIColor(red: 0.133, green: 0.110, blue: 0.278, alpha: 1)
    private let lilac = UIColor(red: 0.353, green: 0.282, blue: 0.784, alpha: 1)

    private let lines = [
        "Checking won't change what they do. Breathe out slowly.",
        "This feeling will pass. You don't have to act on it.",
        "Every urge you let go takes a brick off the wall.",
        "What are you hoping to find? Is it really in there?",
        "Your peace is worth more than this answer."
    ]

    private func make() -> ShieldConfiguration {
        ShieldConfiguration(
            backgroundBlurStyle: .systemThickMaterialLight,
            backgroundColor: lavender,
            icon: nil,
            title: ShieldConfiguration.Label(text: "Paused by Letlight", color: ink),
            subtitle: ShieldConfiguration.Label(text: lines.randomElement() ?? lines[0], color: ink),
            primaryButtonLabel: ShieldConfiguration.Label(text: "Close", color: .white),
            primaryButtonBackgroundColor: lilac,
            secondaryButtonLabel: nil
        )
    }

    override func configuration(shielding application: Application) -> ShieldConfiguration { make() }
    override func configuration(shielding application: Application, in category: ActivityCategory) -> ShieldConfiguration { make() }
    override func configuration(shielding webDomain: WebDomain) -> ShieldConfiguration { make() }
    override func configuration(shielding webDomain: WebDomain, in category: ActivityCategory) -> ShieldConfiguration { make() }
}
