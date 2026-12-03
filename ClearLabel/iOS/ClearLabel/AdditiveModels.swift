import Foundation
import SwiftUI

enum AdditiveRisk: String, Codable, CaseIterable {
    case high = "High Risk"
    case moderate = "Moderate Risk"
    case low = "Low Risk / Safe"

    var color: Color {
        switch self {
        case .high: return Color(red: 0.86, green: 0.15, blue: 0.15)
        case .moderate: return Color(red: 0.85, green: 0.47, blue: 0.02)
        case .low: return Color(red: 0.09, green: 0.64, blue: 0.29)
        }
    }

    var badgeBg: Color {
        switch self {
        case .high: return Color(red: 0.996, green: 0.886, blue: 0.886)
        case .moderate: return Color(red: 0.996, green: 0.953, blue: 0.78)
        case .low: return Color(red: 0.863, green: 0.988, blue: 0.906)
        }
    }

    var penalty: Int {
        switch self {
        case .high: return 26
        case .moderate: return 11
        case .low: return 0
        }
    }
}

struct AdditiveDefinition: Identifiable, Hashable {
    var id: String { code }
    let code: String
    let name: String
    let category: String
    let risk: AdditiveRisk
    let euNote: String
    let summary: String
    let aliases: [String]
}

struct ScannedProductReport: Identifiable, Codable, Equatable {
    let id: UUID
    let barcode: String
    let productName: String
    let brand: String
    let novaGroup: Int
    let score: Int
    let verdictLabel: String
    let ingredientsRaw: String
    let flaggedCodes: [String]
    let cleanSwapTitle: String
    let cleanSwapDesc: String
    let cleanSwapScore: Int
    let scannedAt: Date

    var verdictColor: Color {
        if score < 45 { return Color(red: 0.86, green: 0.15, blue: 0.15) }
        if score < 75 { return Color(red: 0.85, green: 0.47, blue: 0.02) }
        return Color(red: 0.09, green: 0.64, blue: 0.29)
    }

    var flaggedAdditives: [AdditiveDefinition] {
        AdditiveCatalog.items.filter { flaggedCodes.contains($0.code) }
    }
}

enum AdditiveCatalog {
    static let items: [AdditiveDefinition] = [
        .init(code: "E129", name: "Red 40 (Allura Red AC)", category: "Synthetic Azo Dye", risk: .high, euNote: "Requires hyperactivity warning label in EU/UK", summary: "Petroleum-derived food dye linked in pediatric studies to hyperactivity and attention sensitivity.", aliases: ["red 40", "allura red", "e129", "red no. 40"]),
        .init(code: "E102", name: "Yellow 5 (Tartrazine)", category: "Synthetic Azo Dye", risk: .high, euNote: "Requires warning label across EU", summary: "Synthetic yellow dye associated with sensitivity reactions and restlessness in children.", aliases: ["yellow 5", "tartrazine", "e102"]),
        .init(code: "E110", name: "Yellow 6 (Sunset Yellow)", category: "Synthetic Azo Dye", risk: .high, euNote: "Restricted & warning-labeled in EU", summary: "Synthetic orange-yellow dye used in cheese snacks, sodas, and candy coatings.", aliases: ["yellow 6", "sunset yellow", "e110"]),
        .init(code: "E133", name: "Blue 1 (Brilliant Blue)", category: "Synthetic Dye", risk: .high, euNote: "Strict ADI limits in Europe", summary: "Synthetic colorant added to fruit punches, frostings, and sweetened cereals.", aliases: ["blue 1", "brilliant blue", "e133"]),
        .init(code: "E171", name: "Titanium Dioxide", category: "Whitening Nanoparticle", risk: .high, euNote: "Banned as food additive in EU (EFSA 2022)", summary: "Inorganic whitening pigment banned in Europe over nanoparticle safety concerns.", aliases: ["titanium dioxide", "e171"]),
        .init(code: "E319", name: "TBHQ", category: "Synthetic Antioxidant", risk: .high, euNote: "Strictly capped in processed fats", summary: "Butane-derived preservative extending fry-oil shelf life in crackers, chips, and instant noodles.", aliases: ["tbhq", "tertiary butylhydroquinone", "e319"]),
        .init(code: "E320", name: "BHA (Butylated Hydroxyanisole)", category: "Synthetic Preservative", risk: .high, euNote: "NTP anticipated carcinogen listing", summary: "Synthetic waxy antioxidant preserving fats in chips, cereals, and processed meats.", aliases: ["bha", "butylated hydroxyanisole", "e320"]),
        .init(code: "E321", name: "BHT (Butylated Hydroxytoluene)", category: "Synthetic Preservative", risk: .high, euNote: "Restricted in clean-label & infant foods", summary: "Petroleum-derived fat stabilizer scrutinized for endocrine and metabolic effects.", aliases: ["bht", "butylated hydroxytoluene", "e321"]),
        .init(code: "E924a", name: "Potassium Bromate", category: "Flour Improver", risk: .high, euNote: "Banned in EU, UK, Canada & California", summary: "Oxidizing dough conditioner disallowed across major regions due to bromate residue.", aliases: ["potassium bromate", "bromated flour", "e924"]),
        .init(code: "E250", name: "Sodium Nitrite", category: "Curing Preservative", risk: .high, euNote: "Tightened EU nitrosamine limits (2023)", summary: "Forms nitrosamines when heated at high temperatures in cured bacon, deli meats, and hot dogs.", aliases: ["sodium nitrite", "e250", "sodium nitrate", "e251"]),
        .init(code: "E407", name: "Carrageenan", category: "Thickener / Emulsifier", risk: .high, euNote: "Prohibited in EU infant formula", summary: "Seaweed-derived thickener scrutinized for gut mucosal irritation in sensitive individuals.", aliases: ["carrageenan", "e407"]),
        .init(code: "PHO", name: "Partially Hydrogenated Oil", category: "Artificial Trans Fat", risk: .high, euNote: "Prohibited by US FDA & WHO", summary: "Industrial trans-fat source strongly linked to cardiovascular risk.", aliases: ["partially hydrogenated"]),
        .init(code: "HFCS", name: "High-Fructose Corn Syrup", category: "Ultra-Refined Sweetener", risk: .high, euNote: "Rare / quota-restricted in EU", summary: "Industrial corn sweetener driving rapid glycemic spikes and NOVA-4 ultra-processing.", aliases: ["high fructose corn syrup", "high-fructose corn syrup", "hfcs", "glucose-fructose"]),
        .init(code: "E621", name: "MSG (Monosodium Glutamate)", category: "Flavor Enhancer", risk: .moderate, euNote: "Mandatory E621 disclosure", summary: "Concentrated umami hyper-palatability enhancer common in savory ultra-processed snacks.", aliases: ["monosodium glutamate", "msg", "e621"]),
        .init(code: "E631", name: "Disodium Inosinate & Guanylate", category: "Flavor Enhancer", risk: .moderate, euNote: "Labeled E631 / E627", summary: "Synergistic flavor enhancers paired with MSG in flavored chips and instant noodles.", aliases: ["disodium inosinate", "disodium guanylate", "e631", "e627"]),
        .init(code: "E433", name: "Polysorbate 80", category: "Synthetic Emulsifier", risk: .moderate, euNote: "Under EFSA microbiome review", summary: "Synthetic surfactant emulsifier studied for effects on intestinal mucus barrier.", aliases: ["polysorbate 80", "polysorbate 60", "e433"]),
        .init(code: "E466", name: "Carboxymethylcellulose (CMC)", category: "Cellulose Emulsifier", risk: .moderate, euNote: "Microbiome caution in NOVA-4 foods", summary: "Modified cellulose gum used in ice cream, dressings, and bakery items.", aliases: ["carboxymethylcellulose", "cellulose gum", "e466"]),
        .init(code: "E951", name: "Aspartame", category: "Artificial Sweetener", risk: .moderate, euNote: "IARC Group 2B (2023); ADI 40mg/kg", summary: "Intense artificial sweetener used in diet sodas and sugar-free gum.", aliases: ["aspartame", "e951"]),
        .init(code: "E955", name: "Sucralose", category: "Artificial Sweetener", risk: .moderate, euNote: "Avoid baking above 120°C", summary: "Chlorinated zero-calorie sweetener found in protein bars, syrups, and sports drinks.", aliases: ["sucralose", "e955"]),
        .init(code: "E950", name: "Acesulfame Potassium (Ace-K)", category: "Artificial Sweetener", risk: .moderate, euNote: "EFSA re-evaluating ADI", summary: "Synthetic sweetener frequently blended with sucralose or aspartame.", aliases: ["acesulfame", "ace-k", "e950"]),
        .init(code: "E211", name: "Sodium Benzoate", category: "Preservative", risk: .moderate, euNote: "Avoid pairing with Vitamin C in warm drinks", summary: "Acidic beverage preservative that can form trace benzene if heated alongside ascorbic acid.", aliases: ["sodium benzoate", "e211"]),
        .init(code: "E150d", name: "Sulfite Ammonia Caramel Color", category: "Class IV Caramel Dye", risk: .moderate, euNote: "4-MEI residue limits in CA & EU", summary: "Industrial brown coloring used in colas, sauces, and dark breads.", aliases: ["caramel color", "e150d", "e150c"]),
        .init(code: "MDX", name: "Maltodextrin", category: "Refined Starch Filler", risk: .moderate, euNote: "NOVA-4 ultra-processed marker", summary: "Fast-absorbing hydrolyzed starch with a higher glycemic index than table sugar.", aliases: ["maltodextrin"]),
        .init(code: "AFLAV", name: "Artificial Flavor", category: "Synthetic Aroma Blend", risk: .moderate, euNote: "Requires explicit 'artificial' disclosure", summary: "Proprietary blend of synthetic aroma esters indicating NOVA-4 formulation.", aliases: ["artificial flavor", "artificial flavour"]),
        .init(code: "E300", name: "Ascorbic Acid (Vitamin C)", category: "Natural Antioxidant", risk: .low, euNote: "Approved clean-label antioxidant", summary: "Vitamin C used to prevent fruit browning and oxidation.", aliases: ["ascorbic acid", "e300"]),
        .init(code: "E306", name: "Mixed Tocopherols (Vitamin E)", category: "Natural Antioxidant", risk: .low, euNote: "Clean-label antioxidant", summary: "Vitamin E extracts keeping nuts, oils, and granola fresh naturally.", aliases: ["tocopherols", "vitamin e", "e306"]),
        .init(code: "E330", name: "Citric Acid", category: "pH Regulator", risk: .low, euNote: "Safe organic acid", summary: "Naturally occurring tartness regulator used in fruit preserves, salsa, and sparkling drinks.", aliases: ["citric acid", "e330"]),
        .init(code: "E440", name: "Fruit Pectin", category: "Plant Fiber Gelling Agent", risk: .low, euNote: "Clean-label soluble fiber", summary: "Apple and citrus peel fiber used to thicken jams and yogurts cleanly.", aliases: ["pectin", "e440"]),
        .init(code: "E322", name: "Sunflower Lecithin", category: "Gentle Emulsifier", risk: .low, euNote: "Preferred soy-free emulsifier", summary: "Cold-pressed phospholipid emulsifier used in dark chocolate and clean snacks.", aliases: ["sunflower lecithin", "e322"])
    ]

    static func analyze(barcode: String, name: String, brand: String, explicitNova: Int = 0, ingredients: String) -> ScannedProductReport {
        let lower = ingredients.lowercased()
        var codes: [String] = []
        var highCount = 0
        var modCount = 0
        var penalty = 0

        for item in items {
            if item.aliases.contains(where: { lower.contains($0) }) {
                codes.append(item.code)
                penalty += item.risk.penalty
                if item.risk == .high { highCount += 1 }
                else if item.risk == .moderate { modCount += 1 }
            }
        }

        var nova = explicitNova
        if !(1...4).contains(nova) {
            if highCount > 0 || modCount >= 2 { nova = 4 }
            else if modCount == 1 { nova = 3 }
            else if lower.contains("oil") || lower.contains("salt") || lower.contains("sugar") { nova = 2 }
            else { nova = 1 }
        }
        if nova == 4 { penalty += 14 }
        else if nova == 3 { penalty += 5 }

        var score = max(6, min(99, 98 - penalty))
        let verdict: String
        if score < 45 || highCount > 0 {
            verdict = "Avoid · High Additive Risk"
            score = min(score, 42)
        } else if score < 75 || modCount > 0 {
            verdict = "Caution · Moderate Processing"
        } else {
            verdict = "Clean Choice · Minimal Processing"
        }

        let swapTitle: String
        let swapDesc: String
        let swapScore: Int
        if lower.contains("chip") || lower.contains("nacho") || name.lowercased().contains("chip") {
            swapTitle = "Organic Avocado Oil Kettle Chips"
            swapDesc = "3 whole ingredients (Potatoes, Pure Avocado Oil, Sea Salt) · Zero synthetic dyes, MSG, or TBHQ."
            swapScore = 96
        } else if lower.contains("carbonated") || name.lowercased().contains("soda") {
            swapTitle = "Sparkling Water + Real Crushed Fruit"
            swapDesc = "Zero High-Fructose Corn Syrup, zero Red 40 / Blue 1 dyes, zero Sodium Benzoate."
            swapScore = 95
        } else if lower.contains("ramen") || lower.contains("noodle") {
            swapTitle = "Organic Air-Dried Rice or Buckwheat Noodles"
            swapDesc = "Steam-dried (not palm-oil fried) with clean broth seasoning and zero TBHQ."
            swapScore = 93
        } else {
            swapTitle = "NOVA-1 Whole-Ingredient Alternative"
            swapDesc = "Choose short kitchen-staple ingredient lists free from synthetic E-dyes, BHA/BHT/TBHQ, and emulsifiers."
            swapScore = 94
        }

        return ScannedProductReport(
            id: UUID(),
            barcode: barcode,
            productName: name,
            brand: brand,
            novaGroup: nova,
            score: score,
            verdictLabel: verdict,
            ingredientsRaw: ingredients,
            flaggedCodes: codes,
            cleanSwapTitle: swapTitle,
            cleanSwapDesc: swapDesc,
            cleanSwapScore: swapScore,
            scannedAt: Date()
        )
    }

    static let samples: [ScannedProductReport] = [
        analyze(barcode: "0028400589864", name: "Nacho Cheese Tortilla Chips", brand: "CrunchCo Snacks", explicitNova: 4, ingredients: "Corn, Vegetable Oil (Corn, Canola, Soybean Oil), Maltodextrin, Salt, Cheddar Cheese, Monosodium Glutamate (MSG), Artificial Flavor, Disodium Inosinate, Disodium Guanylate, Red 40, Yellow 6, Yellow 5, TBHQ."),
        analyze(barcode: "0089470001004", name: "Plain Organic Greek Yogurt 2%", brand: "PastureVale Creamery", explicitNova: 1, ingredients: "Cultured Pasteurized Organic Grade A Lowfat Milk, Live Active Cultures (L. Bulgaricus, S. Thermophilus, Bifidus, L. Acidophilus)."),
        analyze(barcode: "0049000042566", name: "Tropical Fruit Punch Soda", brand: "FizzPop Beverages", explicitNova: 4, ingredients: "Carbonated Water, High Fructose Corn Syrup, Citric Acid, Sodium Benzoate, Red 40, Blue 1, Artificial Flavor, Caramel Color."),
        analyze(barcode: "0850012456012", name: "Sea Salt Kettle Avocado Chips", brand: "TerraPure Kitchen", explicitNova: 2, ingredients: "Organic Non-GMO Potatoes, 100% Pure Avocado Oil, Unrefined Sea Salt, Mixed Tocopherols (Vitamin E)."),
        analyze(barcode: "0070662010037", name: "Spicy Chicken Instant Ramen Cup", brand: "QuickBowl Foods", explicitNova: 4, ingredients: "Enriched Wheat Flour, Palm Oil, Salt, Monosodium Glutamate, TBHQ, Caramel Color, Disodium Guanylate, Polysorbate 80, Maltodextrin."),
        analyze(barcode: "0073416001220", name: "Artisan Sourdough Country Loaf", brand: "Hearthstone Bakery", explicitNova: 1, ingredients: "Organic Unbleached Wheat Flour, Filtered Water, Organic Sourdough Starter, Sea Salt, Ascorbic Acid.")
    ]
}
