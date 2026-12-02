import SwiftUI
import UIKit
import AppTrackingTransparency

#if canImport(GoogleMobileAds)
import GoogleMobileAds
#endif

#if canImport(UserMessagingPlatform)
import UserMessagingPlatform
#endif

enum AdMobConfig {
    static let appID = "ca-app-pub-8208574341643012~8117932540"

    static var libraryBannerUnitID: String {
        #if DEBUG
        return "ca-app-pub-3940256099942544/2435281174"
        #else
        return "ca-app-pub-8208574341643012/6804850877"
        #endif
    }
}

@MainActor
final class AdConsentCoordinator: ObservableObject {
    static let shared = AdConsentCoordinator()

    @Published private(set) var canRequestAds: Bool = false
    @Published private(set) var isPrivacyOptionsRequired: Bool = false
    private var didStartSDK = false
    private var didRequestFlow = false

    func prepareForLibraryIfNeeded(isPro: Bool) {
        guard !isPro else {
            canRequestAds = false
            return
        }
        guard !didRequestFlow else {
            refreshPrivacyStatus()
            return
        }
        didRequestFlow = true

        #if canImport(UserMessagingPlatform)
        let parameters = UMPRequestParameters()
        parameters.tagForUnderAgeOfConsent = false
        UMPConsentInformation.sharedInstance.requestConsentInfoUpdate(with: parameters) { [weak self] _ in
            Task { @MainActor in
                guard let self else { return }
                if let rootVC = Self.topViewController() {
                    UMPConsentForm.loadAndPresentIfRequired(from: rootVC) { _ in
                        Task { @MainActor in
                            await self.requestATTAndInitializeAds()
                        }
                    }
                } else {
                    await self.requestATTAndInitializeAds()
                }
            }
        }
        #else
        Task {
            await requestATTAndInitializeAds()
        }
        #endif
    }

    func presentPrivacyChoices() {
        #if canImport(UserMessagingPlatform)
        guard let rootVC = Self.topViewController() else { return }
        UMPConsentForm.presentPrivacyOptionsForm(from: rootVC) { [weak self] _ in
            Task { @MainActor in
                self?.refreshPrivacyStatus()
            }
        }
        #endif
    }

    private func requestATTAndInitializeAds() async {
        if ATTrackingManager.trackingAuthorizationStatus == .notDetermined {
            try? await Task.sleep(nanoseconds: 350_000_000)
            _ = await ATTrackingManager.requestTrackingAuthorization()
        }
        refreshPrivacyStatus()

        #if canImport(UserMessagingPlatform)
        let allowed = UMPConsentInformation.sharedInstance.canRequestAds
        #else
        let allowed = true
        #endif

        if allowed {
            startMobileAdsIfNeeded()
            canRequestAds = true
        }
    }

    private func refreshPrivacyStatus() {
        #if canImport(UserMessagingPlatform)
        isPrivacyOptionsRequired = (UMPConsentInformation.sharedInstance.privacyOptionsRequirementStatus == .required)
        #else
        isPrivacyOptionsRequired = false
        #endif
    }

    private func startMobileAdsIfNeeded() {
        guard !didStartSDK else { return }
        didStartSDK = true
        #if canImport(GoogleMobileAds)
        GADMobileAds.sharedInstance().start(completionHandler: nil)
        #endif
    }

    private static func topViewController() -> UIViewController? {
        guard let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
              let root = scene.windows.first(where: { $0.isKeyWindow })?.rootViewController else { return nil }
        var top = root
        while let presented = top.presentedViewController {
            top = presented
        }
        return top
    }
}

struct LibraryAdBannerSlot: View {
    let isPro: Bool
    @ObservedObject var consent = AdConsentCoordinator.shared
    @State private var adLoaded: Bool = false

    var body: some View {
        Group {
            if !isPro && consent.canRequestAds {
                #if canImport(GoogleMobileAds)
                AdaptiveBannerRepresentable(adLoaded: $adLoaded)
                    .frame(height: adLoaded ? 56 : 0)
                    .clipped()
                    .padding(.top, adLoaded ? 6 : 0)
                #else
                EmptyView()
                #endif
            }
        }
        .onAppear {
            consent.prepareForLibraryIfNeeded(isPro: isPro)
        }
    }
}

#if canImport(GoogleMobileAds)
private struct AdaptiveBannerRepresentable: UIViewControllerRepresentable {
    @Binding var adLoaded: Bool

    func makeCoordinator() -> Coordinator {
        Coordinator(adLoaded: $adLoaded)
    }

    func makeUIViewController(context: Context) -> UIViewController {
        let vc = UIViewController()
        vc.view.backgroundColor = .clear

        let width = max(320, UIScreen.main.bounds.width - 32)
        let adSize = GADCurrentOrientationAnchoredAdaptiveBannerAdSizeWithWidth(width)
        let banner = GADBannerView(adSize: adSize)
        banner.adUnitID = AdMobConfig.libraryBannerUnitID
        banner.rootViewController = vc
        banner.delegate = context.coordinator
        banner.translatesAutoresizingMaskIntoConstraints = false

        vc.view.addSubview(banner)
        NSLayoutConstraint.activate([
            banner.centerXAnchor.constraint(equalTo: vc.view.centerXAnchor),
            banner.bottomAnchor.constraint(equalTo: vc.view.bottomAnchor)
        ])

        banner.load(GADRequest())
        return vc
    }

    func updateUIViewController(_ uiViewController: UIViewController, context: Context) {}

    final class Coordinator: NSObject, GADBannerViewDelegate {
        @Binding var adLoaded: Bool

        init(adLoaded: Binding<Bool>) {
            _adLoaded = adLoaded
        }

        func bannerViewDidReceiveAd(_ bannerView: GADBannerView) {
            DispatchQueue.main.async {
                self.adLoaded = true
            }
        }

        func bannerView(_ bannerView: GADBannerView, didFailToReceiveAdWithError error: Error) {
            DispatchQueue.main.async {
                self.adLoaded = false
            }
        }
    }
}
#endif
