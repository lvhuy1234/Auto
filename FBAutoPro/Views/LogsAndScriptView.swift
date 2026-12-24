import SwiftUI
import UIKit

struct LogsAndScriptView: View {
    @EnvironmentObject var manager: WebViewManager
    @State private var customJS: String = "(() => { window.scrollBy(0, 600); return document.title; })();"
    @State private var jsResult: String = ""

    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Chạy JavaScript tùy chỉnh trên trang Facebook hiện tại:")
                        .font(.caption.bold())
                        .foregroundColor(.secondary)

                    TextEditor(text: $customJS)
                        .frame(height: 85)
                        .font(.caption.monospaced())
                        .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.gray.opacity(0.3)))
                        .autocapitalization(.none)
                        .disableAutocorrection(true)

                    HStack {
                        Button("Chạy Script") {
                            Task {
                                let res = await manager.runJS(customJS)
                                jsResult = res
                                manager.appendLog("Custom JS -> \(res)")
                            }
                        }
                        .buttonStyle(.borderedProminent)
                        .font(.caption)

                        if !jsResult.isEmpty {
                            Text("KQ: \(jsResult)")
                                .font(.caption2.monospaced())
                                .lineLimit(1)
                                .foregroundColor(.green)
                        }
                        Spacer()
                    }
                }
                .padding(12)
                .background(Color(UIColor.secondarySystemBackground))

                List {
                    Section(header: HStack {
                        Text("Nhật ký hoạt động (\(manager.logs.count))")
                        Spacer()
                        Button("Xóa log") {
                            manager.clearLogs()
                        }
                        .font(.caption)
                    }) {
                        ForEach(manager.logs) { log in
                            HStack(alignment: .top, spacing: 6) {
                                Text(log.timestamp)
                                    .font(.caption2.monospaced())
                                    .foregroundColor(.secondary)
                                Text(log.message)
                                    .font(.caption)
                                    .foregroundColor(log.isError ? .red : .primary)
                            }
                        }
                    }
                }
                .listStyle(.plain)
            }
            .navigationTitle("Nhật ký & Script")
        }
        .navigationViewStyle(.stack)
    }
}
