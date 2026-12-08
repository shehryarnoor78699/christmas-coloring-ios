import AppTrackingTransparency
import GoogleMobileAds
import UIKit
import UserMessagingPlatform

@MainActor
final class FruityAdManager: NSObject, GADBannerViewDelegate, GADFullScreenContentDelegate {
    #if DEBUG
    static let bannerUnitID = "ca-app-pub-3940256099942544/2435281174"
    static let interstitialUnitID = "ca-app-pub-3940256099942544/4411468910"
    #else
    static let bannerUnitID = "ca-app-pub-8208574341643012/9590628448"
    static let interstitialUnitID = "ca-app-pub-8208574341643012/3216791783"
    #endif

    private(set) var bannerView: GADBannerView?
    private var interstitialAd: GADInterstitialAd?
    private var sdkStarted = false
    private var consentRequested = false
    private var lastLoadedWidth: CGFloat = 0

    func prepareBanner(in hostVC: UIViewController) -> GADBannerView {
        if let existing = bannerView { return existing }
        let banner = GADBannerView()
        banner.adUnitID = Self.bannerUnitID
        banner.rootViewController = hostVC
        banner.delegate = self
        banner.translatesAutoresizingMaskIntoConstraints = false
        bannerView = banner
        return banner
    }

    func requestConsentAndStartAds(from hostVC: UIViewController, hasNoAds: Bool) {
        guard !hasNoAds else {
            bannerView?.isHidden = true
            return
        }
        guard !consentRequested else {
            startSDKIfAllowed(from: hostVC)
            return
        }
        consentRequested = true

        let params = UMPRequestParameters()
        UMPConsentInformation.sharedInstance.requestConsentInfoUpdate(with: params) { [weak self, weak hostVC] _ in
            Task { @MainActor in
                guard let self, let hostVC else { return }
                if UMPConsentInformation.sharedInstance.formStatus == .available {
                    UMPConsentForm.loadAndPresentIfRequired(from: hostVC) { [weak self, weak hostVC] _ in
                        Task { @MainActor in
                            guard let self, let hostVC else { return }
                            await self.requestATTIfNeeded()
                            self.startSDKIfAllowed(from: hostVC)
                        }
                    }
                } else {
                    await self.requestATTIfNeeded()
                    self.startSDKIfAllowed(from: hostVC)
                }
            }
        }
    }

    private func requestATTIfNeeded() async {
        if #available(iOS 14.5, *), ATTrackingManager.trackingAuthorizationStatus == .notDetermined {
            await withCheckedContinuation { continuation in
                ATTrackingManager.requestTrackingAuthorization { _ in
                    continuation.resume()
                }
            }
        }
    }

    private func startSDKIfAllowed(from hostVC: UIViewController) {
        if !sdkStarted {
            sdkStarted = true
            GADMobileAds.sharedInstance().start { [weak self, weak hostVC] _ in
                Task { @MainActor in
                    guard let self, let hostVC else { return }
                    self.loadBannerIfNeeded(width: hostVC.view.bounds.width)
                    self.preloadInterstitial()
                }
            }
        } else {
            loadBannerIfNeeded(width: hostVC.view.bounds.width)
            if interstitialAd == nil { preloadInterstitial() }
        }
    }

    func loadBannerIfNeeded(width: CGFloat) {
        guard sdkStarted, let banner = bannerView, width > 0 else { return }
        let safeWidth = max(320, floor(width))
        guard abs(safeWidth - lastLoadedWidth) >= 8 || banner.adSize.size.width == 0 else { return }
        lastLoadedWidth = safeWidth
        banner.adSize = GADCurrentOrientationAnchoredAdaptiveBannerAdSizeWithWidth(safeWidth)
        banner.load(GADRequest())
    }

    func preloadInterstitial() {
        guard sdkStarted, interstitialAd == nil else { return }
        GADInterstitialAd.load(withAdUnitID: Self.interstitialUnitID, request: GADRequest()) { [weak self] ad, _ in
            Task { @MainActor in
                self?.interstitialAd = ad
                self?.interstitialAd?.fullScreenContentDelegate = self
            }
        }
    }

    func showInterstitialIfReady(from hostVC: UIViewController, hasNoAds: Bool) {
        guard !hasNoAds else { return }
        if let ad = interstitialAd {
            interstitialAd = nil
            ad.present(fromRootViewController: hostVC)
        } else {
            preloadInterstitial()
        }
    }

    nonisolated func adDidDismissFullScreenContent(_ ad: GADFullScreenPresentingAd) {
        Task { @MainActor in
            self.preloadInterstitial()
        }
    }
}
