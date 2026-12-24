import Foundation
import WebKit
import UIKit
import Combine

@MainActor
final class WebViewManager: NSObject, ObservableObject, WKNavigationDelegate {

    @Published var currentURL: String = "https://m.facebook.com/"
    @Published var pageTitle: String = "Facebook Mobile"
    @Published var isLoading: Bool = false
    @Published var canGoBack: Bool = false
    @Published var canGoForward: Bool = false

    @Published var config: AutomationConfig = AutomationConfig()
    @Published var isRunning: Bool = false
    @Published var completedActions: Int = 0
    @Published var statusText: String = "Sẵn sàng"

    @Published var logs: [LogEntry] = []
    @Published var currentCookieString: String = ""
    @Published var currentUID: String = "Chưa đăng nhập"
    @Published var savedAccounts: [SavedAccount] = []

    let webView: WKWebView
    private var automationTask: Task<Void, Never>?

    private let configKey = "fbautopro_config_v1"
    private let accountsKey = "fbautopro_accounts_v1"

    private let mobileUA = "Mozilla/5.0 (iPhone; CPU iPhone OS 17_5 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.5 Mobile/15E148 Safari/604.1"
    private let desktopUA = "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.5 Safari/605.1.15"

    override init() {
        let webConfig = WKWebViewConfiguration()
        webConfig.websiteDataStore = .default()
        webConfig.allowsInlineMediaPlayback = true
        self.webView = WKWebView(frame: .zero, configuration: webConfig)
        super.init()

        self.webView.navigationDelegate = self
        self.webView.allowsBackForwardNavigationGestures = true

        loadPersistedData()
        applyUserAgent()
        loadURL(currentURL)
        appendLog("Khởi động FBAutoPro thành công.")
    }

    // MARK: - Persistence

    func saveConfig() {
        if let data = try? JSONEncoder().encode(config) {
            UserDefaults.standard.set(data, forKey: configKey)
        }
        applyUserAgent()
    }

    private func loadPersistedData() {
        if let data = UserDefaults.standard.data(forKey: configKey),
           let decoded = try? JSONDecoder().decode(AutomationConfig.self, from: data) {
            self.config = decoded
        }
        if let accData = UserDefaults.standard.data(forKey: accountsKey),
           let decodedAcc = try? JSONDecoder().decode([SavedAccount].self, from: accData) {
            self.savedAccounts = decodedAcc
        }
    }

    private func saveAccounts() {
        if let data = try? JSONEncoder().encode(savedAccounts) {
            UserDefaults.standard.set(data, forKey: accountsKey)
        }
    }

    // MARK: - Browser Navigation

    func applyUserAgent() {
        webView.customUserAgent = config.useDesktopUA ? desktopUA : mobileUA
    }

    func loadURL(_ rawString: String) {
        var trimmed = rawString.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty { return }
        if !trimmed.hasPrefix("http://") && !trimmed.hasPrefix("https://") {
            trimmed = "https://" + trimmed
        }
        guard let url = URL(string: trimmed) else {
            appendLog("URL không hợp lệ: \(trimmed)", isError: true)
            return
        }
        currentURL = trimmed
        webView.load(URLRequest(url: url))
    }

    func goBack() { webView.goBack() }
    func goForward() { webView.goForward() }
    func reload() { webView.reload() }

    // MARK: - WKNavigationDelegate

    func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
        isLoading = true
        updateNavState()
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        isLoading = false
        updateNavState()
        Task {
            await refreshCookies()
        }
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        isLoading = false
        updateNavState()
        appendLog("Lỗi tải trang: \(error.localizedDescription)", isError: true)
    }

    private func updateNavState() {
        currentURL = webView.url?.absoluteString ?? currentURL
        pageTitle = webView.title ?? "Facebook"
        canGoBack = webView.canGoBack
        canGoForward = webView.canGoForward
    }

    // MARK: - JavaScript Execution

    @discardableResult
    func runJS(_ script: String) async -> String {
        await withCheckedContinuation { continuation in
            webView.evaluateJavaScript(script) { result, error in
                if let error = error {
                    continuation.resume(returning: "JS_ERROR: \(error.localizedDescription)")
                } else if let str = result as? String {
                    continuation.resume(returning: str)
                } else if let res = result {
                    continuation.resume(returning: "\(res)")
                } else {
                    continuation.resume(returning: "OK")
                }
            }
        }
    }

    // MARK: - Cookie Management

    func refreshCookies() async {
        let cookieStore = webView.configuration.websiteDataStore.httpCookieStore
        let allCookies: [HTTPCookie] = await withCheckedContinuation { cont in
            cookieStore.getAllCookies { cookies in
                cont.resume(returning: cookies)
            }
        }
        let fbCookies = allCookies.filter { $0.domain.contains("facebook.com") }
        let pairs = fbCookies.map { "\($0.name)=\($0.value)" }
        self.currentCookieString = pairs.joined(separator: "; ")

        if let cUser = fbCookies.first(where: { $0.name == "c_user" })?.value, !cUser.isEmpty {
            self.currentUID = cUser
        } else {
            self.currentUID = "Chưa đăng nhập"
        }
    }

    func importCookieString(_ rawCookie: String) async {
        let cleaned = rawCookie.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleaned.isEmpty else {
            appendLog("Cookie trống, không thể nạp.", isError: true)
            return
        }

        await clearFacebookSession(reloadAfter: false)

        let cookieStore = webView.configuration.websiteDataStore.httpCookieStore
        let parts = cleaned.components(separatedBy: ";")
        var importedCount = 0

        for part in parts {
            let trimmed = part.trimmingCharacters(in: .whitespacesAndNewlines)
            guard let eqIndex = trimmed.firstIndex(of: "=") else { continue }
            let name = String(trimmed[..<eqIndex]).trimmingCharacters(in: .whitespaces)
            let value = String(trimmed[trimmed.index(after: eqIndex)...]).trimmingCharacters(in: .whitespaces)
            guard !name.isEmpty, !value.isEmpty else { continue }

            let props: [HTTPCookiePropertyKey: Any] = [
                .domain: ".facebook.com",
                .path: "/",
                .name: name,
                .value: value,
                .secure: "TRUE",
                .expires: Date().addingTimeInterval(60 * 60 * 24 * 180)
            ]
            if let cookie = HTTPCookie(properties: props) {
                await withCheckedContinuation { (cont: CheckedContinuation<Void, Never>) in
                    cookieStore.setCookie(cookie) { cont.resume() }
                }
                importedCount += 1
            }
        }

        appendLog("Đã nạp \(importedCount) cookie Facebook. Đang tải lại...")
        loadURL("https://m.facebook.com/")
        try? await Task.sleep(nanoseconds: 2_000_000_000)
        await refreshCookies()
    }

    func clearFacebookSession(reloadAfter: Bool = true) async {
        let dataStore = webView.configuration.websiteDataStore
        let types = WKWebsiteDataStore.allWebsiteDataTypes()
        await withCheckedContinuation { (cont: CheckedContinuation<Void, Never>) in
            dataStore.removeData(ofTypes: types, modifiedSince: Date(timeIntervalSince1970: 0)) {
                cont.resume()
            }
        }
        currentCookieString = ""
        currentUID = "Chưa đăng nhập"
        appendLog("Đã xóa sạch phiên đăng nhập & cookie cũ.")
        if reloadAfter {
            loadURL("https://m.facebook.com/")
        }
    }

    func saveCurrentAccount(label: String) async {
        await refreshCookies()
        guard !currentCookieString.isEmpty else {
            appendLog("Chưa có cookie để lưu tài khoản.", isError: true)
            return
        }
        let accountName = label.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            ? "Nick \(currentUID)"
            : label
        let account = SavedAccount(name: accountName, uid: currentUID, cookieString: currentCookieString)
        savedAccounts.removeAll { $0.uid == currentUID && currentUID != "Chưa đăng nhập" }
        savedAccounts.insert(account, at: 0)
        saveAccounts()
        appendLog("Đã lưu tài khoản: \(accountName) (UID: \(currentUID))")
    }

    func deleteAccount(_ account: SavedAccount) {
        savedAccounts.removeAll { $0.id == account.id }
        saveAccounts()
        appendLog("Đã xóa tài khoản đã lưu: \(account.name)")
    }

    // MARK: - Automation Engine

    func startAutomation() {
        guard !isRunning else { return }
        saveConfig()
        isRunning = true
        completedActions = 0
        statusText = "Đang chạy: \(config.mode.rawValue)"

        if config.keepScreenAwake {
            UIApplication.shared.isIdleTimerDisabled = true
        }

        appendLog("BẮT ĐẦU kịch bản: \(config.mode.rawValue) (Tối đa \(config.maxActions) lượt)")

        automationTask = Task { [weak self] in
            guard let self = self else { return }
            await self.runAutomationLoop()
        }
    }

    func stopAutomation() {
        automationTask?.cancel()
        automationTask = nil
        isRunning = false
        statusText = "Đã dừng (\(completedActions)/\(config.maxActions))"
        UIApplication.shared.isIdleTimerDisabled = false
        appendLog("ĐÃ DỪNG kịch bản tự động.")
    }

    private func randomDelayNanoseconds() -> UInt64 {
        let low = max(2, min(config.minDelaySeconds, config.maxDelaySeconds))
        let high = max(low, config.maxDelaySeconds)
        let seconds = Int.random(in: low...high)
        return UInt64(seconds) * 1_000_000_000
    }

    private func runAutomationLoop() async {
        if config.autoNavigateStartURL && config.mode != .autoJoinGroups {
            loadURL(config.mode.defaultURL)
            appendLog("Chuyển tới trang: \(config.mode.defaultURL)")
            try? await Task.sleep(nanoseconds: 4_000_000_000)
        }

        if config.mode == .autoJoinGroups {
            let targets = config.groupTargetList
            if targets.isEmpty {
                appendLog("Chưa nhập danh sách ID/Link nhóm để tham gia!", isError: true)
                stopAutomation()
                return
            }
            for target in targets {
                if Task.isCancelled || completedActions >= config.maxActions { break }
                let groupURL = target.hasPrefix("http") ? target : "https://m.facebook.com/groups/\(target)"
                loadURL(groupURL)
                appendLog("Đang mở nhóm: \(groupURL)")
                try? await Task.sleep(nanoseconds: 5_000_000_000)
                if Task.isCancelled { break }

                let res = await runJS(JSScripts.clickJoinGroup())
                appendLog("Kết quả tham gia nhóm: \(res)")
                if res == "JOINED_GROUP" {
                    completedActions += 1
                    statusText = "Đã gửi yêu cầu: \(completedActions)/\(min(targets.count, config.maxActions))"
                }
                try? await Task.sleep(nanoseconds: randomDelayNanoseconds())
            }
            if !Task.isCancelled {
                appendLog("Hoàn tất danh sách tham gia nhóm.")
                stopAutomation()
            }
            return
        }

        var emptyAttempts = 0
        while !Task.isCancelled && completedActions < config.maxActions {
            switch config.mode {
            case .feedInteraction:
                if config.enableScroll {
                    let s = await runJS(JSScripts.smoothScroll())
                    appendLog("Lướt bản tin (\(s))")
                    try? await Task.sleep(nanoseconds: 2_000_000_000)
                }
                if Task.isCancelled { break }

                var didAction = false
                if config.enableLike {
                    let likeRes = await runJS(JSScripts.clickVisibleLike())
                    if likeRes == "LIKED" {
                        completedActions += 1
                        didAction = true
                        appendLog("Đã bấm Thích (#\(completedActions))")
                    }
                }

                if config.enableComment && !config.commentList.isEmpty {
                    let roll = Int.random(in: 1...100)
                    if roll <= config.commentChancePercent {
                        if let comment = config.commentList.randomElement() {
                            try? await Task.sleep(nanoseconds: 1_500_000_000)
                            let cmtRes = await runJS(JSScripts.commentOnVisiblePost(text: comment))
                            appendLog("Bình luận [\(comment)] -> \(cmtRes)")
                            if cmtRes.contains("COMMENT") {
                                didAction = true
                            }
                        }
                    }
                }

                if !didAction && !config.enableLike && !config.enableComment {
                    completedActions += 1
                }

            case .autoLikeOnly:
                _ = await runJS(JSScripts.smoothScroll())
                try? await Task.sleep(nanoseconds: 1_800_000_000)
                let res = await runJS(JSScripts.clickVisibleLike())
                if res == "LIKED" {
                    completedActions += 1
                    emptyAttempts = 0
                    appendLog("Auto Like thành công (#\(completedActions))")
                } else {
                    emptyAttempts += 1
                    appendLog("Đang tìm nút Like mới... (\(emptyAttempts))")
                }

            case .autoCommentOnly:
                _ = await runJS(JSScripts.smoothScroll())
                try? await Task.sleep(nanoseconds: 2_000_000_000)
                if let comment = config.commentList.randomElement() {
                    let res = await runJS(JSScripts.commentOnVisiblePost(text: comment))
                    appendLog("Auto Comment [\(comment)] -> \(res)")
                    if res.contains("COMMENT") {
                        completedActions += 1
                    }
                } else {
                    appendLog("Danh sách mẫu bình luận đang trống!", isError: true)
                    stopAutomation()
                    return
                }

            case .autoAddFriend:
                let res = await runJS(JSScripts.clickAddFriend())
                if res == "ADDED_FRIEND" {
                    completedActions += 1
                    appendLog("Đã gửi lời mời kết bạn (#\(completedActions))")
                } else {
                    appendLog("Cuộn tìm thêm gợi ý kết bạn...")
                }

            case .autoAcceptFriend:
                let res = await runJS(JSScripts.clickAcceptFriend())
                if res == "ACCEPTED_FRIEND" {
                    completedActions += 1
                    appendLog("Đã chấp nhận lời mời kết bạn (#\(completedActions))")
                } else {
                    appendLog("Không thấy nút Xác nhận, đang cuộn xuống...")
                }

            case .autoWatchReels:
                let res = await runJS(JSScripts.nextReel())
                completedActions += 1
                appendLog("Lướt Reels/Video (#\(completedActions) - \(res))")

            case .autoPoke:
                let res = await runJS(JSScripts.clickPoke())
                if res == "POKED" {
                    completedActions += 1
                    appendLog("Đã chọc bạn bè (#\(completedActions))")
                } else {
                    appendLog("Đang tìm nút Chọc...")
                }

            case .autoJoinGroups:
                break
            }

            statusText = "Đang chạy: \(completedActions)/\(config.maxActions)"
            if completedActions >= config.maxActions { break }

            let delayNs = randomDelayNanoseconds()
            let sec = delayNs / 1_000_000_000
            appendLog("Nghỉ \(sec) giây chống checkpoint...")
            try? await Task.sleep(nanoseconds: delayNs)
        }

        if !Task.isCancelled {
            appendLog("HOÀN THÀNH mục tiêu: \(completedActions) hành động!")
            stopAutomation()
        }
    }

    // MARK: - Logging

    func appendLog(_ message: String, isError: Bool = false) {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm:ss"
        let timeStr = formatter.string(from: Date())
        let entry = LogEntry(timestamp: timeStr, message: message, isError: isError)
        logs.insert(entry, at: 0)
        if logs.count > 300 {
            logs.removeLast()
        }
    }

    func clearLogs() {
        logs.removeAll()
    }
}
