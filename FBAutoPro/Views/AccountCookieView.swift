import SwiftUI
import UIKit

struct AccountCookieView: View {
    @EnvironmentObject var manager: WebViewManager
    @State private var cookieInput: String = ""
    @State private var accountLabel: String = ""
    @State private var alertMessage: String = ""
    @State private var showAlert: Bool = false

    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("Phiên đăng nhập hiện tại")) {
                    HStack {
                        Text("UID hiện tại:")
                        Spacer()
                        Text(manager.currentUID)
                            .font(.footnote.monospaced())
                            .foregroundColor(.secondary)
                    }

                    Button("Lấy & Copy Cookie hiện tại") {
                        Task {
                            await manager.refreshCookies()
                            if manager.currentCookieString.isEmpty {
                                alertMessage = "Chưa phát hiện cookie Facebook. Hãy đăng nhập ở tab Facebook trước."
                            } else {
                                UIPasteboard.general.string = manager.currentCookieString
                                alertMessage = "Đã copy Cookie (UID: \(manager.currentUID)) vào bộ nhớ tạm!"
                            }
                            showAlert = true
                        }
                    }

                    HStack {
                        TextField("Tên gợi nhớ (VD: Nick Clone 1)", text: $accountLabel)
                        Button("Lưu nick") {
                            Task {
                                await manager.saveCurrentAccount(label: accountLabel)
                                accountLabel = ""
                            }
                        }
                        .buttonStyle(.borderedProminent)
                    }

                    Button("Đăng xuất & Xóa sạch Cookie", role: .destructive) {
                        Task {
                            await manager.clearFacebookSession(reloadAfter: true)
                        }
                    }
                }

                Section(header: Text("Đăng nhập bằng Cookie (c_user=...; xs=...)")) {
                    TextEditor(text: $cookieInput)
                        .frame(minHeight: 80)
                        .font(.caption.monospaced())
                        .autocapitalization(.none)
                        .disableAutocorrection(true)

                    HStack {
                        Button("Dán từ Clipboard") {
                            if let clip = UIPasteboard.general.string {
                                cookieInput = clip
                            }
                        }
                        Spacer()
                        Button("Nạp Cookie & Login") {
                            Task {
                                await manager.importCookieString(cookieInput)
                                cookieInput = ""
                                alertMessage = "Đã nạp cookie xong. Chuyển sang tab Facebook để kiểm tra!"
                                showAlert = true
                            }
                        }
                        .buttonStyle(.borderedProminent)
                    }
                }

                Section(header: Text("Danh sách nick đã lưu (\(manager.savedAccounts.count))")) {
                    if manager.savedAccounts.isEmpty {
                        Text("Chưa có tài khoản nào được lưu.")
                            .font(.footnote)
                            .foregroundColor(.secondary)
                    } else {
                        ForEach(manager.savedAccounts) { acc in
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(acc.name)
                                        .font(.subheadline.bold())
                                    Text("UID: \(acc.uid)")
                                        .font(.caption.monospaced())
                                        .foregroundColor(.secondary)
                                }
                                Spacer()
                                Button("Đổi nick") {
                                    Task {
                                        await manager.importCookieString(acc.cookieString)
                                        alertMessage = "Đã chuyển sang nick: \(acc.name)"
                                        showAlert = true
                                    }
                                }
                                .buttonStyle(.bordered)
                            }
                        }
                        .onDelete { offsets in
                            for index in offsets {
                                manager.deleteAccount(manager.savedAccounts[index])
                            }
                        }
                    }
                }
            }
            .navigationTitle("Quản lý Cookie & Nick")
            .alert("Thông báo", isPresented: $showAlert) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(alertMessage)
            }
        }
        .navigationViewStyle(.stack)
    }
}
