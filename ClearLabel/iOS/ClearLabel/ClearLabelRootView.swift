import SwiftUI

struct ClearLabelRootView: View {
    @EnvironmentObject var proStore: ClearLabelProStore
    @EnvironmentObject var scanStore: ClearLabelScanStore

    @State private var selectedTab: Int = 0
    @State private var ocrMode: Bool = false
    @State private var torchOn: Bool = false
    @State private var snapshotTrigger: Int = 0
    @State private var manualInput: String = ""
    @State private var searchQuery: String = ""
    @State private var showProAlert: Bool = false

    private let forest = Color(red: 0.059, green: 0.318, blue: 0.196)
    private let emerald = Color(red: 0.086, green: 0.639, blue: 0.290)
    private let alabaster = Color(red: 0.969, green: 0.976, blue: 0.969)

    var body: some View {
        VStack(spacing: 0) {
            // Top Botanical Header
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("ClearLabel")
                        .font(.system(size: 22, weight: .heavy, design: .rounded))
                        .foregroundColor(.white)
                    Text("Food Additive & Barcode Scanner")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(Color(red: 0.65, green: 0.95, blue: 0.81))
                }
                Spacer()
                Button {
                    selectedTab = 3
                } label: {
                    Text(proStore.isPro ? "PRO UNLOCKED" : "PRO · \(proStore.freeScansRemaining) FREE")
                        .font(.system(size: 11.5, weight: .bold))
                        .foregroundColor(Color(red: 0.02, green: 0.18, blue: 0.09))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 7)
                        .background(Color(red: 0.29, green: 0.87, blue: 0.50))
                        .clipShape(Capsule())
                }
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 14)
            .background(forest)

            TabView(selection: $selectedTab) {
                scannerView
                    .tag(0)
                    .tabItem { Label("Scan", systemImage: "barcode.viewfinder") }

                verdictView
                    .tag(1)
                    .tabItem { Label("Verdict", systemImage: "checkmark.shield.fill") }

                encyclopediaView
                    .tag(2)
                    .tabItem { Label("Additives", systemImage: "book.closed.fill") }

                proView
                    .tag(3)
                    .tabItem { Label("Pro", systemImage: "sparkles") }
            }
            .tint(emerald)
        }
        .background(alabaster)
        .alert("Unlock ClearLabel Pro", isPresented: $showProAlert) {
            Button("View Lifetime Pro") { selectedTab = 3 }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("You've used all 3 free live scans. Unlock ClearLabel Pro once (\(proStore.formattedPrice) lifetime, zero subscriptions) for unlimited barcode & ingredient OCR scanning.")
        }
    }

    private var scannerView: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Picker("Scan Mode", selection: $ocrMode) {
                    Text("Barcode Scanner").tag(false)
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
                                scanStore.recordReport(rep)
                                selectedTab = 1
                            }
                        },
                        onOcrText: { text in
                            proStore.recordLiveScan()
                            let rep = AdditiveCatalog.analyze(barcode: "LABEL-OCR", name: "Scanned Packaging Label", brand: "On-Device Vision OCR", ingredients: text)
                            scanStore.recordReport(rep)
                            selectedTab = 1
                        }
                    )
                    .frame(height: 255)
                    .clipShape(RoundedRectangle(cornerRadius: 22))
                    .overlay(
                        RoundedRectangle(cornerRadius: 22)
                            .stroke(emerald, lineWidth: 2)
                    )

                    RoundedRectangle(cornerRadius: 16)
                        .stroke(Color.green.opacity(0.85), lineWidth: 2.5)
                        .frame(height: 145)
                        .padding(.horizontal, 28)
                        .padding(.bottom, 56)

                    HStack {
                        Text(ocrMode ? "Aim at printed 'Ingredients:' & tap Read Label" : "Align UPC / EAN barcode inside emerald frame")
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
                                .background(.ultraThinMaterial)
                                .clipShape(Capsule())
                        }
                    }
                    .padding(12)
                    .background(Color.black.opacity(0.45))
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                    .padding(8)
                }

                if ocrMode {
                    Button {
                        guard proStore.canScanLive else { showProAlert = true; return }
                        snapshotTrigger += 1
                    } label: {
                        HStack {
                            Image(systemName: "doc.text.viewfinder")
                            Text("Read Printed Ingredient Label Now")
                                .fontWeight(.bold)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(emerald)
                        .foregroundColor(.white)
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                    }
                }

                VStack(alignment: .leading, spacing: 10) {
                    Text("Lookup Barcode or Paste Ingredients")
                        .font(.system(size: 15.5, weight: .bold))
                    TextField("Barcode (0028400589864) or paste: Red 40, TBHQ, MSG…", text: $manualInput, axis: .vertical)
                        .lineLimit(1...3)
                        .padding(12)
                        .background(Color(red: 0.95, green: 0.965, blue: 0.95))
                        .clipShape(RoundedRectangle(cornerRadius: 12))

                    Button {
                        let trimmed = manualInput.trimmingCharacters(in: .whitespacesAndNewlines)
                        guard !trimmed.isEmpty else { return }
                        guard proStore.canScanLive else { showProAlert = true; return }
                        proStore.recordLiveScan()
                        if trimmed.allSatisfy(\.isNumber) && trimmed.count >= 6 {
                            Task {
                                let rep = await scanStore.lookupBarcode(trimmed)
                                scanStore.recordReport(rep)
                                selectedTab = 1
                            }
                        } else {
                            let rep = AdditiveCatalog.analyze(barcode: "CUSTOM", name: "Custom Food Label", brand: "Direct Check", ingredients: trimmed)
                            scanStore.recordReport(rep)
                            selectedTab = 1
                        }
                    } label: {
                        HStack {
                            if scanStore.isFetchingBarcode { ProgressView().tint(.white) }
                            Text("Analyze Food Label")
                                .fontWeight(.bold)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 13)
                        .background(forest)
                        .foregroundColor(.white)
                        .clipShape(RoundedRectangle(cornerRadius: 13))
                    }
                }
                .padding(16)
                .background(Color.white)
                .clipShape(RoundedRectangle(cornerRadius: 18))

                Text("Instant Grocery Aisle Samples (Tap to Inspect)")
                    .font(.system(size: 15.5, weight: .bold))
                    .padding(.top, 4)

                ForEach(AdditiveCatalog.samples) { sample in
                    Button {
                        scanStore.recordReport(sample, save: false)
                        selectedTab = 1
                    } label: {
                        productRow(sample)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(16)
        }
        .background(alabaster)
    }

    private var verdictView: some View {
        let r = scanStore.currentReport
        return ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 16) {
                    ZStack {
                        Circle()
                            .stroke(Color.gray.opacity(0.18), lineWidth: 9)
                        Circle()
                            .trim(from: 0, to: CGFloat(r.score) / 100.0)
                            .stroke(r.verdictColor, style: StrokeStyle(lineWidth: 9, lineCap: .round))
                            .rotationEffect(.degrees(-90))
                        VStack(spacing: 0) {
                            Text("\(r.score)")
                                .font(.system(size: 24, weight: .heavy, design: .rounded))
                                .foregroundColor(r.verdictColor)
                            Text("/100")
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundColor(.secondary)
                        }
                    }
                    .frame(width: 82, height: 82)

                    VStack(alignment: .leading, spacing: 4) {
                        Text(r.verdictLabel)
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(r.verdictColor)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(r.verdictColor.opacity(0.12))
                            .clipShape(Capsule())
                        Text(r.productName)
                            .font(.system(size: 18, weight: .bold))
                        Text("\(r.brand) · NOVA \(r.novaGroup) · \(r.barcode)")
                            .font(.system(size: 12.5))
                            .foregroundColor(.secondary)
                    }
                    Spacer()
                }
                .padding(16)
                .background(Color.white)
                .clipShape(RoundedRectangle(cornerRadius: 20))

                ShareLink(
                    item: "ClearLabel Scan: \(r.productName) — Score \(r.score)/100 (\(r.verdictLabel)). Clean Swap: \(r.cleanSwapTitle)"
                ) {
                    Label("Share Clean Verdict", systemImage: "square.and.arrow.up")
                        .font(.system(size: 13.5, weight: .bold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 11)
                        .background(Color.white)
                        .foregroundColor(forest)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                }

                Text("Flagged Additives (\(r.flaggedAdditives.count))")
                    .font(.system(size: 16, weight: .bold))

                if r.flaggedAdditives.isEmpty {
                    VStack(alignment: .leading, spacing: 6) {
                        Label("Zero High-Risk Synthetic Additives Detected", systemImage: "checkmark.seal.fill")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundColor(emerald)
                        Text("Free from synthetic azo dyes (Red 40, Yellow 5/6), TBHQ/BHA/BHT preservatives, bromates, and ultra-processed emulsifiers.")
                            .font(.system(size: 13))
                            .foregroundColor(.secondary)
                    }
                    .padding(16)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color(red: 0.93, green: 0.99, blue: 0.95))
                    .clipShape(RoundedRectangle(cornerRadius: 18))
                } else {
                    ForEach(r.flaggedAdditives) { item in
                        additiveCard(item)
                    }
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text("CLEAN GROCERY SWAP · SCORE \(r.cleanSwapScore)/100")
                        .font(.system(size: 11, weight: .heavy))
                        .foregroundColor(emerald)
                    Text(r.cleanSwapTitle)
                        .font(.system(size: 16.5, weight: .bold))
                    Text(r.cleanSwapDesc)
                        .font(.system(size: 13.5))
                        .foregroundColor(.secondary)
                }
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color(red: 0.94, green: 0.995, blue: 0.96))
                .overlay(RoundedRectangle(cornerRadius: 18).stroke(emerald.opacity(0.35), lineWidth: 1))
                .clipShape(RoundedRectangle(cornerRadius: 18))

                VStack(alignment: .leading, spacing: 8) {
                    Text("Scanned Ingredients")
                        .font(.system(size: 15, weight: .bold))
                    Text(r.ingredientsRaw)
                        .font(.system(size: 13))
                        .foregroundColor(.secondary)
                    Divider()
                    Text("Educational Reference: Additive summaries cite public EFSA, WHO/IARC & US FDA food-additive publications for grocery reference and do not constitute medical advice.")
                        .font(.system(size: 11))
                        .foregroundColor(.secondary)
                }
                .padding(16)
                .background(Color.white)
                .clipShape(RoundedRectangle(cornerRadius: 18))
            }
            .padding(16)
        }
        .background(alabaster)
    }

    private var encyclopediaView: some View {
        let filtered = AdditiveCatalog.items.filter { item in
            let q = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            return q.isEmpty || item.name.lowercased().contains(q) || item.code.lowercased().contains(q) || item.category.lowercased().contains(q)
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
                    ForEach(scanStore.history.prefix(6)) { rec in
                        Button {
                            scanStore.recordReport(rec, save: false)
                            selectedTab = 1
                        } label: {
                            productRow(rec)
                        }
                        .buttonStyle(.plain)
                    }
                }

                Text("Offline E-Number & Additive Encyclopedia")
                    .font(.system(size: 16, weight: .bold))
                TextField("Search E129, Red 40, TBHQ, Carrageenan, MSG…", text: $searchQuery)
                    .padding(12)
                    .background(Color.white)
                    .clipShape(RoundedRectangle(cornerRadius: 12))

                ForEach(filtered) { item in
                    additiveCard(item)
                }
            }
            .padding(16)
        }
        .background(alabaster)
    }

    private var proView: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 12) {
                    Text("ONE-TIME LIFETIME UNLOCK · ZERO SUBSCRIPTIONS")
                        .font(.system(size: 11, weight: .heavy))
                        .foregroundColor(Color(red: 0.29, green: 0.87, blue: 0.50))
                    Text("ClearLabel Pro")
                        .font(.system(size: 26, weight: .heavy, design: .rounded))
                        .foregroundColor(.white)
                    Text("Skip $49/year food scanner subscriptions. Unlock ClearLabel Pro once forever via Apple StoreKit — unlimited barcode & ingredient OCR scans, EU vs US regulatory flags, and clean grocery swaps.")
                        .font(.system(size: 14))
                        .foregroundColor(Color.white.opacity(0.88))

                    VStack(alignment: .leading, spacing: 8) {
                        Label("Unlimited Live Barcode & Ingredient Label OCR Scans", systemImage: "checkmark.circle.fill")
                        Label("EU / EFSA vs US FDA Banned & Warning Flags", systemImage: "checkmark.circle.fill")
                        Label("Clean Grocery Swaps & Unlimited Local History", systemImage: "checkmark.circle.fill")
                        Label("100% Ad-Free · Zero Tracking · Family Shareable", systemImage: "checkmark.circle.fill")
                    }
                    .font(.system(size: 13.5, weight: .semibold))
                    .foregroundColor(.white)
                    .padding(.vertical, 4)

                    Button {
                        Task { await proStore.purchase() }
                    } label: {
                        HStack {
                            if proStore.isLoading { ProgressView().tint(.black) }
                            Text(proStore.isPro ? "ClearLabel Pro Active ✓" : "Unlock ClearLabel Pro · \(proStore.formattedPrice) Once")
                                .font(.system(size: 15.5, weight: .heavy))
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(Color(red: 0.29, green: 0.87, blue: 0.50))
                        .foregroundColor(Color(red: 0.02, green: 0.18, blue: 0.09))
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
                            .background(Color.white.opacity(0.14))
                            .foregroundColor(.white)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                    }

                    if let msg = proStore.statusMessage {
                        Text(msg)
                            .font(.system(size: 12.5, weight: .medium))
                            .foregroundColor(Color(red: 0.65, green: 0.95, blue: 0.81))
                    }
                }
                .padding(22)
                .background(forest)
                .clipShape(RoundedRectangle(cornerRadius: 24))

                VStack(alignment: .leading, spacing: 10) {
                    Text("Privacy & Support")
                        .font(.system(size: 15.5, weight: .bold))
                    Link("Privacy Policy (shehryarnoor.com)", destination: URL(string: "https://shehryarnoor.com/clearlabel/privacy/")!)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(forest)
                    Divider()
                    Link("Customer Support & FAQ", destination: URL(string: "https://shehryarnoor.com/clearlabel/support/")!)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(forest)
                }
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.white)
                .clipShape(RoundedRectangle(cornerRadius: 18))
            }
            .padding(16)
        }
        .background(alabaster)
    }

    private func productRow(_ item: ScannedProductReport) -> some View {
        HStack(spacing: 12) {
            Text("\(item.score)")
                .font(.system(size: 15, weight: .heavy, design: .rounded))
                .foregroundColor(.white)
                .frame(width: 44, height: 44)
                .background(item.verdictColor)
                .clipShape(RoundedRectangle(cornerRadius: 12))
            VStack(alignment: .leading, spacing: 2) {
                Text(item.productName)
                    .font(.system(size: 14.5, weight: .bold))
                    .foregroundColor(.primary)
                Text("\(item.brand) · \(item.flaggedCodes.count) flagged additives")
                    .font(.system(size: 12))
                    .foregroundColor(.secondary)
            }
            Spacer()
            Image(systemName: "chevron.right")
                .font(.system(size: 13, weight: .bold))
                .foregroundColor(.secondary)
        }
        .padding(14)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private func additiveCard(_ item: AdditiveDefinition) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("\(item.code) · \(item.name)")
                    .font(.system(size: 14.5, weight: .bold))
                Spacer()
                Text(item.risk.rawValue)
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(item.risk.color)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 4)
                    .background(item.risk.badgeBg)
                    .clipShape(Capsule())
            }
            Text("\(item.category) · \(item.euNote)")
                .font(.system(size: 12, weight: .semibold))
                .foregroundColor(item.risk.color)
            Text(item.summary)
                .font(.system(size: 12.5))
                .foregroundColor(.secondary)
        }
        .padding(14)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
}
