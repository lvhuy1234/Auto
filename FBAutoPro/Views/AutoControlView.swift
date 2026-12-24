import SwiftUI

struct AutoControlView: View {
    @EnvironmentObject var manager: WebViewManager
    var onStartAndSwitchToBrowser: () -> Void

    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("Chế độ tự động")) {
                    Picker("Kịch bản", selection: $manager.config.mode) {
                        ForEach(AutomationMode.allCases) { mode in
                            Label(mode.rawValue, systemImage: mode.iconName)
                                .tag(mode)
                        }
                    }

                    Toggle("Tự chuyển về trang mục tiêu", isOn: $manager.config.autoNavigateStartURL)
                    Toggle("Giữ sáng màn hình khi chạy", isOn: $manager.config.keepScreenAwake)
                    Toggle("Giả lập trình duyệt Máy tính (Desktop UA)", isOn: $manager.config.useDesktopUA)
                }

                if manager.config.mode == .feedInteraction {
                    Section(header: Text("Tùy chọn nuôi nick")) {
                        Toggle("Tự động cuộn Newsfeed", isOn: $manager.config.enableScroll)
                        Toggle("Tự động bấm Thích (Like)", isOn: $manager.config.enableLike)
                        Toggle("Tự động bình luận (Comment)", isOn: $manager.config.enableComment)

                        if manager.config.enableComment {
                            Stepper("Tỉ lệ bình luận: \(manager.config.commentChancePercent)%",
                                    value: $manager.config.commentChancePercent,
                                    in: 5...100,
                                    step: 5)
                        }
                    }
                }

                Section(header: Text("Giới hạn & Chống Checkpoint")) {
                    Stepper("Số lượt tối đa: \(manager.config.maxActions)",
                            value: $manager.config.maxActions,
                            in: 1...500,
                            step: 5)

                    Stepper("Delay tối thiểu: \(manager.config.minDelaySeconds)s",
                            value: $manager.config.minDelaySeconds,
                            in: 2...60)

                    Stepper("Delay tối đa: \(manager.config.maxDelaySeconds)s",
                            value: $manager.config.maxDelaySeconds,
                            in: 3...120)
                }

                if manager.config.mode == .autoCommentOnly ||
                   (manager.config.mode == .feedInteraction && manager.config.enableComment) {
                    Section(header: Text("Mẫu bình luận (mỗi dòng 1 nội dung)")) {
                        TextEditor(text: $manager.config.commentTemplatesText)
                            .frame(minHeight: 110)
                            .font(.footnote)
                    }
                }

                if manager.config.mode == .autoJoinGroups {
                    Section(header: Text("Danh sách ID hoặc Link nhóm (mỗi dòng 1 nhóm)")) {
                        TextEditor(text: $manager.config.groupTargetsText)
                            .frame(minHeight: 110)
                            .font(.footnote)
                            .autocapitalization(.none)
                    }
                }

                Section {
                    if manager.isRunning {
                        Button(action: { manager.stopAutomation() }) {
                            HStack {
                                Spacer()
                                Label("DỪNG AUTO (\(manager.completedActions)/\(manager.config.maxActions))", systemImage: "stop.fill")
                                    .font(.headline)
                                    .foregroundColor(.white)
                                Spacer()
                            }
                            .padding(.vertical, 6)
                        }
                        .listRowBackground(Color.red)
                    } else {
                        Button(action: {
                            onStartAndSwitchToBrowser()
                        }) {
                            HStack {
                                Spacer()
                                Label("BẮT ĐẦU CHẠY AUTO", systemImage: "play.fill")
                                    .font(.headline)
                                    .foregroundColor(.white)
                                Spacer()
                            }
                            .padding(.vertical, 6)
                        }
                        .listRowBackground(Color.blue)
                    }

                    Button("Lưu cấu hình hiện tại") {
                        manager.saveConfig()
                        manager.appendLog("Đã lưu cài đặt kịch bản.")
                    }
                }
            }
            .navigationTitle("Cấu hình Auto")
        }
        .navigationViewStyle(.stack)
    }
}
