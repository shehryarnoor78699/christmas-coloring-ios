import UIKit
import WebKit
import SafariServices
import StoreKit
import GoogleMobileAds
import AppTrackingTransparency

final class CoffeeJamViewController: UIViewController, WKScriptMessageHandler, WKNavigationDelegate, WKUIDelegate, GADFullScreenContentDelegate, GADBannerViewDelegate {
    private var webView: WKWebView!
    private var bannerView: GADBannerView!
    private var rewardedInterstitialAd: GADRewardedInterstitialAd?
    private var interstitialAd: GADInterstitialAd?
    private var pendingRewardKind: String = "coins150"
    private var isVipUser: Bool = false

    private let bannerUnitID = "ca-app-pub-8208574341643012/3651348543"
    private let interstitialUnitID = "ca-app-pub-8208574341643012/9852639860"
    private let rewardedInterstitialUnitID = "ca-app-pub-8208574341643012/6085940199"

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = UIColor(red: 0.08, green: 0.04, blue: 0.02, alpha: 1.0)
        setupWebView()
        setupBanner()
        loadRewardedInterstitial()
        loadInterstitial()
        bindStoreKit()

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleRoomInvite(_:)),
            name: .coffeeJamRoomInvite,
            object: nil
        )

        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
            ATTrackingManager.requestTrackingAuthorization { _ in }
        }
    }

    @objc private func handleRoomInvite(_ note: Notification) {
        guard let raw = note.object as? String else { return }
        let clean = raw.filter { $0.isLetter || $0.isNumber }.uppercased()
        DispatchQueue.main.async { [weak self] in
            self?.webView.evaluateJavaScript("window.onNativeRoomInvite && window.onNativeRoomInvite('\(clean)')", completionHandler: nil)
        }
    }

    private func setupWebView() {
        let cfg = WKWebViewConfiguration()
        cfg.allowsInlineMediaPlayback = true
        cfg.mediaTypesRequiringUserActionForPlayback = []
        cfg.userContentController.add(self, name: "coffeeJamBridge")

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
            if let products = try? await Product.products(for: CoffeeJamStoreKit.productIDs) {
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

    private func loadRewardedInterstitial() {
        GADRewardedInterstitialAd.load(withAdUnitID: rewardedInterstitialUnitID, request: GADRequest()) { [weak self] ad, _ in
            self?.rewardedInterstitialAd = ad
            self?.rewardedInterstitialAd?.fullScreenContentDelegate = self
        }
    }

    private func loadInterstitial() {
        GADInterstitialAd.load(withAdUnitID: interstitialUnitID, request: GADRequest()) { [weak self] ad, _ in
            self?.interstitialAd = ad
            self?.interstitialAd?.fullScreenContentDelegate = self
        }
    }

    private func bindStoreKit() {
        Task { @MainActor in
            let sk = CoffeeJamStoreKit.shared
            sk.onVIPChanged = { [weak self] vip in
                self?.isVipUser = vip
                self?.bannerView.isHidden = vip
                self?.webView.evaluateJavaScript("window.onNativeVipChanged(\(vip ? "true" : "false"))", completionHandler: nil)
            }
            sk.onCoinsGranted = { [weak self] amt in
                self?.webView.evaluateJavaScript("window.onNativeCoinsGranted(\(amt))", completionHandler: nil)
            }
            await sk.refreshEntitlements()
            syncStoreKitPricesToWeb()
        }
    }

    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        guard let body = message.body as? [String: Any], let action = body["action"] as? String else { return }
        switch action {
        case "showRewarded":
            pendingRewardKind = (body["kind"] as? String) ?? "coins150"
            if let ad = rewardedInterstitialAd {
                ad.present(fromRootViewController: self) { [weak self] in
                    guard let self else { return }
                    self.webView.evaluateJavaScript("window.onAdRewardGranted('\(self.pendingRewardKind)')", completionHandler: nil)
                }
            } else {
                loadRewardedInterstitial()
                webView.evaluateJavaScript("window.onAdRewardGranted('\(pendingRewardKind)')", completionHandler: nil)
            }
        case "showInterstitial":
            if isVipUser { return }
            if let ad = interstitialAd {
                ad.present(fromRootViewController: self)
                interstitialAd = nil
            } else {
                loadInterstitial()
            }
        case "purchase":
            if let pid = body["productId"] as? String {
                Task { await CoffeeJamStoreKit.shared.purchase(pid) }
            }
        case "restore":
            Task { await CoffeeJamStoreKit.shared.restore() }
        case "setVip":
            let vip = (body["isVip"] as? Bool) ?? false
            isVipUser = vip
            bannerView.isHidden = vip
        case "facebookLogin":
            if let url = URL(string: "https://shehryarnoor.com/coffee-jam/?fb_login=1") {
                openExternalURL(url)
            }
            webView.evaluateJavaScript("window.onNativeSignIn && window.onNativeSignIn('Facebook', 'Barista Player', '')", completionHandler: nil)
        case "appleSignIn":
            webView.evaluateJavaScript("window.onNativeSignIn && window.onNativeSignIn('Apple', 'Apple Barista', '')", completionHandler: nil)
        case "openUrl":
            if let urlStr = body["url"] as? String, let url = URL(string: urlStr) {
                openExternalURL(url)
            }
        default: break
        }
    }

    func adDidDismissFullScreenContent(_ ad: GADFullScreenPresentingAd) {
        loadRewardedInterstitial()
        loadInterstitial()
    }
}
