import Foundation

enum AutomationMode: String, CaseIterable, Identifiable, Codable {
    case feedInteraction = "Nuôi nick (Lướt + Like + CMT)"
    case autoLikeOnly = "Auto Like Newsfeed / Group"
    case autoCommentOnly = "Auto Bình luận bài viết"
    case autoAddFriend = "Auto Kết bạn gợi ý"
    case autoAcceptFriend = "Auto Chấp nhận lời mời KB"
    case autoJoinGroups = "Auto Tham gia nhóm (ID/Link)"
    case autoWatchReels = "Auto Lướt Reels / Video"
    case autoPoke = "Auto Chọc bạn bè"

    var id: String { rawValue }

    var defaultURL: String {
        switch self {
        case .feedInteraction, .autoLikeOnly, .autoCommentOnly:
            return "https://m.facebook.com/"
        case .autoAddFriend:
            return "https://m.facebook.com/friends/center/suggestions/"
        case .autoAcceptFriend:
            return "https://m.facebook.com/friends/center/requests/"
        case .autoJoinGroups:
            return "https://m.facebook.com/groups/"
        case .autoWatchReels:
            return "https://m.facebook.com/reel/"
        case .autoPoke:
            return "https://m.facebook.com/pokes/"
        }
    }

    var iconName: String {
        switch self {
        case .feedInteraction: return "flame.fill"
        case .autoLikeOnly: return "hand.thumbsup.fill"
        case .autoCommentOnly: return "text.bubble.fill"
        case .autoAddFriend: return "person.badge.plus"
        case .autoAcceptFriend: return "person.2.fill"
        case .autoJoinGroups: return "person.3.fill"
        case .autoWatchReels: return "play.rectangle.fill"
        case .autoPoke: return "hand.point.right.fill"
        }
    }
}

struct AutomationConfig: Codable {
    var mode: AutomationMode = .feedInteraction
    var enableScroll: Bool = true
    var enableLike: Bool = true
    var enableComment: Bool = false
    var commentChancePercent: Int = 35
    var maxActions: Int = 30
    var minDelaySeconds: Int = 5
    var maxDelaySeconds: Int = 12
    var autoNavigateStartURL: Bool = true
    var keepScreenAwake: Bool = true
    var commentTemplatesText: String = "Bài viết hay quá!\nCảm ơn đã chia sẻ nhé\nTương tác chéo nha bạn ơi\nQuá đỉnh luôn"
    var groupTargetsText: String = ""
    var useDesktopUA: Bool = false

    var commentList: [String] {
        commentTemplatesText
            .components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
    }

    var groupTargetList: [String] {
        groupTargetsText
            .components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
    }
}

struct SavedAccount: Identifiable, Codable {
    var id: UUID = UUID()
    var name: String
    var uid: String
    var cookieString: String
    var savedAt: Date = Date()
}

struct LogEntry: Identifiable {
    let id = UUID()
    let timestamp: String
    let message: String
    let isError: Bool
}
