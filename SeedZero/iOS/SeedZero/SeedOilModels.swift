import Foundation
import SwiftUI

enum CookingFatTier: String, Codable {
    case seedOil = "Hateful-8 Seed Oil"
    case caution = "Refined / Emulsifier Caution"
    case cleanFat = "Tier S · Approved Clean Fat"

    var color: Color {
        switch self {
        case .seedOil: return Color(red: 0.94, green: 0.27, blue: 0.27)
        case .caution: return Color(red: 0.96, green: 0.73, blue: 0.26)
        case .cleanFat: return Color(red: 0.13, green: 0.77, blue: 0.37)
        }
    }
}

struct CookingFatProfile: Identifiable, Hashable {
    let id: String
    let name: String
    let tier: CookingFatTier
    let omega6Pct: Int
    let smokePoint: String
    let extraction: String
    let summary: String
    let aliases: [String]
}

struct SeedOilVerdictReport: Identifiable, Codable, Equatable {
    let id: UUID
    let barcode: String
    let productName: String
    let brand: String
    let hasSeedOils: Bool
    let hasCautionFat: Bool
    let bannerTitle: String
    let refiningLoad: Int
    let ingredientsRaw: String
    let detectedBadIDs: [String]
    let detectedCleanIDs: [String]
    let cleanSwapTitle: String
    let cleanSwapDesc: String
    let scannedAt: Date

    var bannerColor: Color {
        if hasSeedOils { return Color(red: 0.94, green: 0.27, blue: 0.27) }
        if hasCautionFat { return Color(red: 0.96, green: 0.73, blue: 0.26) }
        return Color(red: 0.13, green: 0.77, blue: 0.37)
    }

    var detectedBadFats: [CookingFatProfile] {
        SeedOilCatalog.guide.filter { detectedBadIDs.contains($0.id) }
    }

    var detectedCleanFats: [CookingFatProfile] {
        SeedOilCatalog.guide.filter { detectedCleanIDs.contains($0.id) }
    }
}

enum SeedOilCatalog {
    static let guide: [CookingFatProfile] = [
        .init(id: "SOY", name: "Soybean Oil", tier: .seedOil, omega6Pct: 54, smokePoint: "450°F / 232°C", extraction: "Hexane Solvent + RBD", summary: "Most common industrial frying, mayo & dressing oil in North America (~54% linoleic omega-6).", aliases: ["soybean oil", "soya oil", "hydrogenated soybean"]),
        .init(id: "CAN", name: "Canola / Rapeseed Oil", tier: .seedOil, omega6Pct: 21, smokePoint: "400°F / 204°C", extraction: "High-Heat RBD Refining", summary: "Industrial rapeseed oil ubiquitous in oat milks, sauces, chips, and baked snacks.", aliases: ["canola oil", "rapeseed oil", "canola"]),
        .init(id: "SUN", name: "Sunflower Oil", tier: .seedOil, omega6Pct: 65, smokePoint: "450°F / 232°C", extraction: "Solvent / Expeller RBD", summary: "Widely used in 'natural' chips, granola bars, and plant milks.", aliases: ["sunflower oil", "sunflower seed oil", "helianthus"]),
        .init(id: "SAF", name: "Safflower Oil", tier: .seedOil, omega6Pct: 74, smokePoint: "450°F / 232°C", extraction: "Industrial RBD Refining", summary: "High linoleic acid seed oil (~74% omega-6) common in bottled dressings.", aliases: ["safflower oil"]),
        .init(id: "CORN", name: "Corn (Maize) Oil", tier: .seedOil, omega6Pct: 56, smokePoint: "450°F / 232°C", extraction: "Wet Milling + Hexane Solvent", summary: "Extracted from corn germ for commercial deep-frying, margarine, and tortilla chips.", aliases: ["corn oil", "maize oil"]),
        .init(id: "COT", name: "Cottonseed Oil", tier: .seedOil, omega6Pct: 52, smokePoint: "420°F / 216°C", extraction: "Chemical Refining", summary: "Cotton byproduct heavily refined for shelf-stable pastries, shortenings, and snacks.", aliases: ["cottonseed oil"]),
        .init(id: "GRP", name: "Grapeseed Oil", tier: .seedOil, omega6Pct: 70, smokePoint: "420°F / 216°C", extraction: "Winery Pomace Solvent", summary: "Contains ~70% polyunsaturated omega-6 fatty acids prone to high-heat oxidation.", aliases: ["grapeseed oil", "grape seed oil"]),
        .init(id: "RICE", name: "Rice Bran Oil", tier: .seedOil, omega6Pct: 34, smokePoint: "450°F / 232°C", extraction: "Solvent Extracted Bran", summary: "Common restaurant fry oil high in refined omega-6.", aliases: ["rice bran oil"]),
        .init(id: "VEG", name: "Generic 'Vegetable Oil' Blend", tier: .seedOil, omega6Pct: 50, smokePoint: "425°F / 218°C", extraction: "Interchangeable RBD Blend", summary: "Catch-all label almost always composed of soybean, canola, corn, or cottonseed oil.", aliases: ["vegetable oil", "vegetable shortening", "margarine"]),
        .init(id: "PALM", name: "Refined Palm / Kernel Oil", tier: .caution, omega6Pct: 10, smokePoint: "450°F / 232°C", extraction: "Fractionated Tropical Fat", summary: "Low omega-6 fruit fat, though industrial refined palm oil in NOVA-4 snacks carries processing cautions.", aliases: ["palm oil", "palm kernel oil"]),
        .init(id: "MONO", name: "Mono- & Diglycerides / Soy Lecithin", tier: .caution, omega6Pct: 18, smokePoint: "N/A", extraction: "Hydrolyzed Lipid Emulsifier", summary: "Industrial emulsifiers commonly derived from soybean or canola oil.", aliases: ["mono- and diglycerides", "monoglycerides", "soy lecithin", "soya lecithin"]),
        .init(id: "EVOO", name: "Extra Virgin Olive Oil", tier: .cleanFat, omega6Pct: 9, smokePoint: "375°F / 190°C", extraction: "First Cold-Pressed Fruit Oil", summary: "Polyphenol-rich cold-pressed olive fruit oil (~73% monounsaturated oleic acid).", aliases: ["extra virgin olive oil", "olive oil", "virgin olive oil"]),
        .init(id: "AVO", name: "100% Pure Avocado Oil", tier: .cleanFat, omega6Pct: 12, smokePoint: "500°F / 260°C", extraction: "Cold-Pressed Fruit Pulp", summary: "High-smoke-point monounsaturated fruit oil ideal for searing, roasting, mayo, and kettle chips.", aliases: ["avocado oil"]),
        .init(id: "GHEE", name: "Grass-Fed Butter & Ghee", tier: .cleanFat, omega6Pct: 2, smokePoint: "485°F / 252°C (Ghee)", extraction: "Churned / Clarified Milkfat", summary: "Heat-stable ancestral dairy fat rich in butyrate and fat-soluble vitamins.", aliases: ["butter", "ghee", "clarified butter"]),
        .init(id: "TAL", name: "Grass-Fed Beef Tallow", tier: .cleanFat, omega6Pct: 2, smokePoint: "420°F / 215°C", extraction: "Rendered Suet Fat", summary: "Traditional crisp frying & roasting fat with ~2% polyunsaturated fat.", aliases: ["beef tallow", "tallow"]),
        .init(id: "COCO", name: "Virgin Coconut Oil", tier: .cleanFat, omega6Pct: 2, smokePoint: "350°F / 177°C", extraction: "Cold-Pressed Coconut Meat", summary: "90%+ saturated medium-chain fatty acids with ultra-low oxidation.", aliases: ["coconut oil"]),
        .init(id: "CACAO", name: "Pure Cocoa Butter", tier: .cleanFat, omega6Pct: 3, smokePoint: "375°F / 190°C", extraction: "Pressed Cacao Bean Fat", summary: "Clean stable confectionary fat in real dark chocolate.", aliases: ["cocoa butter"])
    ]

    static func analyze(barcode: String, name: String, brand: String, ingredients: String) -> SeedOilVerdictReport {
        let lower = ingredients.lowercased()
        var badIDs: [String] = []
        var cleanIDs: [String] = []
        var hasSeed = false
        var hasCaution = false

        for fp in guide {
            if fp.aliases.contains(where: { lower.contains($0) }) {
                switch fp.tier {
                case .seedOil:
                    badIDs.append(fp.id)
                    hasSeed = true
                case .caution:
                    badIDs.append(fp.id)
                    hasCaution = true
                case .cleanFat:
                    cleanIDs.append(fp.id)
                }
            }
        }

        let banner: String
        let load: Int
        if hasSeed {
            banner = "SEED OILS DETECTED"
            load = min(98, 68 + badIDs.count * 11)
        } else if hasCaution {
            banner = "REFINED BLEND CAUTION"
            load = 46
        } else {
            banner = "100% SEED-OIL FREE"
            load = 8
        }

        let nl = name.lowercased()
        let swapTitle: String
        let swapDesc: String
        if nl.contains("ranch") || nl.contains("dressing") || nl.contains("mayo") {
            swapTitle = "100% Pure Avocado Oil Ranch / Mayo"
            swapDesc = "Made with cold-pressed avocado oil & pasture-raised egg yolks — zero soybean or canola oil."
        } else if nl.contains("oat") || nl.contains("milk") {
            swapTitle = "2-Ingredient Organic Oat or Almond Milk"
            swapDesc = "Just organic oats/almonds, filtered water & sea salt — zero rapeseed/canola emulsifier oil."
        } else if nl.contains("hummus") {
            swapTitle = "Extra Virgin Olive Oil & Tahini Hummus"
            swapDesc = "Chickpeas, sesame tahini, lemon & 100% extra virgin olive oil (no soybean/sunflower oil)."
        } else {
            swapTitle = "Cooked in Avocado Oil, EVOO, Butter or Tallow"
            swapDesc = "Swap industrial Hateful-8 seed oils for cold-pressed fruit oils or grass-fed ancestral fats."
        }

        return SeedOilVerdictReport(
            id: UUID(),
            barcode: barcode,
            productName: name,
            brand: brand,
            hasSeedOils: hasSeed,
            hasCautionFat: hasCaution,
            bannerTitle: banner,
            refiningLoad: load,
            ingredientsRaw: ingredients,
            detectedBadIDs: badIDs,
            detectedCleanIDs: cleanIDs,
            cleanSwapTitle: swapTitle,
            cleanSwapDesc: swapDesc,
            scannedAt: Date()
        )
    }

    static let samples: [SeedOilVerdictReport] = [
        analyze(barcode: "0071100004120", name: "Classic Buttermilk Ranch Dressing", brand: "ValleyFarm Kitchen", ingredients: "Soybean Oil, Water, Cultured Buttermilk, Egg Yolk, Canola Oil, Distilled Vinegar, Sugar, Salt, Monosodium Glutamate, Xanthan Gum, Soy Lecithin."),
        analyze(barcode: "0850012456012", name: "Sea Salt Avocado Oil Kettle Chips", brand: "TerraPure Snacks", ingredients: "Organic Non-GMO Potatoes, 100% Pure Avocado Oil, Unrefined Sea Salt."),
        analyze(barcode: "0739437661625", name: "Creamy Barista Oat Milk", brand: "NordicOat Co.", ingredients: "Oat Base (Water, Oats 10%), Rapeseed Oil, Dipotassium Phosphate, Calcium Carbonate, Sea Salt."),
        analyze(barcode: "0041321005510", name: "Roasted Garlic Chickpea Hummus", brand: "Mediterra Deli", ingredients: "Cooked Chickpeas, Tahini, Water, Soybean Oil, Sunflower Oil, Roasted Garlic, Citric Acid, Salt."),
        analyze(barcode: "0815654020088", name: "Artisan Rosemary Butter Crackers", brand: "PastureBake", ingredients: "Organic Unbleached Wheat Flour, Grass-Fed Butter, Extra Virgin Olive Oil, Fresh Rosemary, Sea Salt."),
        analyze(barcode: "0852466006019", name: "100% Avocado Oil Mayo", brand: "PrimalPantry", ingredients: "Avocado Oil, Organic Eggs, Organic Egg Yolks, Organic Vinegar, Sea Salt, Organic Rosemary Extract.")
    ]
}
