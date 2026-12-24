import Foundation

enum JSScripts {

    static func escapeForJS(_ input: String) -> String {
        return input
            .replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: "\"", with: "\\\"")
            .replacingOccurrences(of: "\n", with: "\\n")
            .replacingOccurrences(of: "\r", with: "")
            .replacingOccurrences(of: "'", with: "\\'")
    }

    /// Cuộn trang mượt giống người dùng thật
    static func smoothScroll(distanceMin: Int = 350, distanceMax: Int = 750) -> String {
        return """
        (() => {
            const dist = Math.floor(Math.random() * (\(distanceMax) - \(distanceMin) + 1)) + \(distanceMin);
            window.scrollBy({ top: dist, left: 0, behavior: 'smooth' });
            return 'SCROLLED:' + dist;
        })();
        """
    }

    /// Tự động bấm nút Thích / Like chưa được bấm trong vùng nhìn thấy
    static func clickVisibleLike() -> String {
        return """
        (() => {
            const vh = window.innerHeight || 800;
            const candidates = Array.from(document.querySelectorAll('div[role="button"], a[role="button"], button, span[role="button"]'));
            for (const el of candidates) {
                const rect = el.getBoundingClientRect();
                if (rect.width < 10 || rect.height < 10) continue;
                if (rect.top < 40 || rect.bottom > vh - 40) continue;

                const label = (el.getAttribute('aria-label') || el.innerText || '').trim().toLowerCase();
                const pressed = el.getAttribute('aria-pressed');
                const alreadyLiked = pressed === 'true' || label.includes('bỏ thích') || label.includes('unlike') || label.includes('remove');
                if (alreadyLiked) continue;

                const isLike = (label === 'thích' || label === 'like' || label.startsWith('thích ') || label.startsWith('like '));
                if (isLike && !el.dataset.fbAutoDone) {
                    el.dataset.fbAutoDone = '1';
                    el.click();
                    return 'LIKED';
                }
            }
            return 'NO_LIKE_BUTTON';
        })();
        """
    }

    /// Mở ô bình luận của bài viết hiện tại và gửi bình luận
    static func commentOnVisiblePost(text: String) -> String {
        let safeText = escapeForJS(text)
        return """
        (() => {
            const msg = "\(safeText)";
            const vh = window.innerHeight || 800;

            function fillAndSubmit() {
                const box = document.querySelector('textarea[name="comment_text"], textarea[placeholder*="bình luận"], textarea[placeholder*="comment"], div[contenteditable="true"][role="textbox"]');
                if (!box) return false;
                box.focus();
                if (box.tagName === 'TEXTAREA' || box.tagName === 'INPUT') {
                    box.value = msg;
                    box.dispatchEvent(new Event('input', { bubbles: true }));
                    box.dispatchEvent(new Event('change', { bubbles: true }));
                } else {
                    document.execCommand('insertText', false, msg);
                }

                const submitBtns = Array.from(document.querySelectorAll('button[type="submit"], div[role="button"], button'));
                for (const b of submitBtns) {
                    const txt = (b.getAttribute('aria-label') || b.innerText || '').trim().toLowerCase();
                    if (txt === 'đăng' || txt === 'gửi' || txt === 'post' || txt === 'send' || txt === 'bình luận' || txt === 'comment') {
                        const r = b.getBoundingClientRect();
                        if (r.width > 0 && r.height > 0) {
                            b.click();
                            return true;
                        }
                    }
                }
                return false;
            }

            if (fillAndSubmit()) return 'COMMENTED_DIRECT';

            const btns = Array.from(document.querySelectorAll('div[role="button"], a[role="button"], button, a'));
            for (const el of btns) {
                const rect = el.getBoundingClientRect();
                if (rect.top < 40 || rect.bottom > vh - 40 || rect.width < 10) continue;
                const label = (el.getAttribute('aria-label') || el.innerText || '').trim().toLowerCase();
                if ((label === 'bình luận' || label === 'comment' || label.includes('viết bình luận')) && !el.dataset.fbAutoCmt) {
                    el.dataset.fbAutoCmt = '1';
                    el.click();
                    setTimeout(() => { fillAndSubmit(); }, 1500);
                    return 'COMMENT_TRIGGERED';
                }
            }
            return 'NO_COMMENT_TARGET';
        })();
        """
    }

    /// Tự động bấm nút Thêm bạn bè (Add Friend)
    static func clickAddFriend() -> String {
        return """
        (() => {
            const candidates = Array.from(document.querySelectorAll('div[role="button"], button, a[role="button"]'));
            for (const el of candidates) {
                const rect = el.getBoundingClientRect();
                if (rect.width < 20 || rect.height < 15) continue;
                const label = (el.getAttribute('aria-label') || el.innerText || '').trim().toLowerCase();
                if ((label === 'thêm bạn bè' || label === 'add friend' || label.startsWith('thêm bạn bè')) && !el.dataset.fbAutoAdd) {
                    el.dataset.fbAutoAdd = '1';
                    el.scrollIntoView({ behavior: 'smooth', block: 'center' });
                    el.click();
                    return 'ADDED_FRIEND';
                }
            }
            window.scrollBy({ top: 500, behavior: 'smooth' });
            return 'NO_ADD_BUTTON';
        })();
        """
    }

    /// Tự động bấm Xác nhận (Confirm) lời mời kết bạn
    static func clickAcceptFriend() -> String {
        return """
        (() => {
            const candidates = Array.from(document.querySelectorAll('div[role="button"], button, a[role="button"]'));
            for (const el of candidates) {
                const rect = el.getBoundingClientRect();
                if (rect.width < 20 || rect.height < 15) continue;
                const label = (el.getAttribute('aria-label') || el.innerText || '').trim().toLowerCase();
                if ((label === 'xác nhận' || label === 'confirm' || label === 'chấp nhận') && !el.dataset.fbAutoAcc) {
                    el.dataset.fbAutoAcc = '1';
                    el.scrollIntoView({ behavior: 'smooth', block: 'center' });
                    el.click();
                    return 'ACCEPTED_FRIEND';
                }
            }
            window.scrollBy({ top: 500, behavior: 'smooth' });
            return 'NO_ACCEPT_BUTTON';
        })();
        """
    }

    /// Tự động bấm Tham gia nhóm (Join Group)
    static func clickJoinGroup() -> String {
        return """
        (() => {
            const candidates = Array.from(document.querySelectorAll('div[role="button"], button, a[role="button"]'));
            for (const el of candidates) {
                const rect = el.getBoundingClientRect();
                if (rect.width < 20 || rect.height < 15) continue;
                const label = (el.getAttribute('aria-label') || el.innerText || '').trim().toLowerCase();
                if ((label === 'tham gia nhóm' || label === 'join group' || label === 'tham gia' || label === 'join') && !el.dataset.fbAutoJoin) {
                    el.dataset.fbAutoJoin = '1';
                    el.click();
                    return 'JOINED_GROUP';
                }
            }
            return 'NO_JOIN_BUTTON';
        })();
        """
    }

    /// Tự động bấm Chọc lại / Chọc (Poke)
    static func clickPoke() -> String {
        return """
        (() => {
            const candidates = Array.from(document.querySelectorAll('div[role="button"], button, a[role="button"]'));
            for (const el of candidates) {
                const rect = el.getBoundingClientRect();
                if (rect.width < 20 || rect.height < 15) continue;
                const label = (el.getAttribute('aria-label') || el.innerText || '').trim().toLowerCase();
                if ((label === 'chọc lại' || label === 'poke back' || label === 'chọc' || label === 'poke') && !el.dataset.fbAutoPoke) {
                    el.dataset.fbAutoPoke = '1';
                    el.click();
                    return 'POKED';
                }
            }
            window.scrollBy({ top: 450, behavior: 'smooth' });
            return 'NO_POKE_BUTTON';
        })();
        """
    }

    /// Tự động lướt Reels / Video
    static func nextReel() -> String {
        return """
        (() => {
            const nextBtn = document.querySelector('div[aria-label*="Tiếp"], div[aria-label*="Next"], button[aria-label*="Next"]');
            if (nextBtn) {
                nextBtn.click();
                return 'NEXT_REEL_BTN';
            }
            window.scrollBy({ top: window.innerHeight || 750, behavior: 'smooth' });
            return 'NEXT_REEL_SCROLL';
        })();
        """
    }
}
