# KL Forms iOS: porting notes (v4.19.6)

Android is the source of truth. Same version and versionCode (419006); every change goes into both apps.

## Ported
Templates (built-in, create/edit, share file, copy code, QR code, import by paste/scan/file, text-form paste), forms (info fields, weather blocks with Open-Meteo, Yes/No/N/A/text/note-only, skip rules, notes, photos by camera or Photos), template-update notice, change log, report (stats, copy/share text, PDF), settings (name, profile, form-title location, photo text stamp, watermark, template policy), version history. Pref key names match Android. Template codes (KLT0/KLT1, `klforms://c/...`) are interchangeable between the two apps.

## Not ported / different
- Google sign-in and live Drive/Sheets sharing: needs an iOS OAuth client; core `DriveClient` exists but no UI yet.
- Android camera-app chooser: iOS uses the system camera.
- WebRTC live sharing, OCR / PDF-to-template conversion: not done (Vision/PDFKit could be added).
- No in-app purchases or ads exist in the Android app.

## Testing
Core logic: `swift test` in `Packages/KLFormsCore` (Linux-runnable). UI and app tests run only on Codemagic (simulator); nothing was tried on a device.
