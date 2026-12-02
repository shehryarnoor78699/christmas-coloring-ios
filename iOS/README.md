# Typewriter Notes for iOS (Native SwiftUI)

Typewriter Notes for iOS is a native SwiftUI + UIKit writing desk built to match the original Android & HTML/CSS design 1:1 while complying strictly with Apple App Store Review Guidelines.

## Configured IDs & Monetization

- **Bundle ID**: `com.shehryarnoor.typewriternotes.ios`
- **One-Time StoreKit 2 Product ID**: `typewriter_pro` (`PKR 2,000` / `$6.99 USD` Tier — Non-Consumable)
  - **Free Features**: Writing desk, offline autosave, search, 4 paper stocks (`Ivory`, `Linen`, `Sage`, `Rose`), all 4 inks (`Black`, `Sepia`, `Indigo`, `Wine`), warm desk lamp with 4 tuning sliders, mechanical `.wav` sounds, and **1 Free `Basic` Export**.
  - **Typewriter Pro (`PKR 2,000` / `$6.99` One-Time)**: Unlocks **unlimited PDF, PNG & print exports**, **`A4`, `A5` & `US Letter` print-ready PDF layouts**, **`Laid` & `Speckled` specialty papers**, and **removes the AdMob banner** from `My notes`.
- **iOS AdMob App ID (`Info.plist`)**: `ca-app-pub-8208574341643012~8117932540`
- **iOS AdMob Banner Unit ID (Release)**: `ca-app-pub-8208574341643012/6804850877`
- **iOS AdMob Test Banner Unit ID (`#if DEBUG`)**: `ca-app-pub-3940256099942544/2435281174`

## Local Build Instructions (macOS / Xcode 16+)

1. Install XcodeGen if not already installed (`brew install xcodegen`).
2. Generate the Xcode project:
   ```bash
   cd iOS
   xcodegen generate
   open TypewriterNotes.xcodeproj
   ```
3. In Xcode, select an iPhone simulator (e.g. **iPhone 16 Pro**) and press **Cmd + R**.
   - The scheme automatically attaches `StoreKit/TypewriterNotes.storekit` so you can test purchasing and restoring `typewriter_pro` locally without an App Store Connect sandbox account.

## Verification & QA Test Plan

1. **Offline & Airplane Mode Persistence**:
   - Enable Airplane Mode, create 2+ notes with different papers/inks, quit the app from the App Switcher, relaunch, and confirm the active note, search results, lamp settings, and sound toggle restore cleanly.
2. **Free Print & Export vs. Pro Feature Gating**:
   - As a Free user, open **Note options → Export & Print**: verify **Print note (Free)**, **Export PNG (Free)**, and **Basic / A5 / US Letter PDF** export cleanly via the iOS Share Sheet / AirPrint (including on iPad without popover crash).
   - Tap **A4 · Pro** or **Laid · Pro / Speckled · Pro**: verify the **Typewriter Pro** StoreKit sheet opens showing localized price (`Rs 2,000` / `$6.99`) and **Restore purchases**.
3. **StoreKit 2 Purchase, Offline Entitlement & Restore**:
   - Complete purchase via `TypewriterNotes.storekit`: verify `A4`, `Laid`, and `Speckled` unlock immediately and the `My notes` AdMob banner disappears.
   - Relaunch in Airplane Mode and verify Pro remains unlocked.
4. **Apple App Review Compliance (ATT + AdMob + Privacy)**:
   - Verify no ATT dialog blocks first launch on the Writing Desk; ATT & UMP consent run cleanly only when a Free user opens `My notes`.
   - Confirm `PrivacyInfo.xcprivacy`, `NSUserTrackingUsageDescription`, `SKAdNetworkItems`, and the bundled offline `Privacy policy` are present.
