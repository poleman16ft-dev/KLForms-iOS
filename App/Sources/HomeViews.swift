import SwiftUI
import UniformTypeIdentifiers
import KLFormsCore

struct HomeView: View {
    @EnvironmentObject var m: AppModel
    @State private var tab = 0
    @State private var showNew = false
    @State private var showImport = false
    @State private var showPaste = false
    @State private var showSettings = false
    @State private var showLog = false
    @State private var qrText: String?
    @State private var qrTitle = ""
    @State private var editing: Template?
    @State private var deleteId: String?
    @State private var shareItem: URL?
    @State private var deleteTplId: String?

    var active: [String] { m.index.order.filter { !(m.index.meta[$0]?.fin ?? false) } }
    var finished: [String] { m.index.order.filter { m.index.meta[$0]?.fin ?? false } }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 10) {
                    Image("KLLogo").resizable().frame(width: 38, height: 38)
                    Text("KL Forms").font(.title2.bold())
                    Spacer()
                    Button { showSettings = true } label: { Label("Settings", systemImage: "gearshape") }.buttonStyle(.bordered)
                }
                HStack {
                    Text("Your name").font(.caption).foregroundColor(.secondary)
                    TextField("Recorded on every change", text: Binding(get: { m.myName }, set: { m.myName = $0 })).textFieldStyle(.roundedBorder)
                }
                Button { showNew.toggle() } label: { Text("＋ New form").frame(maxWidth: .infinity) }.buttonStyle(.borderedProminent)
                if showNew {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Start a new form from:").font(.subheadline.bold())
                        ForEach(m.index.templates) { t in
                            Button(t.name) { showNew = false; m.useTemplate(t.id) }.buttonStyle(.bordered).frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }.card()
                }
                Picker("", selection: $tab) {
                    Text("Active (\(active.count))").tag(0)
                    Text("Finished (\(finished.count))").tag(1)
                }.pickerStyle(.segmented)
                let ids = tab == 0 ? active : finished
                if ids.isEmpty {
                    Text(tab == 0 ? "No forms yet. Tap ＋ New form and pick a template." : "No finished forms yet.").foregroundColor(.secondary).padding(.vertical, 8)
                }
                ForEach(ids, id: \.self) { id in formCard(id) }

                Text("Templates").font(.title3.bold()).padding(.top, 10)
                HStack {
                    Button("New template") { editing = Template(name: "", project: "", title: "", weather: true, wxp: [WxBlock(uid: "wx", at: 0)], info: [InfoField(k: "Location"), InfoField(k: "Form date")], sections: [Section(title: "Section 1", items: [Question(t: "")])]) }.buttonStyle(.bordered)
                    Button("Import template") { showImport = true }.buttonStyle(.bordered)
                    Button("From pasted text") { showPaste = true }.buttonStyle(.bordered)
                }.font(.footnote)
                ForEach(m.index.templates) { t in templateCard(t) }

                Button { showLog = true } label: { Text("Version history (v\(KLVersion.name))").frame(maxWidth: .infinity) }.buttonStyle(.bordered).padding(.top, 8)
            }.padding(16)
        }
        .navigationTitle("").navigationBarHidden(true)
        .sheet(isPresented: $showSettings) { NavigationStack { SettingsView() } }
        .sheet(isPresented: $showLog) { NavigationStack { VersionLogView() } }
        .sheet(isPresented: $showImport) { ImportView() }
        .sheet(isPresented: $showPaste) { PasteFormView(onOpen: { editing = $0 }) }
        .sheet(item: Binding(get: { qrText.map { QRItem(text: $0, title: qrTitle) } }, set: { if $0 == nil { qrText = nil } })) { QRView(item: $0) }
        .sheet(item: Binding(get: { shareItem.map { ShareURL(url: $0) } }, set: { if $0 == nil { shareItem = nil } })) { ShareSheet(items: [$0.url]) }
        .fullScreenCover(item: $editing) { t in NavigationStack { TemplateEditorView(initial: t, isNew: !m.index.templates.contains(where: { $0.id == t.id })) } }
        .alert("Delete this form?", isPresented: Binding(get: { deleteId != nil }, set: { if !$0 { deleteId = nil } })) {
            Button("Delete", role: .destructive) { if let id = deleteId { m.deleteForm(id) }; deleteId = nil }
            Button("Cancel", role: .cancel) { deleteId = nil }
        } message: { Text("The form and its photos stored in the app are removed. Photos already saved in your Google Drive are not touched.") }
        .alert("Delete this template?", isPresented: Binding(get: { deleteTplId != nil }, set: { if !$0 { deleteTplId = nil } })) {
            Button("Delete", role: .destructive) { if let id = deleteTplId { m.deleteTemplate(id) }; deleteTplId = nil }
            Button("Cancel", role: .cancel) { deleteTplId = nil }
        } message: { Text("Forms already started from it keep their own questions.") }
    }

    func formCard(_ id: String) -> some View {
        let meta = m.index.meta[id]
        return VStack(alignment: .leading, spacing: 6) {
            Text(meta?.title.isEmpty == false ? meta!.title : "Untitled form").font(.headline)
            Text(((meta?.project ?? "").isEmpty ? "" : (meta!.project + " · ")) + "Updated " + (meta?.updated ?? "")).font(.caption).foregroundColor(.secondary)
            if let mt = meta, !mt.fin {
                Text("\(mt.done) of \(mt.total) answered").font(.caption).foregroundColor(.secondary)
                ProgressView(value: Double(mt.done), total: Double(max(mt.total, 1)))
            }
            HStack {
                Button("Open") { m.openForm(id) }.buttonStyle(.borderedProminent)
                if meta?.fin == true { Button("Move back to active") { m.setFinished(id, false) }.buttonStyle(.bordered) }
                Button("Delete", role: .destructive) { deleteId = id }.buttonStyle(.bordered)
            }.font(.footnote)
        }.card().onTapGesture { m.openForm(id) }
    }

    func templateCard(_ t: Template) -> some View {
        let nq = t.sections.reduce(0) { $0 + $1.items.count }
        return VStack(alignment: .leading, spacing: 8) {
            Text(t.name).font(.headline)
            Text("\(t.sections.count) section(s) · \(nq) question(s)").font(.caption).foregroundColor(.secondary)
            HStack {
                Button("Use") { m.useTemplate(t.id) }.buttonStyle(.borderedProminent)
                Button("Edit") { editing = t }.buttonStyle(.bordered)
            }
            HStack {
                Button("Share file") { shareFile(t) }.buttonStyle(.bordered)
                Button("Copy code") { UIPasteboard.general.string = TemplateIO.exportJson(t); m.toast("Template code copied") }.buttonStyle(.bordered)
                Button("QR code") { showQR(t) }.buttonStyle(.bordered)
                if t.id != "builtin-bv" { Button("Delete", role: .destructive) { deleteTplId = t.id }.buttonStyle(.bordered) }
            }.font(.footnote)
        }.card()
    }

    func shareFile(_ t: Template) {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("BV_Template_\(slug(t.name)).json")
        do { try TemplateIO.exportJson(t).write(to: url, atomically: true, encoding: .utf8); shareItem = url } catch { m.toast("Could not share") }
    }
    func showQR(_ t: Template) {
        if t.sections.isEmpty { m.toast("Add at least one question first"); return }
        let c = TemplateIO.qrWrap(TemplateIO.code(t))
        if c.count > 2900 { m.toast("This template is too big for a QR code - use Share file"); return }
        qrTitle = "Template: " + t.name; qrText = c
    }
}

struct QRItem: Identifiable { var id: String { text }; var text: String; var title: String }
struct ShareURL: Identifiable { var id: String { url.absoluteString }; var url: URL }

struct QRView: View {
    let item: QRItem
    @Environment(\.dismiss) var dismiss
    var body: some View {
        VStack(spacing: 14) {
            Text(item.title).font(.headline)
            if let img = QRImage.make(item.text) {
                Image(uiImage: img).interpolation(.none).resizable().scaledToFit().padding(16).background(Color.white).frame(maxWidth: 420)
            }
            Text("On the other phone: open KL Forms, Templates, Import template, Scan QR (or use the phone camera). The template is added right away.")
                .font(.footnote).foregroundColor(.secondary).multilineTextAlignment(.center).padding(.horizontal)
            Button("Close") { dismiss() }.buttonStyle(.borderedProminent)
        }.padding()
    }
}

struct ImportView: View {
    @EnvironmentObject var m: AppModel
    @Environment(\.dismiss) var dismiss
    @State private var text = ""
    @State private var scanning = false
    @State private var picking = false
    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 12) {
                Text("Paste a template code, scan a QR code, or choose a file.").font(.subheadline).foregroundColor(.secondary)
                TextEditor(text: $text).frame(height: 140).overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.gray.opacity(0.4)))
                HStack {
                    Button("Import") { if m.importTemplate(text) { dismiss() } }.buttonStyle(.borderedProminent).disabled(text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    Button("Scan QR") { scanning = true }.buttonStyle(.bordered)
                    Button("Choose file") { picking = true }.buttonStyle(.bordered)
                }
                Spacer()
            }.padding().navigationTitle("Import template").navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } } }
            .fullScreenCover(isPresented: $scanning) {
                ZStack(alignment: .top) {
                    ScannerView { code in scanning = false; if m.importTemplate(code) { dismiss() } }.ignoresSafeArea()
                    Text("Point the camera at the QR code").padding(8).background(.black.opacity(0.6)).foregroundColor(.white).clipShape(Capsule()).padding(.top, 50)
                    VStack { Spacer(); Button("Cancel") { scanning = false }.buttonStyle(.borderedProminent).padding(.bottom, 40) }
                }
            }
            .sheet(isPresented: $picking) { FilePicker { s in picking = false; if m.importTemplate(s) { dismiss() } } }
        }
    }
}

struct PasteFormView: View {
    @EnvironmentObject var m: AppModel
    @Environment(\.dismiss) var dismiss
    var onOpen: (Template) -> Void
    @State private var text = ""
    @State private var err = ""
    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 12) {
                Text("Paste a checklist: the first line is the form name, numbered or bulleted lines are Yes/No questions, and a line without a number between questions starts a new section.").font(.footnote).foregroundColor(.secondary)
                TextEditor(text: $text).frame(height: 240).overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.gray.opacity(0.4)))
                if !err.isEmpty { Text(err).foregroundColor(.red).font(.footnote) }
                Button("Make the form") {
                    do { let t = try TemplateIO.parseTextForm(text, existing: m.index.templates); dismiss(); DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { onOpen(t) } }
                    catch { err = (error as? TemplateError)?.message ?? "Could not read that text" }
                }.buttonStyle(.borderedProminent)
                Spacer()
            }.padding().navigationTitle("Form from pasted text").navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } } }
        }
    }
}

struct VersionLogView: View {
    @EnvironmentObject var m: AppModel
    @Environment(\.dismiss) var dismiss
    var body: some View {
        List(m.changelog, id: \.v) { e in
            VStack(alignment: .leading, spacing: 4) {
                Text(e.v).font(.headline) + Text("  " + e.t).font(.caption).foregroundColor(.secondary)
                ForEach(e.notes, id: \.self) { Text("• " + $0).font(.footnote) }
            }
        }.navigationTitle("Version history").navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
    }
}
