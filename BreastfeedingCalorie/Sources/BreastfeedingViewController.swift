import UIKit
import WebKit

@MainActor
final class BreastfeedingViewController: UIViewController, WKNavigationDelegate, WKUIDelegate, WKScriptMessageHandler {
    private var webView: WKWebView!
    private let storeKit = NursingStoreKit()
    private var root: URL { Bundle.main.resourceURL!.appendingPathComponent("Web", isDirectory: true) }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = UIColor(red: 1.0, green: 0.976, blue: 0.96, alpha: 1.0)

        let config = WKWebViewConfiguration()
        config.websiteDataStore = .default()
        config.preferences.javaScriptCanOpenWindowsAutomatically = false
        config.allowsInlineMediaPlayback = true
        config.userContentController.add(WeakBridge(self), name: "nursingStore")

        webView = WKWebView(frame: .zero, configuration: config)
        webView.navigationDelegate = self
        webView.uiDelegate = self
        webView.isOpaque = false
        webView.backgroundColor = view.backgroundColor
        webView.scrollView.contentInsetAdjustmentBehavior = .never
        webView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(webView)
        NSLayoutConstraint.activate([
            webView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            webView.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor),
            webView.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor),
            webView.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor)
        ])

        storeKit.onChange = { [weak self] in self?.pushState() }
        storeKit.onMessage = { [weak self] msg in
            let safe = msg.replacingOccurrences(of: "'", with: "\\'")
            self?.webView?.evaluateJavaScript("window.NursingV2Bridge?.notify('\(safe)')")
        }
        webView.loadFileURL(root.appendingPathComponent("index.html"), allowingReadAccessTo: root)
    }

    private func pushState() {
        let payload: [String: Any] = ["isPro": storeKit.isPro, "prices": storeKit.priceMap()]
        if let data = try? JSONSerialization.data(withJSONObject: payload),
           let json = String(data: data, encoding: .utf8) {
            webView?.evaluateJavaScript("window.NursingV2Bridge?.sync(\(json))")
        }
    }

    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        guard message.name == "nursingStore", message.frameInfo.isMainFrame,
              let body = message.body as? [String: Any] else { return }
        let action = body["action"] as? String ?? ""
        if action == "buy", let pid = body["productId"] as? String {
            Task { await storeKit.purchase(productID: pid) }
        } else if action == "restore" {
            Task { await storeKit.restore() }
        } else if action == "sync" {
            Task { await storeKit.refresh(); pushState() }
        }
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        pushState()
    }

    func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        guard let url = action.request.url else { decisionHandler(.cancel); return }
        decisionHandler(url.isFileURL ? .allow : .cancel)
    }
}

@MainActor
private final class WeakBridge: NSObject, WKScriptMessageHandler {
    weak var owner: BreastfeedingViewController?
    init(_ owner: BreastfeedingViewController) { self.owner = owner }
    func userContentController(_ c: WKUserContentController, didReceive m: WKScriptMessage) {
        owner?.userContentController(c, didReceive: m)
    }
}
