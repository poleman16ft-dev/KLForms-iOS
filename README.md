# KL Forms v4.19.8

KL Forms for iPhone: the same app as the Android version (repo poleman16ft-dev/KLForms), written in Swift/SwiftUI.
Same version numbers, same data format; every change is made in both apps.

- `Packages/KLFormsCore`: shared logic (models, skip rules, template codes, report, change log, Drive client). Tests run on Linux: `cd Packages/KLFormsCore && swift test`.
- `App/`: the SwiftUI app. The Xcode project is generated with XcodeGen (`project.yml`): `xcodegen generate`.
- Built on Codemagic (`codemagic.yaml`): tests, then an unsigned .ipa on the `ipa-builds` branch for sideloading.

See PORTING.md for the port status.
