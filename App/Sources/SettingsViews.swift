import SwiftUI
import PhotosUI
import KLFormsCore

struct SettingsView: View {
    @EnvironmentObject var m: AppModel
    @Environment(\.dismiss) var dismiss
    @State private var name = ""
    @State private var prof = Profile()
    @State private var stamp = StampConfig()
    @State private var wm = WatermarkConfig()
    @State private var locTitle = true
    @State private var policy = "creator"
    @State private var wmPick: [PhotosPickerItem] = []
    @State private var loaded = false

    var body: some View {
        SwiftUI.Form {
            Section("Your name") {
                TextField("Name (shown on edits and photos)", text: $name)
            }
            Section("Prepared by (reports)") {
                TextField("Role", text: $prof.role); TextField("Company", text: $prof.company)
                TextField("Email", text: $prof.email).keyboardType(.emailAddress).textInputAutocapitalization(.never)
                TextField("Phone", text: $prof.phone).keyboardType(.phonePad)
            }
            Section("Form title") {
                Toggle("Add the Location to the form title", isOn: $locTitle)
            }
            Section("Text on photos") {
                Toggle("Stamp photos", isOn: $stamp.on)
                Toggle("Date and time", isOn: $stamp.dt); Toggle("GPS", isOn: $stamp.gps)
                Toggle("Project", isOn: $stamp.proj); Toggle("Location", isOn: $stamp.loc)
                Toggle("Form title", isOn: $stamp.form); Toggle("My name", isOn: $stamp.by)
                Picker("Date source", selection: $stamp.dsrc) { Text("Today, when the photo is taken").tag("now"); Text("Form date (if filled in)").tag("form") }
                if stamp.dsrc == "custom" { TextField("Custom date text", text: $stamp.custom) }
                Picker("Size", selection: $stamp.size) { Text("S").tag("S"); Text("M").tag("M"); Text("L").tag("L") }.pickerStyle(.segmented)
                Picker("Position", selection: $stamp.pos) { Text("Top left").tag("tl"); Text("Top right").tag("tr"); Text("Bottom left").tag("bl"); Text("Bottom right").tag("br") }
            }
            Section("Watermark") {
                Toggle("Show watermark", isOn: $wm.on)
                PhotosPicker(selection: $wmPick, maxSelectionCount: 1, matching: .images) { Text(wm.data.isEmpty ? "Choose a logo" : "Change logo") }
                if !wm.data.isEmpty { Button("Remove logo", role: .destructive) { wm.data = "" } }
                Stepper("Opacity \(wm.op)%", value: $wm.op, in: 10...100, step: 10)
                Stepper("Size \(wm.size)%", value: $wm.size, in: 5...60, step: 5)
                Picker("Position", selection: $wm.pos) { Text("Top left").tag("tl"); Text("Top right").tag("tr"); Text("Bottom left").tag("bl"); Text("Bottom right").tag("br") }
            }
            Section("Template changes on shared forms") {
                Picker("When the template changes", selection: $policy) {
                    Text("Creator decides").tag("creator"); Text("Always update").tag("always"); Text("Never update").tag("never")
                }
            }
            Section("About") {
                Text(KLVersion.name)
            }
        }
        .navigationTitle("Settings").navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { save(); dismiss() } } }
        .onAppear {
            guard !loaded else { return }
            loaded = true
            name = m.myName; prof = m.profile; stamp = m.stampCfg; wm = m.wmCfg; locTitle = m.locTitleOn; policy = m.tplPolicy
        }
        .onChange(of: wmPick) { items in
            guard let it = items.first else { return }
            Task {
                if let d = try? await it.loadTransferable(type: Data.self), let img = UIImage(data: d) {
                    wm.data = PhotoTools.dataURL(PhotoTools.shrink(img, maxSide: 400)) ?? ""
                }
                wmPick = []
            }
        }
    }
    func save() {
        m.prefs.set(Keys.name, name.trimmingCharacters(in: .whitespaces))
        m.profile = prof; m.stampCfg = stamp; m.wmCfg = wm; m.locTitleOn = locTitle; m.tplPolicy = policy
    }
}
