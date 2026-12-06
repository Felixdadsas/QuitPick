import SwiftUI

@main
struct QuitPickApp: App {
    @State private var model = AppModel.live()

    var body: some Scene {
        MenuBarExtra(L10n.menuLabel, systemImage: "memorychip") {
            PanelView(model: model)
        }
        .menuBarExtraStyle(.window)
    }
}
