# Pocket Morse Code PCB Trainer (iOS SwiftUI)

Native SwiftUI iOS app replicating the 26-letter Pocket Morse Code PCB trainer with:
- Real-time 650 Hz sine wave audio via `AVAudioEngine` (bypasses iOS silent switch via `.playback` audio session)
- Tactile haptics via `UIImpactFeedbackGenerator` & `UINotificationFeedbackGenerator` (including a threshold tick when a hold crosses from dot to dash)
- Interactive 26-letter PCB layout (tap any LED to play its sequence)
- Free Key & Drill modes with adjustable dot/dash threshold

## Build Unsigned `.ipa` with GitHub Actions (No Mac Required)

1. Create a new **public** GitHub repository (public repos get free `macos-latest` runner minutes).
2. Unzip and push all files in this archive (including `.github/workflows/build.yml`) to the `main` branch.
3. Open the **Actions** tab on GitHub and wait ~2 minutes for **Build Unsigned IPA** to finish.
4. Download the **MorsePCB-IPA** artifact, unzip it to get `MorsePCB.ipa`, and import it into **LiveContainer**.
