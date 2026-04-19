import Foundation
import WebKit
import SwiftUI

@MainActor
class UsageService: NSObject, ObservableObject {
    @Published var data: UsageData?
    @Published var sessionPercent: Int = 0
    @Published var isLoading = false
    @Published var needsLogin = false

    var usageColor: Color {
        .usageColor(for: sessionPercent)
    }

    private(set) var webView: WKWebView!
    private var timer: Timer?
    private let usageURL = URL(string: "https://claude.ai/settings/usage")!

    override init() {
        super.init()
        setupWebView()
        startTimer()
        fetch()
    }

    private func setupWebView() {
        let config = WKWebViewConfiguration()
        config.userContentController.add(self, name: "usageData")

        let script = WKUserScript(
            source: extractionJS,
            injectionTime: .atDocumentEnd,
            forMainFrameOnly: true
        )
        config.userContentController.addUserScript(script)

        webView = WKWebView(frame: .zero, configuration: config)
        webView.navigationDelegate = self
    }

    func fetch() {
        isLoading = true
        webView.load(URLRequest(url: usageURL))
    }

    private func startTimer() {
        timer = Timer.scheduledTimer(withTimeInterval: 300, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.fetch() }
        }
    }

    // Injected after page renders — extracts text and posts structured data back via message handler
    private var extractionJS: String {
        """
        function extractUsageData() {
            try {
                const text = document.body ? document.body.innerText : '';
                if (!text || text.length < 100) return;
                const result = {};

                let m = text.match(/Current session[\\s\\S]{0,200}?(\\d+)%\\s*used/);
                if (m) result.sessionPercent = parseInt(m[1]);

                m = text.match(/Resets in ([^\\n]+)/);
                if (m) result.sessionResetsIn = m[1].trim();

                m = text.match(/All models[\\s\\S]{0,100}?(\\d+)%\\s*used/);
                if (m) result.weeklyAllModels = parseInt(m[1]);

                m = text.match(/Sonnet only[\\s\\S]{0,100}?(\\d+)%\\s*used/);
                if (m) result.weeklySonnet = parseInt(m[1]);

                m = text.match(/Claude Design[\\s\\S]{0,100}?(\\d+)%\\s*used/);
                if (m) result.weeklyClaudeDesign = parseInt(m[1]);

                m = text.match(/(\\d+)\\s*\\/\\s*(\\d+)\\s*\\nDaily/);
                if (m) { result.routineRunsUsed = parseInt(m[1]); result.routineRunsMax = parseInt(m[2]); }

                m = text.match(/\\$([\\d.]+)\\s*spent/);
                if (m) result.extraSpent = parseFloat(m[1]);

                m = text.match(/\\$([\\d.]+)\\s*\\nCurrent balance/);
                if (m) result.extraBalance = parseFloat(m[1]);

                if (Object.keys(result).length > 1) {
                    window.webkit.messageHandlers.usageData.postMessage(JSON.stringify(result));
                }
            } catch(e) {}
        }
        setTimeout(extractUsageData, 2000);
        setTimeout(extractUsageData, 5000);
        """
    }
}

extension UsageService: WKNavigationDelegate {
    nonisolated func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        Task { @MainActor in
            let path = webView.url?.path ?? ""
            if path.contains("login") || path.contains("auth") || path == "/" {
                self.needsLogin = true
                self.isLoading = false
                NotificationCenter.default.post(name: .showLoginWindow, object: webView)
            }
        }
    }

    nonisolated func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        Task { @MainActor in self.isLoading = false }
    }
}

extension UsageService: WKScriptMessageHandler {
    nonisolated func userContentController(
        _ userContentController: WKUserContentController,
        didReceive message: WKScriptMessage
    ) {
        guard let body = message.body as? String,
              let json = body.data(using: .utf8),
              let dict = try? JSONSerialization.jsonObject(with: json) as? [String: Any]
        else { return }

        Task { @MainActor in
            var d = UsageData()
            d.sessionPercent      = dict["sessionPercent"]      as? Int ?? 0
            d.sessionResetsIn     = dict["sessionResetsIn"]     as? String ?? ""
            d.weeklyAllModels     = dict["weeklyAllModels"]     as? Int ?? 0
            d.weeklySonnet        = dict["weeklySonnet"]        as? Int ?? 0
            d.weeklyClaudeDesign  = dict["weeklyClaudeDesign"]  as? Int ?? 0
            d.routineRunsUsed     = dict["routineRunsUsed"]     as? Int ?? 0
            d.routineRunsMax      = dict["routineRunsMax"]      as? Int ?? 15
            d.extraSpent          = dict["extraSpent"]          as? Double ?? 0
            d.extraBalance        = dict["extraBalance"]        as? Double ?? 0
            d.lastUpdated = .now

            self.data = d
            self.sessionPercent = d.sessionPercent
            self.isLoading = false
            self.needsLogin = false
            NotificationCenter.default.post(name: .closeLoginWindow, object: nil)
        }
    }
}
