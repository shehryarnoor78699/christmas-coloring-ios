import UIKit
import WebKit
import SafariServices
import StoreKit
import GoogleMobileAds
import AppTrackingTransparency

final class WaterSortViewController: UIViewController, WKScriptMessageHandler, WKNavigationDelegate, WKUIDelegate, GADFullScreenContentDelegate, GADBannerViewDelegate {
    private var webView: WKWebView!
    private var bannerView: GADBannerView!
    private var rewardedAd: GADRewardedAd?
    private var pendingRewardKind: String = "coins"
    private let bannerUnitID = "ca-app-pub-8208574341643012/6889115936"
    private let rewardedUnitID = "ca-app-pub-8208574341643012/4866742776"

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = UIColor(red: 0.04, green: 0.14, blue: 0.18, alpha: 1.0)
        setupWebView()
        setupBanner()
        loadRewarded()
        bindStoreKit()

        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
            ATTrackingManager.requestTrackingAuthorization { _ in }
        }
    }

    private func setupWebView() {
        let cfg = WKWebViewConfiguration()
        cfg.allowsInlineMediaPlayback = true
        cfg.mediaTypesRequiringUserActionForPlayback = []
        cfg.userContentController.add(self, name: "alchemistBridge")

        webView = WKWebView(frame: .zero, configuration: cfg)
        webView.navigationDelegate = self
        webView.uiDelegate = self
        webView.translatesAutoresizingMaskIntoConstraints = false
        webView.scrollView.bounces = false
        webView.isOpaque = false
        webView.backgroundColor = .clear
        view.addSubview(webView)

        NSLayoutConstraint.activate([
            webView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            webView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            webView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            webView.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor)
        ])

        if let url = Bundle.main.url(forResource: "index", withExtension: "html", subdirectory: "www") {
            webView.loadFileURL(url, allowingReadAccessTo: url.deletingLastPathComponent())
        }
    }

    private func openExternalURL(_ url: URL) {
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            if let scheme = url.scheme?.lowercased(), scheme == "http" || scheme == "https" {
                let safari = SFSafariViewController(url: url)
                safari.modalPresentationStyle = .pageSheet
                self.present(safari, animated: true)
            } else {
                UIApplication.shared.open(url, options: [:], completionHandler: nil)
            }
        }
    }

    func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        if let url = navigationAction.request.url, let scheme = url.scheme?.lowercased(), (scheme == "http" || scheme == "https") {
            openExternalURL(url)
            decisionHandler(.cancel)
            return
        }
        decisionHandler(.allow)
    }

    func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration, for navigationAction: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
        if let url = navigationAction.request.url {
            openExternalURL(url)
        }
        return nil
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        syncStoreKitPricesToWeb()
    }

    private func syncStoreKitPricesToWeb() {
        Task { @MainActor [weak self] in
            guard let self else { return }
            if let products = try? await Product.products(for: WaterSortStoreKit.productIDs) {
                var dict: [String: String] = [:]
                for p in products {
                    dict[p.id] = p.displayPrice
                }
                if let data = try? JSONSerialization.data(withJSONObject: dict),
                   let json = String(data: data, encoding: .utf8) {
                    self.webView.evaluateJavaScript("window.onNativeProductPrices && window.onNativeProductPrices(\(json))", completionHandler: nil)
                }
            }
        }
    }

    private func setupBanner() {
        bannerView = GADBannerView(adSize: GADAdSizeBanner)
        bannerView.adUnitID = bannerUnitID
        bannerView.rootViewController = self
        bannerView.delegate = self
        bannerView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(bannerView)

        NSLayoutConstraint.activate([
            bannerView.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -4),
            bannerView.centerXAnchor.constraint(equalTo: view.centerXAnchor)
        ])
        bannerView.load(GADRequest())
    }

    private func loadRewarded() {
        GADRewardedAd.load(withAdUnitID: rewardedUnitID, request: GADRequest()) { [weak self] ad, _ in
            self?.rewardedAd = ad
            self?.rewardedAd?.fullScreenContentDelegate = self
        }
    }

    private func bindStoreKit() {
        Task { @MainActor in
            let sk = WaterSortStoreKit.shared
            sk.onVIPChanged = { [weak self] vip in
                self?.bannerView.isHidden = vip
                self?.webView.evaluateJavaScript("window.onNativeVipChanged(\(vip ? "true" : "false"))")
            }
            sk.onCoinsGranted = { [weak self] amt in
                self?.webView.evaluateJavaScript("window.onNativeCoinsGranted(\(amt))")
            }
            await sk.refreshEntitlements()
            syncStoreKitPricesToWeb()
        }
    }

    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        guard let body = message.body as? [String: Any], let action = body["action"] as? String else { return }
        switch action {
        case "showRewarded":
            pendingRewardKind = (body["kind"] as? String) ?? "coins"
            if let ad = rewardedAd {
                ad.present(fromRootViewController: self) { [weak self] in
                    guard let self else { return }
                    self.webView.evaluateJavaScript("window.onAdRewardGranted('\(self.pendingRewardKind)')")
                }
            } else {
                loadRewarded()
                webView.evaluateJavaScript("window.onAdRewardGranted('\(pendingRewardKind)')")
            }
        case "purchase":
            if let pid = body["productId"] as? String {
                Task { await WaterSortStoreKit.shared.purchase(pid) }
            }
        case "restore":
            Task { await WaterSortStoreKit.shared.restore() }
        case "setVip":
            let vip = (body["isVip"] as? Bool) ?? false
            bannerView.isHidden = vip
        case "openUrl":
            if let urlStr = body["url"] as? String, let url = URL(string: urlStr) {
                openExternalURL(url)
            }
        default: break
        }
    }

    func adDidDismissFullScreenContent(_ ad: GADFullScreenPresentingAd) {
        loadRewarded()
    }
}
