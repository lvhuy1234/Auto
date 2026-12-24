import SwiftUI

@main
struct FBAutoProApp: App {
    @StateObject private var manager = WebViewManager()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(manager)
        }
    }
}
