import UIKit
import WebKit

@MainActor
final class GameViewController: UIViewController, WKNavigationDelegate, WKUIDelegate, WKScriptMessageHandler {
    private(set) var webView: WKWebView!
    private let saves = SaveStore()
    private let storeKit = FruityStoreKit()
    private let adManager = FruityAdManager()
    private var bannerHeightConstraint: NSLayoutConstraint!
    private var isHomeVisible = true

    private var root: URL {
        Bundle.main.resourceURL!.appendingPathComponent("Web", isDirectory: true)
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = UIColor(red: 1, green: 0.97, blue: 0.94, alpha: 1)

        let config = WKWebViewConfiguration()
        config.websiteDataStore = .default()
        config.preferences.javaScriptCanOpenWindowsAutomatically = false
        config.allowsInlineMediaPlayback = true

        let json = String(data: try! JSONSerialization.data(withJSONObject: saves.snapshot), encoding: .utf8)!
        let bridge = """
        (()=>{'use strict';const keys=new Set(['sugar-rush-odyssey-v2','sugar-rush-audio-v1','fruity_saga_v2_monetization']);
        const mirror=\(json),get=Storage.prototype.getItem,set=Storage.prototype.setItem,remove=Storage.prototype.removeItem;
        for(const [k,v] of Object.entries(mirror))try{set.call(localStorage,k,v);}catch{}
        Storage.prototype.getItem=function(k){if(this===localStorage&&keys.has(k)&&Object.hasOwn(mirror,k))return mirror[k];return get.call(this,k);};
        Storage.prototype.setItem=function(k,v){v=String(v);if(this===localStorage&&keys.has(k)){mirror[k]=v;try{set.call(localStorage,k,v);}catch{}window.webkit.messageHandlers.saveGame.postMessage({key:k,value:v});}else set.call(this,k,v);};
        Storage.prototype.removeItem=function(k){remove.call(this,k);if(this===localStorage&&keys.has(k)){delete mirror[k];window.webkit.messageHandlers.saveGame.postMessage({key:k,value:null});}};
        })();
        """
        config.userContentController.addUserScript(WKUserScript(source: bridge, injectionTime: .atDocumentStart, forMainFrameOnly: true))

        let handler = WeakBridgeHandler(self)
        config.userContentController.add(handler, name: "saveGame")
        config.userContentController.add(handler, name: "fruityStore")
        config.userContentController.add(handler, name: "fruityAds")

        webView = WKWebView(frame: .zero, configuration: config)
        webView.navigationDelegate = self
        webView.uiDelegate = self
        webView.isOpaque = false
        webView.backgroundColor = view.backgroundColor
        webView.scrollView.contentInsetAdjustmentBehavior = .never
        webView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(webView)

        let banner = adManager.prepareBanner(in: self)
        view.addSubview(banner)
        bannerHeightConstraint = banner.heightAnchor.constraint(equalToConstant: 54)

        NSLayoutConstraint.activate([
            webView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            webView.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor),
            webView.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor),
            webView.bottomAnchor.constraint(equalTo: banner.topAnchor),

            banner.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor),
            banner.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor),
            banner.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor),
            bannerHeightConstraint
        ])

        wireStoreCallbacks()
        updateBannerVisibility()
        loadGame()
    }

    private func wireStoreCallbacks() {
        storeKit.onStateChange = { [weak self] in
            self?.updateBannerVisibility()
            self?.pushStoreStateToWeb()
        }
        storeKit.onCoinsGranted = { [weak self] amount in
            self?.webView?.evaluateJavaScript("window.FruityNativeBridge?.grantCoins(\(amount))")
        }
        storeKit.onStarterGranted = { [weak self] in
            self?.webView?.evaluateJavaScript("window.FruityNativeBridge?.grantStarter()")
        }
        storeKit.onStatusMessage = { [weak self] msg in
            let safeMsg = msg.replacingOccurrences(of: "'", with: "\\'")
            self?.webView?.evaluateJavaScript("window.FruityNativeBridge?.notify('\(safeMsg)')")
        }
    }

    private func updateBannerVisibility() {
        // Ads are NEVER shown while a level is actively playing or when user owns VIP / Remove Ads.
        let showBanner = isHomeVisible && !storeKit.hasNoAds
        adManager.bannerView?.isHidden = !showBanner
        bannerHeightConstraint.constant = showBanner ? 54 : 0
        if showBanner {
            adManager.requestConsentAndStartAds(from: self, hasNoAds: false)
        }
    }

    private func pushStoreStateToWeb() {
        let payload: [String: Any] = [
            "vip": storeKit.isVIP,
            "noAds": storeKit.hasNoAds,
            "starterBought": storeKit.starterBought,
            "prices": storeKit.priceMap()
        ]
        if let data = try? JSONSerialization.data(withJSONObject: payload),
           let json = String(data: data, encoding: .utf8) {
            webView?.evaluateJavaScript("window.FruityNativeBridge?.syncStore(\(json))")
        }
    }

    private func loadGame() {
        webView.loadFileURL(root.appendingPathComponent("index.html"), allowingReadAccessTo: root)
    }

    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        guard message.frameInfo.isMainFrame,
              let url = message.frameInfo.request.url, GamePolicy.bundled(url, root: root),
              let body = message.body as? [String: Any] else { return }

        switch message.name {
        case "saveGame":
            guard let key = body["key"] as? String else { return }
            if body["value"] is NSNull { saves.save(key: key, value: nil) }
            else if let value = body["value"] as? String { saves.save(key: key, value: value) }

        case "fruityStore":
            let action = body["action"] as? String ?? ""
            if action == "buy", let pid = body["productId"] as? String {
                Task { await storeKit.purchase(productID: pid) }
            } else if action == "restore" {
                Task { await storeKit.restore() }
            } else if action == "sync" {
                Task { await storeKit.refresh(); pushStoreStateToWeb() }
            }

        case "fruityAds":
            let action = body["action"] as? String ?? ""
            if action == "setHome" {
                isHomeVisible = (body["home"] as? Bool) ?? true
                updateBannerVisibility()
            } else if action == "showInterstitial" {
                if !isHomeVisible { return } // Extra guard: never show during gameplay!
                adManager.showInterstitialIfReady(from: self, hasNoAds: storeKit.hasNoAds)
            } else if action == "showBetweenLevels" {
                adManager.showInterstitialIfReady(from: self, hasNoAds: storeKit.hasNoAds)
            }

        default:
            break
        }
    }

    func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        guard let url = action.request.url else { decisionHandler(.cancel); return }
        decisionHandler(GamePolicy.bundled(url, root: root) ? .allow : .cancel)
    }

    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
        loadGame()
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        pushStoreStateToWeb()
        updateBannerVisibility()
    }

    func webView(_ webView: WKWebView, runJavaScriptAlertPanelWithMessage message: String, initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping () -> Void) {
        let alert = UIAlertController(title: "Fruity Saga", message: String(message.prefix(1000)), preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default) { _ in completionHandler() })
        present(alert, animated: true)
    }
}

@MainActor
private final class WeakBridgeHandler: NSObject, WKScriptMessageHandler {
    weak var owner: GameViewController?
    init(_ owner: GameViewController) { self.owner = owner }
    func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) {
        owner?.userContentController(controller, didReceive: message)
    }
}
