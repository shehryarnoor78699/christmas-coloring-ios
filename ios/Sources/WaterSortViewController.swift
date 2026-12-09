import UIKit
import WebKit
import GoogleMobileAds
import AppTrackingTransparency

final class WaterSortViewController: UIViewController, WKScriptMessageHandler, GADFullScreenContentDelegate, GADBannerViewDelegate {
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
        default: break
        }
    }

    func adDidDismissFullScreenContent(_ ad: GADFullScreenPresentingAd) {
        loadRewarded()
    }
}
