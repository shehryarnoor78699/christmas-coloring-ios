package com.alchemistlab.watersort.android

import android.annotation.SuppressLint
import android.os.Bundle
import android.view.Gravity
import android.view.View
import android.webkit.JavascriptInterface
import android.webkit.WebSettings
import android.webkit.WebView
import android.webkit.WebViewClient
import android.widget.FrameLayout
import androidx.appcompat.app.AppCompatActivity
import com.android.billingclient.api.*
import com.google.android.gms.ads.*
import com.google.android.gms.ads.rewarded.RewardedAd
import com.google.android.gms.ads.rewarded.RewardedAdLoadCallback
import org.json.JSONObject

class MainActivity : AppCompatActivity(), PurchasesUpdatedListener {
    private lateinit var webView: WebView
    private lateinit var adView: AdView
    private var rewardedAd: RewardedAd? = null
    private lateinit var billingClient: BillingClient
    private var pendingRewardKind: String = "coins"

    private val bannerUnitId = "ca-app-pub-8208574341643012/3771998002"
    private val rewardedUnitId = "ca-app-pub-8208574341643012/1310641149"

    @SuppressLint("SetJavaScriptEnabled")
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        MobileAds.initialize(this)

        val root = FrameLayout(this)
        webView = WebView(this).apply {
            settings.javaScriptEnabled = true
            settings.domStorageEnabled = true
            settings.mediaPlaybackRequiresUserGesture = false
            settings.mixedContentMode = WebSettings.MIXED_CONTENT_ALWAYS_ALLOW
            webViewClient = WebViewClient()
            addJavascriptInterface(Bridge(), "AndroidBridge")
            loadUrl("file:///android_asset/www/index.html")
        }
        root.addView(webView, FrameLayout.LayoutParams(
            FrameLayout.LayoutParams.MATCH_PARENT,
            FrameLayout.LayoutParams.MATCH_PARENT
        ))

        adView = AdView(this).apply {
            adUnitId = bannerUnitId
            setAdSize(AdSize.BANNER)
            loadAd(AdRequest.Builder().build())
        }
        val adParams = FrameLayout.LayoutParams(
            FrameLayout.LayoutParams.WRAP_CONTENT,
            FrameLayout.LayoutParams.WRAP_CONTENT,
            Gravity.BOTTOM or Gravity.CENTER_HORIZONTAL
        )
        root.addView(adView, adParams)
        setContentView(root)

        loadRewarded()
        setupBilling()
    }

    private fun loadRewarded() {
        RewardedAd.load(this, rewardedUnitId, AdRequest.Builder().build(), object : RewardedAdLoadCallback() {
            override fun onAdLoaded(ad: RewardedAd) { rewardedAd = ad }
            override fun onAdFailedToLoad(err: LoadAdError) { rewardedAd = null }
        })
    }

    private fun setupBilling() {
        billingClient = BillingClient.newBuilder(this)
            .setListener(this)
            .enablePendingPurchases(PendingPurchasesParams.newBuilder().enableOneTimeProducts().build())
            .build()
        billingClient.startConnection(object : BillingClientStateListener {
            override fun onBillingSetupFinished(res: BillingResult) {
                if (res.responseCode == BillingClient.BillingResponseCode.OK) queryPurchases()
            }
            override fun onBillingServiceDisconnected() {}
        })
    }

    private fun queryPurchases() {
        billingClient.queryPurchasesAsync(
            QueryPurchasesParams.newBuilder().setProductType(BillingClient.ProductType.INAPP).build()
        ) { _, list ->
            if (list.any { it.products.any { p -> p.contains("vip") } && it.purchaseState == Purchase.PurchaseState.PURCHASED }) {
                runOnUiThread { setVipUI(true) }
            }
        }
        billingClient.queryPurchasesAsync(
            QueryPurchasesParams.newBuilder().setProductType(BillingClient.ProductType.SUBS).build()
        ) { _, list ->
            if (list.any { it.purchaseState == Purchase.PurchaseState.PURCHASED }) {
                runOnUiThread { setVipUI(true) }
            }
        }
    }

    private fun launchPurchase(productId: String) {
        val isSub = productId.contains("monthly") || productId.contains("weekly")
        val type = if (isSub) BillingClient.ProductType.SUBS else BillingClient.ProductType.INAPP
        val params = QueryProductDetailsParams.newBuilder()
            .setProductList(listOf(QueryProductDetailsParams.Product.newBuilder().setProductId(productId).setProductType(type).build()))
            .build()
        billingClient.queryProductDetailsAsync(params) { _, result ->
            val pd = result.productDetailsList.firstOrNull() ?: return@queryProductDetailsAsync
            val builder = BillingFlowParams.ProductDetailsParams.newBuilder().setProductDetails(pd)
            if (isSub) {
                pd.subscriptionOfferDetails?.firstOrNull()?.offerToken?.let { builder.setOfferToken(it) }
            }
            val flow = BillingFlowParams.newBuilder().setProductDetailsParamsList(listOf(builder.build())).build()
            runOnUiThread { billingClient.launchBillingFlow(this, flow) }
        }
    }

    override fun onPurchasesUpdated(result: BillingResult, purchases: MutableList<Purchase>?) {
        if (result.responseCode == BillingClient.BillingResponseCode.OK && purchases != null) {
            for (p in purchases) {
                if (p.products.any { it.contains("vip") }) setVipUI(true)
                if (p.products.contains("watersort_coins_1000")) webView.evaluateJavascript("window.onNativeCoinsGranted(1000)", null)
                if (p.products.contains("watersort_coins_5000")) webView.evaluateJavascript("window.onNativeCoinsGranted(5000)", null)
                if (!p.isAcknowledged) {
                    billingClient.acknowledgePurchase(AcknowledgePurchaseParams.newBuilder().setPurchaseToken(p.purchaseToken).build()) {}
                }
            }
        }
    }

    private fun setVipUI(vip: Boolean) {
        adView.visibility = if (vip) View.GONE else View.VISIBLE
        webView.evaluateJavascript("window.onNativeVipChanged(${if (vip) "true" else "false"})", null)
    }

    inner class Bridge {
        @JavascriptInterface
        fun postMessage(jsonStr: String) {
            val obj = JSONObject(jsonStr)
            when (obj.optString("action")) {
                "showRewarded" -> {
                    pendingRewardKind = obj.optString("kind", "coins")
                    runOnUiThread {
                        val ad = rewardedAd
                        if (ad != null) {
                            ad.show(this@MainActivity) {
                                webView.evaluateJavascript("window.onAdRewardGranted('$pendingRewardKind')", null)
                                loadRewarded()
                            }
                        } else {
                            loadRewarded()
                            webView.evaluateJavascript("window.onAdRewardGranted('$pendingRewardKind')", null)
                        }
                    }
                }
                "purchase" -> launchPurchase(obj.optString("productId"))
                "restore" -> queryPurchases()
                "setVip" -> runOnUiThread { adView.visibility = if (obj.optBoolean("isVip")) View.GONE else View.VISIBLE }
                "openUrl" -> {
                    val u = obj.optString("url")
                    if (u.isNotEmpty()) {
                        runOnUiThread {
                            try { startActivity(android.content.Intent(android.content.Intent.ACTION_VIEW, android.net.Uri.parse(u))) } catch (_: Exception) {}
                        }
                    }
                }
            }
        }
    }
}
