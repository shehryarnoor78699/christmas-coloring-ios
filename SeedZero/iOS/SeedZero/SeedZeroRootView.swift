import SwiftUI

struct SeedZeroRootView: View {
    @EnvironmentObject var proStore: SeedZeroProStore
    @EnvironmentObject var scanStore: SeedZeroScanStore

    @State private var selectedTab: Int = 0
    @State private var ocrMode: Bool = false
    @State private var torchOn: Bool = false
    @State private var snapshotTrigger: Int = 0
    @State private var manualInput: String = ""
    @State private var searchQuery: String = ""
    @State private var showProAlert: Bool = false

    private let obsidian = Color(red: 0.055, green: 0.051, blue: 0.043)
    private let cardBg = Color(red: 0.098, green: 0.090, blue: 0.075)
    private let gold = Color(red: 0.961, green: 0.725, blue: 0.259)

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("SeedZero")
                        .font(.system(size: 22, weight: .heavy, design: .rounded))
                        .foregroundColor(gold)
                    Text("Seed Oil & Ingredient Label Scanner")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(.gray)
                }
                Spacer()
                Button {
                    selectedTab = 3
                } label: {
                    Text(proStore.isPro ? "PRO ACTIVE" : "PRO · \(proStore.freeScansRemaining) FREE")
                        .font(.system(size: 11.5, weight: .bold))
                        .foregroundColor(.black)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 7)
                        .background(gold)
                        .clipShape(Capsule())
                }
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 14)
            .background(Color(red: 0.078, green: 0.071, blue: 0.059))

            TabView(selection: $selectedTab) {
                scannerTab
                    .tag(0)
                    .tabItem { Label("Scanner", systemImage: "viewfinder") }

                verdictTab
                    .tag(1)
                    .tabItem { Label("Verdict", systemImage: "drop.triangle.fill") }

                guideTab
                    .tag(2)
                    .tabItem { Label("Oil Guide", systemImage: "flame.fill") }

                proTab
                    .tag(3)
                    .tabItem { Label("Pro", systemImage: "crown.fill") }
            }
            .tint(gold)
        }
        .background(obsidian)
        .alert("Unlock SeedZero Pro", isPresented: $showProAlert) {
            Button("View Lifetime Pro") { selectedTab = 3 }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("You've used all 3 free live scans. Unlock SeedZero Pro once (\(proStore.formattedPrice) lifetime, zero subscriptions) for unlimited barcode & ingredient OCR checks.")
        }
    }

    private var scannerTab: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Picker("Mode", selection: $ocrMode) {
                    Text("Barcode Scan").tag(false)
                    Text("Ingredient Label OCR").tag(true)
                }
                .pickerStyle(.segmented)

                ZStack(alignment: .bottom) {
                    CameraBarcodeOCRView(
                        ocrMode: ocrMode,
                        torchOn: torchOn,
                        snapshotTrigger: snapshotTrigger,
                        onBarcode: { code in
                            guard proStore.canScanLive else { showProAlert = true; return }
                            proStore.recordLiveScan()
                            Task {
                                let rep = await scanStore.lookupBarcode(code)
                                scanStore.record(rep)
                                selectedTab = 1
                            }
                        },
                        onOcrText: { text in
                            proStore.recordLiveScan()
                            let rep = SeedOilCatalog.analyze(barcode: "LABEL-OCR", name: "Scanned Packaging Label", brand: "On-Device Vision OCR", ingredients: text)
                            scanStore.record(rep)
                            selectedTab = 1
                        }
                    )
                    .frame(height: 255)
                    .clipShape(RoundedRectangle(cornerRadius: 22))
                    .overlay(RoundedRectangle(cornerRadius: 22).stroke(gold, lineWidth: 2))

                    RoundedRectangle(cornerRadius: 16)
                        .stroke(gold.opacity(0.9), lineWidth: 2.5)
                        .frame(height: 145)
                        .padding(.horizontal, 28)
                        .padding(.bottom, 56)

                    HStack {
                        Text(ocrMode ? "Frame printed 'Ingredients:' & tap Detect Oils" : "Align product barcode inside gold frame")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundColor(.white)
                        Spacer()
                        Button {
                            torchOn.toggle()
                        } label: {
                            Label(torchOn ? "On" : "Torch", systemImage: torchOn ? "flashlight.on.fill" : "flashlight.off.fill")
                                .font(.system(size: 12, weight: .bold))
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(gold.opacity(0.25))
                                .foregroundColor(gold)
                                .clipShape(Capsule())
                        }
                    }
                    .padding(12)
                    .background(Color.black.opacity(0.65))
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                    .padding(8)
                }

                if ocrMode {
                    Button {
                        guard proStore.canScanLive else { showProAlert = true; return }
                        snapshotTrigger += 1
                    } label: {
                        HStack {
                            Image(systemName: "text.viewfinder")
                            Text("Detect Seed Oils on Label Now")
                                .fontWeight(.heavy)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(gold)
                        .foregroundColor(.black)
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                    }
                }

                VStack(alignment: .leading, spacing: 10) {
                    Text("Check Barcode or Paste Ingredients")
                        .font(.system(size: 15.5, weight: .bold))
                        .foregroundColor(.white)
                    TextField("Barcode (0071100004120) or paste: Soybean Oil, Canola, Rapeseed…", text: $manualInput, axis: .vertical)
                        .lineLimit(1...3)
                        .padding(12)
                        .background(obsidian)
                        .clipShape(RoundedRectangle(cornerRadius: 12))

                    Button {
                        let trimmed = manualInput.trimmingCharacters(in: .whitespacesAndNewlines)
                        guard !trimmed.isEmpty else { return }
                        guard proStore.canScanLive else { showProAlert = true; return }
                        proStore.recordLiveScan()
                        if trimmed.allSatisfy(\.isNumber) && trimmed.count >= 6 {
                            Task {
                                let rep = await scanStore.lookupBarcode(trimmed)
                                scanStore.record(rep)
                                selectedTab = 1
                            }
                        } else {
                            let rep = SeedOilCatalog.analyze(barcode: "CUSTOM", name: "Custom Label Check", brand: "Direct Analysis", ingredients: trimmed)
                            scanStore.record(rep)
                            selectedTab = 1
                        }
                    } label: {
                        HStack {
                            if scanStore.isFetching { ProgressView().tint(.black) }
                            Text("Run Instant Seed Oil Check")
                                .fontWeight(.heavy)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 13)
                        .background(gold)
                        .foregroundColor(.black)
                        .clipShape(RoundedRectangle(cornerRadius: 13))
                    }
                }
                .padding(16)
                .background(cardBg)
                .clipShape(RoundedRectangle(cornerRadius: 18))

                Text("Grocery Aisle Quick Verdicts (Tap to Inspect)")
                    .font(.system(size: 15.5, weight: .bold))
                    .foregroundColor(.white)
                    .padding(.top, 4)

                ForEach(SeedOilCatalog.samples) { sample in
                    Button {
                        scanStore.record(sample, save: false)
                        selectedTab = 1
                    } label: {
                        productRow(sample)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(16)
        }
        .background(obsidian)
    }

    private var verdictTab: some View {
        let v = scanStore.currentVerdict
        return ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                VStack(spacing: 8) {
                    Text(v.hasSeedOils ? "⛔ \(v.bannerTitle)" : (v.hasCautionFat ? "⚠️ \(v.bannerTitle)" : "✅ \(v.bannerTitle)"))
                        .font(.system(size: 13.5, weight: .heavy))
                        .foregroundColor(v.bannerColor)
                    Text(v.productName)
                        .font(.system(size: 21, weight: .heavy, design: .rounded))
                        .multilineTextAlignment(.center)
                        .foregroundColor(.white)
                    Text("\(v.brand) · \(v.barcode)")
                        .font(.system(size: 12.5))
                        .foregroundColor(.gray)
                }
                .padding(20)
                .frame(maxWidth: .infinity)
                .background(v.bannerColor.opacity(0.14))
                .overlay(RoundedRectangle(cornerRadius: 22).stroke(v.bannerColor, lineWidth: 1.8))
                .clipShape(RoundedRectangle(cornerRadius: 22))

                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("Industrial Refining & Omega-6 Load")
                            .font(.system(size: 14.5, weight: .bold))
                        Spacer()
                        Text("\(v.refiningLoad)%")
                            .font(.system(size: 14.5, weight: .heavy))
                            .foregroundColor(v.bannerColor)
                    }
                    ProgressView(value: Double(v.refiningLoad), total: 100)
                        .tint(v.bannerColor)
                    Text(v.hasSeedOils ? "Contains industrial RBD (Refined, Bleached, Deodorized) seed oils." : "Clean lipid profile — zero Hateful-8 industrial seed oils detected.")
                        .font(.system(size: 12.5))
                        .foregroundColor(.gray)
                }
                .padding(16)
                .background(cardBg)
                .clipShape(RoundedRectangle(cornerRadius: 18))

                ShareLink(
                    item: "SeedZero Scan: \(v.productName) — \(v.bannerTitle). Clean Swap: \(v.cleanSwapTitle)"
                ) {
                    Label("Share Oil Verdict", systemImage: "square.and.arrow.up")
                        .font(.system(size: 13.5, weight: .bold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 11)
                        .background(cardBg)
                        .foregroundColor(gold)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                }

                if !v.detectedBadFats.isEmpty {
                    Text("Flagged Seed Oils & Aliases (\(v.detectedBadFats.count))")
                        .font(.system(size: 16, weight: .bold))
                    ForEach(v.detectedBadFats) { fp in fatCard(fp) }
                }

                if !v.detectedCleanFats.isEmpty {
                    Text("Approved Clean Fats Found (\(v.detectedCleanFats.count))")
                        .font(.system(size: 16, weight: .bold))
                    ForEach(v.detectedCleanFats) { fp in fatCard(fp) }
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text("APPROVED SEED-OIL-FREE SWAP")
                        .font(.system(size: 11, weight: .heavy))
                        .foregroundColor(.green)
                    Text(v.cleanSwapTitle)
                        .font(.system(size: 16.5, weight: .bold))
                        .foregroundColor(.white)
                    Text(v.cleanSwapDesc)
                        .font(.system(size: 13.5))
                        .foregroundColor(.gray)
                }
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.green.opacity(0.10))
                .overlay(RoundedRectangle(cornerRadius: 18).stroke(Color.green.opacity(0.45), lineWidth: 1))
                .clipShape(RoundedRectangle(cornerRadius: 18))

                VStack(alignment: .leading, spacing: 8) {
                    Text("Scanned Ingredients")
                        .font(.system(size: 15, weight: .bold))
                    Text(v.ingredientsRaw)
                        .font(.system(size: 13))
                        .foregroundColor(.gray)
                    Divider()
                    Text("Nutritional Reference: Fatty-acid percentages and smoke points reflect standard USDA food-lipid reference tables for educational shopping use only.")
                        .font(.system(size: 11))
                        .foregroundColor(.gray)
                }
                .padding(16)
                .background(cardBg)
                .clipShape(RoundedRectangle(cornerRadius: 18))
            }
            .padding(16)
        }
        .background(obsidian)
    }

    private var guideTab: some View {
        let filtered = SeedOilCatalog.guide.filter { fp in
            let q = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            return q.isEmpty || fp.name.lowercased().contains(q) || fp.tier.rawValue.lowercased().contains(q)
        }
        return ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                if !scanStore.history.isEmpty {
                    HStack {
                        Text("Recent Scans (\(scanStore.history.count))")
                            .font(.system(size: 16, weight: .bold))
                        Spacer()
                        Button("Clear") { scanStore.clearHistory() }
                            .font(.system(size: 12.5, weight: .bold))
                            .foregroundColor(.red)
                    }
                    ForEach(scanStore.history.prefix(5)) { item in
                        Button {
                            scanStore.record(item, save: false)
                            selectedTab = 1
                        } label: {
                            productRow(item)
                        }
                        .buttonStyle(.plain)
                    }
                }

                Text("Cooking Fat & Seed Oil Tier Guide")
                    .font(.system(size: 16, weight: .bold))
                TextField("Search Canola, Rapeseed, Avocado, Tallow, Ghee…", text: $searchQuery)
                    .padding(12)
                    .background(cardBg)
                    .clipShape(RoundedRectangle(cornerRadius: 12))

                ForEach(filtered) { fp in fatCard(fp) }
            }
            .padding(16)
        }
        .background(obsidian)
    }

    private var proTab: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 12) {
                    Text("ONE-TIME LIFETIME UNLOCK · ZERO SUBSCRIPTIONS")
                        .font(.system(size: 11, weight: .heavy))
                        .foregroundColor(gold)
                    Text("SeedZero Pro")
                        .font(.system(size: 26, weight: .heavy, design: .rounded))
                        .foregroundColor(.white)
                    Text("Skip $40/year seed-oil scanner subscriptions. Unlock SeedZero Pro once forever via Apple StoreKit — unlimited barcode & ingredient OCR checks, hidden EU/UK alias detection, and ancestral clean fat swaps.")
                        .font(.system(size: 14))
                        .foregroundColor(.gray)

                    VStack(alignment: .leading, spacing: 8) {
                        Label("Unlimited Live Barcode & Ingredient Label OCR Scans", systemImage: "checkmark.circle.fill")
                        Label("Full Hateful-8 & Hidden Alias Detector", systemImage: "checkmark.circle.fill")
                        Label("Smoke-Point & Omega-6 Linoleic Load Breakdown", systemImage: "checkmark.circle.fill")
                        Label("100% Ad-Free · Zero Tracking · Family Shareable", systemImage: "checkmark.circle.fill")
                    }
                    .font(.system(size: 13.5, weight: .semibold))
                    .foregroundColor(gold)
                    .padding(.vertical, 4)

                    Button {
                        Task { await proStore.purchase() }
                    } label: {
                        HStack {
                            if proStore.isLoading { ProgressView().tint(.black) }
                            Text(proStore.isPro ? "SeedZero Pro Active ✓" : "Unlock SeedZero Pro · \(proStore.formattedPrice) Once")
                                .font(.system(size: 15.5, weight: .heavy))
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(gold)
                        .foregroundColor(.black)
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                    }
                    .disabled(proStore.isPro || proStore.isLoading)

                    Button {
                        Task { await proStore.restore() }
                    } label: {
                        Text("Restore Purchases")
                            .font(.system(size: 14, weight: .bold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(Color.white.opacity(0.10))
                            .foregroundColor(.white)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                    }

                    if let msg = proStore.statusMessage {
                        Text(msg)
                            .font(.system(size: 12.5, weight: .medium))
                            .foregroundColor(gold)
                    }
                }
                .padding(22)
                .background(cardBg)
                .overlay(RoundedRectangle(cornerRadius: 24).stroke(gold, lineWidth: 1.5))
                .clipShape(RoundedRectangle(cornerRadius: 24))

                VStack(alignment: .leading, spacing: 10) {
                    Text("Privacy & Support")
                        .font(.system(size: 15.5, weight: .bold))
                    Link("Privacy Policy (shehryarnoor.com)", destination: URL(string: "https://shehryarnoor.com/seedzero/privacy/")!)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(gold)
                    Divider()
                    Link("Customer Support & FAQ", destination: URL(string: "https://shehryarnoor.com/seedzero/support/")!)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(gold)
                }
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(cardBg)
                .clipShape(RoundedRectangle(cornerRadius: 18))
            }
            .padding(16)
        }
        .background(obsidian)
    }

    private func productRow(_ item: SeedOilVerdictReport) -> some View {
        HStack(spacing: 12) {
            Text(item.hasSeedOils ? "AVOID" : "CLEAN")
                .font(.system(size: 10.5, weight: .heavy))
                .foregroundColor(item.bannerColor)
                .frame(width: 56, height: 40)
                .background(item.bannerColor.opacity(0.15))
                .overlay(RoundedRectangle(cornerRadius: 10).stroke(item.bannerColor, lineWidth: 1))
                .clipShape(RoundedRectangle(cornerRadius: 10))

            VStack(alignment: .leading, spacing: 2) {
                Text(item.productName)
                    .font(.system(size: 14.5, weight: .bold))
                    .foregroundColor(.white)
                Text("\(item.brand) · \(item.hasSeedOils ? "\(item.detectedBadIDs.count) seed oil(s)" : "Seed-oil free")")
                    .font(.system(size: 12))
                    .foregroundColor(.gray)
            }
            Spacer()
            Image(systemName: "chevron.right")
                .font(.system(size: 13, weight: .bold))
                .foregroundColor(.gray)
        }
        .padding(14)
        .background(cardBg)
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private func fatCard(_ fp: CookingFatProfile) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(fp.name)
                    .font(.system(size: 15, weight: .bold))
                    .foregroundColor(.white)
                Spacer()
                Text(fp.tier.rawValue)
                    .font(.system(size: 10.5, weight: .bold))
                    .foregroundColor(fp.tier.color)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 4)
                    .background(fp.tier.color.opacity(0.16))
                    .clipShape(Capsule())
            }
            Text("Omega-6: ~\(fp.omega6Pct)% · Smoke Point: \(fp.smokePoint) · \(fp.extraction)")
                .font(.system(size: 12, weight: .semibold))
                .foregroundColor(gold)
            Text(fp.summary)
                .font(.system(size: 12.5))
                .foregroundColor(.gray)
        }
        .padding(14)
        .background(cardBg)
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
}
