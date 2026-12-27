# Changelog

## v4.20.1 — 2026-12-27 09:30 CT
- New look for the crown logo and app icon: the letters, blue color, glow and crown now match across all the KL apps. The icon background is now the same light gray as the others.

## v4.20.0 — 2026-12-16 02:10 CT
- **Photo descriptions.** Each photo now has an "Add description" box under the picture. The text shows under the picture in the on-screen report and the PDF, and it is also added to the item's note (so it appears in the Notes summary). Editing or clearing the description updates that line in the note; removing the photo removes its line.

## v4.19.8 — 2026-12-11 19:40 CT
- The **Notes summary** now starts with the form's **location** (the Location field), shown at the top without a label.

## v4.19.7 — 2026-12-11 19:10 CT
- New **KL Forms logo and app icon** (gold crown over glowing blue "Forms"), on the home screen, top bar and as the app icon (Android and iPhone).

## v4.19.6 — 2026-12-10 22:30 CT
- The **Notes summary** now shows just the notes, without the question or item number.

## v4.19.5 — 2026-12-10 22:10 CT
- Pop-up messages (like "Adding photo...") now show **higher on the screen**, so the phone's bottom bar no longer covers them, and taps go through them to the buttons underneath.

## v4.19.4 — 2026-12-10 20:40 CT
- Reports now start with a **Notes summary**: every note from the form listed in one place with its item number (on-screen report, PDF and text report).

## v4.19.3 — 2026-12-09 16:10 CT
- New **KL Forms logo** (gold crown over blue FORMS letters) on the home screen and the top bar, and as the **app icon** (Android and iPhone).
- Photos taken with Add photo are now kept in your gallery in a **KL Forms** folder (before: BV). New **Settings, Photo save location** lets you pick DCIM or Pictures and the folder name (Android).

## v4.19.2 — 2026-12-09 15:40 CT
- Photo text now uses **today's date and time** (when the photo is taken) and your **current GPS position** by default. Before, it used the date typed in the form, which could be an old date. If you had chosen the form date, it is switched to today's date once; you can pick the form date again in Settings, Text on photos. A GPS position older than one minute is no longer reused.

## v4.19.1 — 2026-12-08 19:10 CT
- Add photo now asks the camera for the **back lens**, so it opens the normal way instead of selfie mode (Android and iPhone). Some Android camera apps may still use their own last-used lens; if yours does, pick the camera app in Settings.

## v4.19.0 — 2026-12-03 20:20 CT
- Templates list: new **QR code** button next to Share file / Copy code. Scan it in the app or with the phone camera to add the template. Help text on the QR screen. Too-big templates still use Share file.

## v4.18.0 — 2026-12-03
- Skip rules now follow the question they skip, not its number. If you move, add, delete or reorder questions in a template, a question that is skipped stays skipped, and the skip box updates to the new numbers by itself.
- Existing templates keep working as they are. They are converted the first time you open them in the editor.
- If every question a skip pointed to is deleted, the skip is cleared.

## v4.17.1 — 2026-12-02
- Note, Add photo and Add from file now always sit side by side in one row, even when a photo count badge is showing.

## v4.17.0 — 2026-12-02
- When you delete a report that has photos saved in Google Drive, you now choose: delete the form and move its Drive photos folder to the trash, delete the form and keep the photos, or cancel.
- Photos go to the Google Drive trash, not gone for good. You can restore them from Drive within 30 days.
- If Google cannot be reached the form is not deleted, so the photos are never left behind by accident. You can still choose to keep the photos.
- If saving photos to Google Drive fails, a Retry button appears (on the top-of-form line and on the report screen).
- Photos are now saved to your Google Drive as you add them, in the background, into the form's photo folder. A small line at the top of the form shows progress. If there is no signal it keeps trying, and Generate Report finishes anything left.

## v4.16.0 — 2026-12-02
- Add photo now opens the camera straight away, with no question first. It uses the camera app you chose in Settings, or your phone's normal camera. Choose Ask every time in Settings if you want to pick the app each time.
- New Add from file button next to Add photo: choose one or more pictures already on your phone.
- Settings, Camera app text updated to match.

## v4.15.0 — 2026-12-02
- Weather can now go in as many places as you like. In the template editor tap Add weather, then use its up and down arrows to move it between sections, the same way you move sections.
- Each weather spot has its own name, rain amount and Get live weather button, so you can record weather more than once (for example morning and afternoon).
- Every weather spot shows in the report, PDF and text version in the place you put it, and updates on live-shared forms.
- Existing templates are unchanged: the old Weather section stays where it was. Templates with the weather box turned off stay off.

## v4.14.0 — 2026-12-02
- Live-shared forms: when the template has changed, the person who created the form sees Update for everyone. It changes the form for every person on it. Answers, notes and photos are kept, and the change shows in everyone's change log.
- New Settings option, Shared forms: choose whether only the creator, or anyone on the form, can update a shared form from a changed template. Default is only the creator.
- People who are not allowed to update still see the notice, explaining that only the creator can.

## v4.13.1 — 2026-12-02
- The notice that the template has changed now stands out: amber box that pulses, a warning icon, a pulsing Update button, and it stays pinned at the top while you scroll the form.

## v4.13.0 — 2026-12-02
- When you change a template, forms already made from it now ask when you open them: "The template has changed. Update this form?" It says what changed (questions added, removed, reworded).
- Update this form keeps all answers, notes, photos and the form detail you typed. Not now hides the prompt until the template changes again.
- Live-shared forms show the notice but cannot be updated, so everyone stays on the same questions.
- The update is written to the form's change log.

## v4.12.0 — 2026-12-02
- When you generate a report, every photo is also saved to its own folder in your Google Drive (KL Forms - <form title> - photos). The folder is set to anyone with the link can view.
- In the report, each photo is a link: tap it to open the full picture in Drive. This works in the PDF and on the report screen. There is also a link at the top to the whole folder.
- The report PDF works for anyone, with or without the app. Open the web link or send the PDF; the photo links open in any browser.
- Photos already uploaded are not uploaded again. Needs Google sign-in (Settings). Without it the report is made as before, with a note.
- Photos are saved at the size stored in the form (up to 1000 px). The original camera files stay on your phone.

## v4.11.3 — 2026-12-02
- Scanning a join QR on a phone with no copy of the form now shows a "Restoring..." note on the home screen and, if the form cannot be rebuilt, a clear reason (network error, or nothing saved in that Google Sheet) instead of staying silent.

## v4.11.2 — 2026-12-02
- Fixed: after sharing a form and deleting it, scanning the join QR code on the same phone opened the app with no form (the phone ignored its own earlier changes in the sheet). A phone with no copy of the form now reads everything from the sheet and rebuilds it.

## v4.11.1 — 2026-12-01
- Removed the Photos button. The Add photo button sits next to Note and goes straight to taking the picture. Thumbnails still show under the question.

## v4.11.0 — 2026-11-30
- The Note / Photos button is split into two buttons, Note and Photos, each with its own count. Each opens only its own area.

## v4.10.1 — 2026-11-30
- Questions hidden by a skip answer are no longer counted in any totals: the home screen "x of y answered" and the report counts (unanswered, notes, photos) now leave them out.

## v4.10.0 — 2026-11-30
- New: watermark on photos. Settings > Watermark: load your own image, set opacity, size and position (9 spots), with a live preview. Added to new photos (including the saved camera original) together with the text stamp.

## v4.9.0 — 2026-11-30
- Template editor: every question has a "Move this question to another section" menu to move one question at a time (it goes to the end of the chosen section). Skip counts are re-checked after a move.

## v4.8.0 — 2026-11-30
- The Location typed in Form detail is added to the end of the form title automatically; it updates as you edit the location. Settings > Form title turns this off.

## v4.7.0 — 2026-11-30
- Settings > Camera app lists every app on the phone, not just standard camera apps. Choose an app like Timestamp Camera: Add photo opens it, you take the photo, then come back and pick it from the gallery. Photos from such an app are not stamped a second time by KL Forms.

## v4.6.1 — 2026-11-30
- Photos taken with the camera now get the stamp on the original full-size picture saved in the phone gallery (DCIM/BV), not just on the copy inside the app. Photos picked from the gallery are stamped in the app copy only.

## v4.6.0 — 2026-11-30
- New: Settings > Camera app. Add photo keeps using the phone's default camera. You can pick a specific camera app or choose "Ask every time" to list every camera app on the phone.

## v4.5.1 — 2026-11-30
- Photo text now uses the form's own Date and Location fields by default (time of day is still the photo's time). If the form has no date, today's date is used. Settings > Text on photos: switch the date to "when the photo is taken", or turn off the form location.

## v4.5.0 — 2026-11-30
- New: text is stamped onto each new photo (date & time, GPS, project, form title, your name, custom text), like a survey camera. Settings > Text on photos: choose the lines, small/medium/large text, corner, with a live preview. Existing photos are not changed.

## v4.4.1 — 2026-11-30
- Fixed: scanning a template or join-form QR code with the phone's camera said "no apps can use this QR code". Those QR codes now open KL Forms and import the template / join the form. Scanning from inside the app still works.
- Android: app registers the klforms:// link type.

## v4.4.0 — 2026-11-24
- Home screen has Active and Finished tabs (with counts). Finished forms live in their own tab.

## v4.3.1 — 2026-11-24
- Fixed the home screen "x of y answered" count not updating: notes-and-photos questions (when they have a note or photo) and skipped questions now count as done. Existing forms are recounted on first launch.

## v4.3.0 — 2026-11-24
- After Generate Report the app asks "Is this form finished?". Yes moves the form to a new Finished list on the home screen; Not yet leaves it active. Finished forms can be opened, moved back to active, or deleted.

## v4.2.0 — 2026-11-24
- Fixed "Storage full - newest changes may not be kept" when adding photos. Forms and photos are now stored in the phone's large database (IndexedDB) instead of the ~5 MB browser store. Existing forms migrate automatically on first launch.

## v4.1.0 — 2026-11-20
- Template builder: new question type "Notes & photos only". No Yes/No/N/A or text box; the question shows just a note box and Add photo, always open. Reports, PDF and the web view show the note and photos only, and it is not counted as unanswered.
- Changing a question's type updates the row right away (N/A and skip options hide for notes-only).

## v4.0.0 — 2026-11-20
- Your data now stays in YOUR Google Drive. Sign in with Google (Settings or Live panel); forms you share are saved as a Google Sheet in a "KL Forms" folder in your own Drive. Nothing is stored in the developer's Drive.
- Live sharing between people uses that Sheet: anyone you give the join code to can open and edit that form's sheet. Old join codes (KLS1) must be re-created.
- Web link is now a PDF saved in your own Drive, set to "anyone with the link can view". Update now replaces the same file; turning it off moves it to your Drive trash.
- Shared photos and photo locations travel inside the sheet (hidden tab).
- Needs a Google Cloud OAuth client in assets/google_client.json (sign-in does not work until it is added).

## v3.15.0 — 2026-11-19 13:55 CT
- Template builder: the skip box now also works when the question is answered N/A (not only No). Box label is now "If No or N/A, skip these questions". The note under the question, reports, PDF and web page say "Skipped (because of the answer to 1.3)". Needs the updated Google script (v1.7) for the web page wording.

## v3.14.0 — 2026-11-19 13:05 CT
- The app is now called KL Forms everywhere (home screen name, top bar, titles, footers, web report page, APK file name). The 'If No, skip' box is now on its own full-width row under each question so you can see everything you type, and the buttons on the row above no longer get pushed off the edge.
- The built-in form is still named BV Inverter Lead Remediation/Tenting because that is the name of the form itself. Web page footer needs the updated Google script (KLFormsSync v1.6).

## v3.13.0 — 2026-11-17 17:55 CT
- Template builder: the "If No, skip" box now accepts question numbers. Type 1.5 to skip only question 1.5 when this one is answered No, 1.4-1.6 for a range, or 1.4, 1.6 for a list (it can also point to another section, e.g. 2.1). A plain whole number such as 2 still means "skip the next 2". Save checks the numbers match real questions. Existing templates keep working.
- Note: the numbers refer to the question numbers shown in the editor, so if you move questions around later, re-check the skip boxes.

## v3.12.0 — 2026-11-17 17:15 CT
- Template builder: every question now has an "N/A option" checkbox (and an "N/A on all" button per section). Questions with it show Yes / No / N/A when filling the form; N/A counts as answered, has its own count in the summary, and shows in the PDF, report, copied text, Google Sheet and web page.
- Template builder: new "If No, skip next __" box on each question. When that question is answered No, the next questions in the same section are hidden (shown as Skipped in reports, not counted as unanswered); change the answer and they come back with anything already entered. Both settings are kept when you share or import a template. Needs the updated Google script (BVFormsSync v1.5) for the web page.

## v3.11.0 — 2026-11-16 18:40 CT
- Photos now carry a location: when you add a photo the app records your GPS position (latitude, longitude) with the time and your name, and shows it under the photo, in the PDF caption, in the copied text report, in the Google Sheet Photos tab and on the web report page. Shared to other phones with the photo. Needs Location permission; if it can't get a position the photo is still added without one. Needs the updated Google script (BVFormsSync v1.4) for the sheet and web page.
- Note: the position is where the phone is when the photo is added, so a photo picked from the gallery gets the location of when it was added, not when it was taken.

## v3.10.0 — 2026-11-16 18:10 CT
- New "📋 Make a form from pasted text" on the Templates screen: paste a checklist (first line = form name, numbered or bulleted lines = Yes/No questions, an un-numbered line between questions starts a new section). It opens in the template editor to check, then Save or Save & start form. Works offline.

## v3.9.2 — 2026-11-16 17:50 CT
- New template editor no longer loses your work: if Save says a question is needed, it highlights the first empty question box and keeps everything you typed. A new template is also kept as an unsaved draft and comes back if you leave the screen or close the app (Cancel now asks before throwing it away).

## v3.9.1 — 2026-11-16 17:20 CT
- The web link page now refreshes itself every 30 seconds (and when you switch back to its tab) with no reload and no flicker to the top; the Refresh button is still there. Needs the updated Google script (BVFormsSync v1.3).

## v3.9.0 — 2026-11-16 17:05 CT
- New "📷 Make a form from screenshots" on the Templates screen: pick one or more screenshots or photos of a form (in order). The app reads the text on the phone (no internet needed in the Android app), finds the title, sections, numbered questions and Yes/No answers, removes repeats where screenshots overlap, and opens the result in the template editor to check before saving.
- The Android app now carries its own text reader (adds about 11 MB); the web version loads it when needed.

## v3.8.1 — 2026-11-16 03:45 CT
- Old web links (the Google Sheet address from v3.7.x) are now replaced automatically: the primary phone creates the new report-page link the next time it syncs, and the old Sheet link is dropped. No need to turn the link off and on.

## v3.8.0 — 2026-11-16 02:50 CT
- The web link now opens as a generated report page, not a spreadsheet: header with form title, project and prepared-by, stats, Forms table, weather, every section with Yes/No pills, notes and photo thumbnails, and the change log. Has Refresh and Print buttons; view-only, no app or sign-in needed.
- The underlying Google Sheet stays private; only the photos are shared for the report. Needs the updated Google script (BVFormsSync v1.2). Existing links: turn off and create the link again to get the new report address.

## v3.7.1 — 2026-11-16 01:48 CT
- Screen fit, round 2: the app now measures the phone's status bar and navigation bar itself and leaves that space free at the top and bottom (white cover bars), updating if the bars change. New Settings > Screen fit lets you switch to Manual and set the top and bottom margin in pixels if it still needs tuning.
- Web link is easier to find: Live panel now starts with "Get a web link (view only)". One tap starts sharing and creates the link; Copy, Share, Open and Turn off are underneath.

## v3.7.0 — 2026-11-16 00:52 CT
- New Settings page (⚙ Settings on the home screen) for things that stay put: your name, email, phone, company and role, plus the refresh rate and Google Sheet web app URL/key (with a Test and save button). Saved on the phone and kept across updates.
- Reports (screen, PDF and copied text) now include a "Prepared by" line from your settings.

## v3.6.1 — 2026-11-16 00:33 CT
- Screen fit: the app no longer draws under the phone's status bar, camera notch or bottom navigation bar. Content now stays inside the visible area with white margins; works with gesture and 3-button navigation.

## v3.6.0 — 2026-11-15 23:28 CT
- Live sharing panel now lists everyone on the form: you plus each phone that has checked in (name, primary tag, green = checked in within twice your refresh time, otherwise last seen time). Works through Google Sheet and direct phone link.
- New view-only web link: the primary can tap "Create view-only link" in the Live panel to get a link anyone can open in a browser (no app, no sign-in) to see the form, answers, notes, change log and photos. Copy, Share or Open it, and "Turn off link" any time. Needs the updated Google script (BVFormsSync v1.1).
- Your phone now keeps one device id across restarts, so you appear once in the list.

## v3.5.2 — 2026-11-15 23:01 CT
- The new KL clipboard logo now shows on the home screen, in the top bar of every screen, and as the browser tab icon in the web version. PDF reports stay without a logo.

## v3.5.1 — 2026-11-15 22:59 CT
- Icon updated: smaller KL at the top of the clipboard with three green check marks under it.

## v3.5.0 — 2026-11-15 22:57 CT
- New app icon: a clipboard with KL and a green check on navy (round/adaptive on Android 8+). Replaces the old icon; no data changes.

## v3.4.3 — 2026-11-13 20:19 CT
- Fixed freezing/crashing a few seconds after opening a form that uses Google Sheet sharing: the sheet's change history was being applied one change at a time, each one re-saving the whole form (with all photos) and redrawing the screen. Changes from others are now applied together in one save and one redraw.
- Safety net: if the phone's web view process ever dies, the app reloads itself instead of closing.

## v3.4.2 — 2026-11-13 19:45 CT
- Fixed app freezing when adding photos: the camera permission is now requested once at app start instead of in the middle of choosing a photo (which could leave the photo picker hanging).
- Photos are now shrunk without loading the full-size image into memory (much lighter on big camera photos), added one at a time with an "Adding photo..." message, so the screen stays responsive.

## v1.0.0 — 2026-11-12 17:10 CT
- Initial release: Remediation/Tenting checklist (items 2.1–2.12) built from form photos.
- Per item: Yes/No (2.12 is free text), Attachments, Photos, Issues, Note buttons with counts.
- Timestamps on every answer, issue, photo and attachment.
- Report tab: summary, results table, per-item details, photos; Copy text version.
- Autosave to browser storage.

## v1.1.0 — 2026-11-12 17:15 CT
- Added Download PDF button on Report tab (summary, results table, notes, issues, attachments, photos, page numbers).

## v2.0.0 — 2026-11-12 17:30 CT
- Rebuilt to match BV Inverter Lead Remediation/Tenting PDF (#725): Forms table, Weather, 1. Safety (1.1-1.2), 2. Inverter Lead Remediation (2.1-2.12).
- Clickable Yes/No circles on every task, Note section on every task.
- Generate Report button at the end; PDF download rebuilt to mirror the form layout.
- Removed photos/attachments/issues buttons (not in PDF).

## v2.1.0 — 2026-11-12 17:40 CT
- Android APK build (WebView, fully offline: jsPDF bundled). PDF saves to Downloads; Copy uses the Android clipboard.
- Web app and APK share one codebase.

## v2.2.0 — 2026-11-12 17:45 CT
- Weather: "Get live weather for my location" button. Fills rain total and 7 AM / 12 PM / 4 PM conditions, temp, wind, humidity from Open-Meteo (needs internet + location permission; Android app only).
- APK: added INTERNET and location permissions, native location bridge.

## v2.3.0 — 2026-11-12 17:55 CT
- Notes can hold photos (camera or gallery); thumbnails with remove; resized to 1000px JPEG.
- Generate Report now builds the report and saves the PDF immediately; PDF includes notes and all photos.
- APK: native file chooser (camera + gallery) for photo input.

## v2.3.1 — 2026-11-12 17:40 CT
- Photos taken with the camera are saved to DCIM/BV (next to the phone's camera photos) instead of Pictures/BVTenting.

## v2.4.0 — 2026-11-12 21:10 CT
- Forms section: all fields are now clearly editable (boxed inputs; Template and Included references are multi-line).
- Added "＋ Add field" for extra form rows (removable); extra rows appear in the report and PDF.
- Existing saved entries are kept on update (same storage key, same package and signing key).

## v2.5.0 — 2026-11-12 23:35 CT
- Weather button now fills the CURRENT conditions only (one "Now h:mm" column: condition, temp, wind, humidity) instead of 7 AM / 12 PM / 4 PM slots. Rain = total so far today.
- Existing saved data untouched.

## v3.0.0 — 2026-11-13 02:05 CT
- Multiple forms: new Home screen lists all forms (progress bar, open, delete). App reopens the last form you were in.
- Templates: built-in BV Inverter Lead Remediation/Tenting template plus your own. Create/edit templates (form fields, sections, questions Yes/No or text, weather on/off, reorder). Saved on the phone.
- Share templates as a .json file (Android share sheet; also saved to Downloads) or Copy code; Import from file or pasted code.
- Each form keeps its own copy of its template, so editing a template never changes forms already started.
- Form title and project are editable per form and drive the top bar, report and PDF header.
- Existing form from v2.x is carried over automatically (old data left in place as a backup).
- App label renamed "BV Forms"; APK file renamed BV_Forms_vX.Y.Z.apk.

## v3.1.0 — 2026-11-13 02:30 CT
- New: "Convert a PDF into a form" on the home screen. Pick a form PDF (like the BV Inverter Lead one); the app reads it, builds sections, Yes/No and text questions, Forms info fields and weather, then opens it in the template editor to review and Save or "Save & start form".
- APK bundles the PDF reader so conversion works offline; existing data untouched.

## v3.2.0 — 2026-11-13 03:00 CT
- Timestamps (to the second) and the author's name on every photo — in the form, the report, the PDF and the text version.
- Change log per form: every answer, note, photo add/remove, info, weather, title change is recorded with time and who made it. Shown at the bottom of the form and at the end of the report/PDF.
- "Your name" box on the home screen; recorded on every change and shown on answers, notes and photos.
- Live sharing: 🔗 Live button in a form connects two phones directly (no server) with a code exchange. Answers, notes, photos, info and the change log sync as they happen; edits made while disconnected merge on reconnect.
- In-app version history list on the home screen.

## v3.2.1 — 2026-11-13 02:50 CT
- Live sharing: adds a relay (TURN) fallback for phones on mobile data, shows connection status, and shows a clear message if it cannot connect (failed or 30 s).

## v3.3.0 — 2026-11-13 14:30 CT
- QR codes: Live session codes (both steps), Google Sheet join codes and template codes can be shown as a QR and scanned with the camera instead of typing/pasting. Camera permission added (also used for photos).
- Google Sheets sharing: "Share through Google Sheet" in the Live panel syncs a form between phones through a Google Sheet, so it works on mobile data. The sheet is created inside the Drive folder "BV Forms" with tabs Answers, Info, Photos (photos saved to the same folder) and Change log. Needs the one-time setup script (BVFormsSync.gs).
- Template codes are now compact (KLT1) so they fit in a QR; older JSON codes still import.

## v3.4.0 — 2026-11-13 14:10 CT
- Refresh rate option in the Live panel: every 1 / 5 / 15 (default) / 30 / 60 minutes or manual only, plus a "Refresh now" button. Your own changes are still sent right away; the rate controls how often others' changes are fetched.
- Google Sheet sharing: the person who starts sharing a form (the primary) gets their own sub-folder in "BV Forms" in Google Drive; that form's sheet and photos are stored there. Joiners never create folders.

## v3.4.1 — 2026-11-13 14:20 CT
- Primary phone comes preconfigured with the Google Sheet sync URL and key, so "Share through Google Sheet" works straight away with no typing. Phones that join by QR still receive the settings from the QR.
