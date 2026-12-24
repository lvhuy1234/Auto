import SwiftUI
import UIKit

struct ContentView: View {
    @EnvironmentObject var manager: WebViewManager
    @State private var selectedTab: Int = 0
    @State private var urlInput: String = "https://m.facebook.com/"

    var body: some View {
        TabView(selection: $selectedTab) {
            browserTab
                .tabItem {
                    Label("Facebook", systemImage: "globe")
                }
                .tag(0)

            AutoControlView(onStartAndSwitchToBrowser: {
                manager.startAutomation()
                selectedTab = 0
            })
            .tabItem {
                Label("Auto", systemImage: "bolt.circle.fill")
            }
            .tag(1)

            AccountCookieView()
                .tabItem {
                    Label("Cookie/Nick", systemImage: "key.fill")
                }
                .tag(2)

            LogsAndScriptView()
                .tabItem {
                    Label("Log & JS", systemImage: "terminal.fill")
                }
                .tag(3)
        }
    }

    private var browserTab: some View {
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                Button(action: { manager.goBack() }) {
                    Image(systemName: "chevron.left")
                }
                .disabled(!manager.canGoBack)

                Button(action: { manager.goForward() }) {
                    Image(systemName: "chevron.right")
                }
                .disabled(!manager.canGoForward)

                TextField("Nhập URL...", text: $urlInput, onCommit: {
                    manager.loadURL(urlInput)
                })
                .textFieldStyle(.roundedBorder)
                .font(.footnote)
                .autocapitalization(.none)
                .disableAutocorrection(true)

                Button(action: { manager.reload() }) {
                    Image(systemName: manager.isLoading ? "xmark" : "arrow.clockwise")
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .background(Color(UIColor.secondarySystemBackground))

            HStack {
                Circle()
                    .fill(manager.isRunning ? Color.green : Color.gray)
                    .frame(width: 9, height: 9)

                Text(manager.statusText)
                    .font(.caption)
                    .lineLimit(1)

                Spacer()

                if manager.isRunning {
                    Button("Dừng") {
                        manager.stopAutomation()
                    }
                    .font(.caption.bold())
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(Color.red)
                    .foregroundColor(.white)
                    .cornerRadius(6)
                } else {
                    Button("Chạy nhanh") {
                        manager.startAutomation()
                    }
                    .font(.caption.bold())
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(Color.blue)
                    .foregroundColor(.white)
                    .cornerRadius(6)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(Color(UIColor.tertiarySystemBackground))

            WebViewContainer(webView: manager.webView)
                .edgesIgnoringSafeArea(.bottom)
        }
        .onReceive(manager.$currentURL) { newURL in
            urlInput = newURL
        }
    }
}
