import SwiftUI
import FamilyControls

@main
struct LetlightApp: App {
    @StateObject private var blocker = Blocker()

    var body: some Scene {
        WindowGroup {
            WebView(blocker: blocker)
                .ignoresSafeArea()
                .background(Color(red: 0.965, green: 0.953, blue: 1.0).ignoresSafeArea())
                // Apple's own app picker: Letlight never sees which apps you choose.
                .familyActivityPicker(isPresented: $blocker.showPicker, selection: $blocker.selection)
                .onChange(of: blocker.showPicker) { shown in
                    if !shown { blocker.sendStatus() }
                }
        }
    }
}
