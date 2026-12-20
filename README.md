# Haptic Lab

A minimal monochrome iPhone app for testing Apple's haptic engine. It includes 18 selectable patterns, intensity and sharpness controls, and repeat playback. Built with SwiftUI and Core Haptics.

## Build an IPA with GitHub Actions

1. Create a new GitHub repository.
2. Upload the contents of this folder to the repository root. Keep the `.github` folder and its workflow.
3. Open **Actions** and select **Build IPA**. It also runs automatically after a push.
4. When the workflow succeeds, open the run and download the **HapticLab-IPA** artifact.
5. Unzip the downloaded artifact to get `HapticLab.ipa`.

The workflow builds for a generic iOS device without signing. Install/sign the IPA with your preferred sideloading method and Apple signing credentials.

## Notes

- Test on a physical iPhone. The iOS simulator does not reproduce the device haptic engine.
- Haptic availability and strength vary by iPhone model and system settings.
- The app uses Core Haptics. It does not request network access or collect data.
