import SwiftUI

@main
struct HotbarIOSApp: App {
    @StateObject private var store = LauncherStore()

    var body: some Scene {
        WindowGroup { LauncherView().environmentObject(store) }
    }
}
