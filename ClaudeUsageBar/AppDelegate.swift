import AppKit
import WebKit

class AppDelegate: NSObject, NSApplicationDelegate {
    private var loginWindow: NSWindow?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleShowLogin(_:)),
            name: .showLoginWindow,
            object: nil
        )
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleCloseLogin),
            name: .closeLoginWindow,
            object: nil
        )
    }

    @objc private func handleShowLogin(_ note: Notification) {
        guard let webView = note.object as? WKWebView else { return }

        if loginWindow == nil {
            loginWindow = NSWindow(
                contentRect: NSRect(x: 0, y: 0, width: 480, height: 680),
                styleMask: [.titled, .closable, .resizable],
                backing: .buffered,
                defer: false
            )
            loginWindow?.isReleasedWhenClosed = false
            loginWindow?.title = "Log in to Claude.ai"
        }
        loginWindow?.contentView = webView
        loginWindow?.center()
        loginWindow?.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    @objc private func handleCloseLogin() {
        loginWindow?.close()
        loginWindow?.contentView = nil
    }
}
