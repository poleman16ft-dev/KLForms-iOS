import SwiftUI
import KLFormsCore

@main
struct KLFormsApp: App {
    @StateObject private var model = AppModel()
    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(model)
                .onOpenURL { model.handleURL($0) }
        }
    }
}

@MainActor
final class AppModel: ObservableObject {
    let prefs = UserDefaultsPrefs()
    let store: FormStore
    let location = LocationFetcher()
    @Published var index: Index
    @Published var form: Form?
    @Published var toastText: String?
    @Published var importText: String?          // from a scanned/opened klforms:// link
    @Published var wxMessage: [String: String] = [:]
    private var track: Track.State?

    init() {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appendingPathComponent("KLForms", isDirectory: true)
        store = FormStore(dir: base)
        index = store.index
    }

    // MARK: settings
    var myName: String {
        get { (prefs.get(Keys.name) ?? "").trimmingCharacters(in: .whitespaces) }
        set { prefs.set(Keys.name, newValue); objectWillChange.send() }
    }
    var locTitleOn: Bool { get { prefs.get(Keys.locTitle) != "0" } set { prefs.set(Keys.locTitle, newValue ? "1" : "0"); objectWillChange.send() } }
    var tplPolicy: String { get { prefs.get(Keys.tplPol) ?? "creator" } set { prefs.set(Keys.tplPol, newValue); objectWillChange.send() } }
    var stampCfg: StampConfig { get { StampConfig.load(prefs) } set { newValue.save(prefs); objectWillChange.send() } }
    var wmCfg: WatermarkConfig { get { WatermarkConfig.load(prefs) } set { newValue.save(prefs); objectWillChange.send() } }
    var profile: Profile { get { Profile.load(prefs) } set { newValue.save(prefs); objectWillChange.send() } }
    var preparedBy: String { let p = profile; return Report.preparedBy(name: myName, role: p.role, company: p.company, email: p.email, phone: p.phone) }

    func toast(_ s: String) {
        toastText = s
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.6) { [weak self] in if self?.toastText == s { self?.toastText = nil } }
    }
    func sync() { index = store.index }

    // MARK: forms
    func openForm(_ id: String) {
        guard let f = store.load(id) else { toast("Could not open that form"); return }
        form = f; track = Track.State(f)
        store.mutateIndex { $0.last = id }; sync()
    }
    func closeForm() { form = nil; track = nil }

    func useTemplate(_ id: String) {
        guard let t = store.template(id) else { return }
        let f = newForm(t)
        store.save(f); store.mutateIndex { $0.order.removeAll { $0 == f.id }; $0.order.insert(f.id, at: 0); $0.last = f.id }
        form = f; track = Track.State(f); sync(); toast("New form created")
    }

    /// Change the open form and save it (tracks who changed what, like Android save()).
    func edit(_ block: (inout Form) -> Void) {
        guard var f = form else { return }
        block(&f)
        f.updated = stamp()
        if var st = track { Track.apply(&f, &st, me: myName); track = st }
        form = f
        if !store.save(f) { toast("Could not save - the phone may be full") }
        sync()
    }
    func setInfo(_ i: Int, _ v: String) {
        edit { f in
            while f.info.count <= i { f.info.append("") }
            f.info[i] = v
            if i < f.tpl.info.count, f.tpl.info[i].k.trimmingCharacters(in: .whitespaces).lowercased() == "location" { f.applyLocTitle(enabled: self.locTitleOn) }
        }
    }
    func deleteForm(_ id: String) { if form?.id == id { closeForm() }; store.delete(id); sync() }
    func setFinished(_ id: String, _ v: Bool) {
        guard var f = form?.id == id ? form : store.load(id) else { return }
        f.fin = v
        store.save(f); if form?.id == id { form = f }; sync()
    }

    // MARK: templates
    func saveTemplate(_ t: Template) { store.saveTemplate(t); sync() }
    func deleteTemplate(_ id: String) { store.deleteTemplate(id); sync() }
    func importTemplate(_ text: String) -> Bool {
        do { let t = try store.importTemplate(TemplateIO.qrUnwrap(text)); sync(); toast("Template \"\(t.name)\" added"); return true }
        catch { toast((error as? TemplateError)?.message ?? "That is not a valid template"); return false }
    }
    func handleURL(_ u: URL) {
        let s = u.absoluteString
        if s.lowercased().hasPrefix("klforms://") { _ = importTemplate(s) }
        else if u.isFileURL, let text = try? String(contentsOf: u, encoding: .utf8) { _ = importTemplate(text) }
    }

    var pendingUpdate: (template: Template, sig: String)? {
        guard let f = form else { return nil }
        return TplUpdate.pending(f, library: index.templates)
    }
    func applyTemplateUpdate() {
        guard let p = pendingUpdate else { return }
        edit { f in
            TplUpdate.apply(&f, p.template)
            f.log.append(LogEntry(t: stampS(), ms: nowMs(), by: self.myName, k: "tpl", d: "Form updated to the changed template"))
        }
        track = form.map { Track.State($0) }
        toast("Form updated")
    }
    func skipTemplateUpdate() { guard let p = pendingUpdate else { return }; edit { $0.tplSkip = p.sig } }

    // MARK: photos
    func addPhoto(_ uid: String, _ img: UIImage) async {
        guard let f = form else { return }
        let fix = await location.current()
        let cfg = stampCfg
        let small = PhotoTools.shrink(img)
        let lines = Stamp.lines(cfg, Clock.now(), fix: fix.map { ($0.coordinate.latitude, $0.coordinate.longitude) }, form: f, by: myName)
        let out = PhotoTools.stamp(small, lines: lines, cfg: cfg, wm: wmCfg)
        guard let url = PhotoTools.dataURL(out) else { toast("Could not add the photo"); return }
        let loc = fix.map { String(format: "%.5f, %.5f", $0.coordinate.latitude, $0.coordinate.longitude) } ?? ""
        let p = Photo(data: url, w: Int(out.size.width), h: Int(out.size.height), ts: stampS(), by: myName, loc: loc)
        edit { $0.items[uid, default: ItemData()].photos.append(p) }
    }
    func removePhoto(_ uid: String, _ id: String) { edit { $0.items[uid]?.removePhoto(id) } }
    func setPhotoDesc(_ uid: String, _ id: String, _ v: String) { edit { $0.items[uid]?.setPhotoDesc(id, v) } }

    // MARK: weather
    func fetchWeather(_ uid: String) async {
        wxMessage[uid] = "Getting weather..."
        guard let loc = await location.current(timeout: 10) else { wxMessage[uid] = "Could not get your location. Allow Location for KL Forms in Settings."; return }
        do {
            let (d, resp) = try await URLSession.shared.data(from: Weather.url(lat: loc.coordinate.latitude, lon: loc.coordinate.longitude))
            if let h = resp as? HTTPURLResponse, h.statusCode != 200 { throw TemplateError("HTTP \(h.statusCode)") }
            let r = try Weather.parse(d)
            edit { $0.wxSetAll(uid, rain: r.rain, upd: r.upd, wx: r.cells) }
            wxMessage[uid] = "Current weather as of \(stamp()) (Open-Meteo)"; toast("Weather updated")
        } catch { wxMessage[uid] = "Could not get weather (\(error.localizedDescription)). Check your connection." }
    }

    // MARK: report
    var changelog: [VersionEntry] {
        guard let u = Bundle.main.url(forResource: "CHANGELOG", withExtension: "md"), let s = try? String(contentsOf: u, encoding: .utf8) else { return [] }
        return Changelog.parse(s)
    }
}
