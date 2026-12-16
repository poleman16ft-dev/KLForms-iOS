import SwiftUI
import PhotosUI
import KLFormsCore

struct FormScreen: View {
    @EnvironmentObject var m: AppModel
    @State private var showReport = false
    @State private var cameraFor: String?
    @State private var pickFor: String?
    @State private var picked: [PhotosPickerItem] = []
    @State private var viewing: Photo?
    @State private var asking = false

    var body: some View {
        Group {
            if let f = m.form {
                ScrollView {
                    VStack(alignment: .leading, spacing: 14) {
                        header(f)
                        updateNotice
                        infoBox(f)
                        ForEach(wxAt(f.tpl, 0), id: \.uid) { WeatherBox(block: $0) }
                        ForEach(Array(numbered(f.tpl).enumerated()), id: \.offset) { sk, sec in
                            sectionBox(f, sec)
                            ForEach(wxAt(f.tpl, sk + 1), id: \.uid) { WeatherBox(block: $0) }
                        }
                        Button { asking = true } label: { Text("Generate report").frame(maxWidth: .infinity).padding(.vertical, 6) }.buttonStyle(.borderedProminent)
                        changeLog(f)
                    }.padding(16)
                }
                .scrollDismissesKeyboard(.interactively)
                .navigationTitle(f.title).navigationBarTitleDisplayMode(.inline)
                .navigationDestination(isPresented: $showReport) { ReportScreen() }
                .fullScreenCover(isPresented: Binding(get: { cameraFor != nil }, set: { if !$0 { cameraFor = nil } })) {
                    CameraPicker { img in
                        let uid = cameraFor; cameraFor = nil
                        if let img = img, let uid = uid { Task { await m.addPhoto(uid, img) } }
                    }.ignoresSafeArea()
                }
                .photosPicker(isPresented: Binding(get: { pickFor != nil }, set: { if !$0 { pickFor = nil } }), selection: $picked, maxSelectionCount: 10, matching: .images)
                .onChange(of: picked) { items in
                    guard !items.isEmpty, let uid = pickFor ?? lastPick else { return }
                    let list = items; picked = []
                    Task {
                        for it in list { if let d = try? await it.loadTransferable(type: Data.self), let img = UIImage(data: d) { await m.addPhoto(uid, img) } }
                    }
                }
                .sheet(item: $viewing) { p in PhotoViewer(photo: p) }
                .alert("Is this form finished?", isPresented: $asking) {
                    Button("Yes") { m.setFinished(f.id, true); showReport = true }
                    Button("Not yet") { m.setFinished(f.id, false); showReport = true }
                    Button("Cancel", role: .cancel) {}
                } message: { Text("Finished forms move to the Finished tab. You can move them back.") }
            }
        }
    }
    @State private var lastPick: String?

    func header(_ f: Form) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Form title").font(.caption).foregroundColor(.secondary)
            TextField("Title", text: Binding(get: { m.form?.title ?? "" }, set: { v in m.edit { $0.title = v } })).textFieldStyle(.roundedBorder)
            Text("Project").font(.caption).foregroundColor(.secondary)
            TextField("Project", text: Binding(get: { m.form?.project ?? "" }, set: { v in m.edit { $0.project = v } })).textFieldStyle(.roundedBorder)
        }.card()
    }

    @ViewBuilder var updateNotice: some View {
        if let p = m.pendingUpdate, let f = m.form {
            UpdateNotice(diff: TplUpdate.diff(f, p.template))
        }
    }

    func infoBox(_ f: Form) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Forms").font(.headline)
            ForEach(Array(f.tpl.info.enumerated()), id: \.offset) { i, x in
                VStack(alignment: .leading, spacing: 2) {
                    Text(x.k).font(.caption).foregroundColor(.secondary)
                    TextField(x.k, text: Binding(get: { i < (m.form?.info.count ?? 0) ? m.form!.info[i] : "" }, set: { m.setInfo(i, $0) }), axis: .vertical).textFieldStyle(.roundedBorder)
                }
            }
            ForEach(Array(f.extra.enumerated()), id: \.offset) { i, x in
                HStack {
                    TextField("Field", text: Binding(get: { i < (m.form?.extra.count ?? 0) ? m.form!.extra[i].k : "" }, set: { v in m.edit { if i < $0.extra.count { $0.extra[i].k = v } } })).textFieldStyle(.roundedBorder)
                    TextField("Value", text: Binding(get: { i < (m.form?.extra.count ?? 0) ? m.form!.extra[i].v : "" }, set: { v in m.edit { if i < $0.extra.count { $0.extra[i].v = v } } })).textFieldStyle(.roundedBorder)
                    Button { m.edit { if i < $0.extra.count { $0.extra.remove(at: i) } } } label: { Image(systemName: "xmark.circle") }
                }
            }
            Button("＋ Add field") { m.edit { $0.extra.append(ExtraField()) } }.buttonStyle(.bordered).font(.footnote)
        }.card()
    }

    func sectionBox(_ f: Form, _ sec: NumberedSection) -> some View {
        let hid = hiddenFor(f.tpl, f.items)
        return VStack(alignment: .leading, spacing: 10) {
            Text("\(sec.n). \(sec.title)").font(.headline)
            if !sec.sub.isEmpty { Text(sec.sub).font(.caption).foregroundColor(.secondary) }
            if !sec.warn.isEmpty { Text(sec.warn).font(.footnote).padding(8).background(Color.yellow.opacity(0.25)).clipShape(RoundedRectangle(cornerRadius: 6)) }
            ForEach(sec.items, id: \.id) { it in
                Divider()
                question(f, it, skippedBy: hid[it.id])
            }
        }.card()
    }

    func question(_ f: Form, _ it: Numbered, skippedBy: String?) -> some View {
        let d = f.items[it.id] ?? ItemData()
        return VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .top, spacing: 8) {
                Text(it.num).font(.footnote.bold()).foregroundColor(.secondary).frame(minWidth: 34, alignment: .leading)
                Text(it.t).font(.body)
            }
            if let by = skippedBy {
                Text("Skipped (because of the answer to \(by))").font(.footnote).italic().foregroundColor(.secondary)
            } else {
                if it.type == "yn" {
                    HStack(spacing: 8) {
                        answerButton(it.id, "Yes", d.ans, .green)
                        answerButton(it.id, "No", d.ans, .red)
                        if it.na || d.ans == "N/A" { answerButton(it.id, "N/A", d.ans, .gray) }
                    }
                    if !d.ansAt.isEmpty { Text(d.ansAt + (d.ansBy.isEmpty ? "" : " by " + d.ansBy)).font(.caption2).foregroundColor(.secondary) }
                } else if it.type == "text" {
                    TextField("Type the answer", text: Binding(get: { m.form?.items[it.id]?.ans ?? "" }, set: { v in m.edit { $0.items[it.id, default: ItemData()].ans = v; $0.items[it.id]?.ansAt = stamp() } }), axis: .vertical).textFieldStyle(.roundedBorder)
                }
                HStack(spacing: 8) {
                    Button { m.edit { $0.openNote[it.id] = !($0.openNote[it.id] ?? false) } } label: {
                        Label(d.note.isEmpty ? "Note" : "Note ✓", systemImage: "square.and.pencil").lineLimit(1).fixedSize()
                    }.buttonStyle(.bordered)
                    Button { cameraFor = it.id } label: {
                        Label(d.photos.isEmpty ? "Add photo" : "Add photo (\(d.photos.count))", systemImage: "camera").lineLimit(1).fixedSize()
                    }.buttonStyle(.bordered)
                    Button { lastPick = it.id; pickFor = it.id } label: { Label("Add from file", systemImage: "photo").lineLimit(1).fixedSize() }.buttonStyle(.bordered)
                }.font(.footnote)
                if (f.openNote[it.id] ?? false) || it.type == "np" || !d.note.isEmpty {
                    TextField("Note", text: Binding(get: { m.form?.items[it.id]?.note ?? "" }, set: { v in m.edit { $0.items[it.id, default: ItemData()].note = v } }), axis: .vertical).textFieldStyle(.roundedBorder)
                    if !d.noteAt.isEmpty { Text("Edited \(d.noteAt)" + (d.noteBy.isEmpty ? "" : " by \(d.noteBy)")).font(.caption2).foregroundColor(.secondary) }
                }
                if !d.photos.isEmpty {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(d.photos) { p in
                                VStack(spacing: 2) {
                                    if let ui = PhotoTools.image(fromDataURL: p.data) {
                                        Image(uiImage: ui).resizable().scaledToFill().frame(width: 96, height: 96).clipped().clipShape(RoundedRectangle(cornerRadius: 6))
                                            .onTapGesture { viewing = p }
                                    }
                                    Text(p.ts).font(.system(size: 9)).foregroundColor(.secondary)
                                    TextField("Add description", text: Binding(get: { m.form?.items[it.id]?.photos.first(where: { $0.id == p.id })?.desc ?? "" }, set: { m.setPhotoDesc(it.id, p.id, $0) }), axis: .vertical)
                                        .font(.system(size: 11)).lineLimit(1...4).textFieldStyle(.roundedBorder).frame(width: 96)
                                    Button("Remove", role: .destructive) { m.removePhoto(it.id, p.id) }.font(.caption2)
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    func answerButton(_ uid: String, _ label: String, _ cur: String, _ c: Color) -> some View {
        Button {
            m.edit { f in
                var d = f.items[uid] ?? ItemData()
                d.ans = d.ans == label ? "" : label
                d.ansAt = d.ans.isEmpty ? d.ansAt : stampS()
                f.items[uid] = d
            }
        } label: {
            Text(label).frame(minWidth: 62).padding(.vertical, 6)
        }
        .buttonStyle(.bordered).tint(cur == label ? c : .gray)
        .background(cur == label ? c.opacity(0.18) : Color.clear).clipShape(RoundedRectangle(cornerRadius: 8))
    }

    func changeLog(_ f: Form) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Change log").font(.headline)
            if f.log.isEmpty { Text("Nothing yet.").font(.footnote).foregroundColor(.secondary) }
            ForEach(Array(f.log.reversed().prefix(60)), id: \.id) { e in
                VStack(alignment: .leading, spacing: 1) {
                    Text((e.by.isEmpty ? "Unnamed" : e.by) + " · " + e.t).font(.footnote)
                    Text(e.d).font(.caption2).foregroundColor(.secondary)
                }
            }
        }.card()
    }
}

struct UpdateNotice: View {
    @EnvironmentObject var m: AppModel
    let diff: String
    @State private var pulse = false
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("The template has changed. Update this form?", systemImage: "exclamationmark.triangle.fill").font(.subheadline.bold())
            Text(diff + ". Your answers, notes, photos and the form detail you typed are kept.").font(.footnote)
            HStack {
                Button("Update this form") { m.applyTemplateUpdate() }.buttonStyle(.borderedProminent).tint(.orange)
                Button("Not now") { m.skipTemplateUpdate() }.buttonStyle(.bordered)
            }
        }
        .padding(12).background(Color.orange.opacity(pulse ? 0.45 : 0.18)).overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.orange, lineWidth: 2)).clipShape(RoundedRectangle(cornerRadius: 12))
        .onAppear { withAnimation(.easeInOut(duration: 0.9).repeatForever(autoreverses: true)) { pulse = true } }
    }
}

struct WeatherBox: View {
    @EnvironmentObject var m: AppModel
    let block: WxBlock
    var body: some View {
        let d = m.form?.wxData(block.uid) ?? WxData()
        VStack(alignment: .leading, spacing: 8) {
            Text(block.title.isEmpty ? "Weather" : block.title).font(.headline)
            HStack {
                Text("💧 Rain today:")
                TextField("0.00", text: Binding(get: { m.form?.wxData(block.uid).rain ?? "" }, set: { v in m.edit { $0.wxSetRain(block.uid, v) } })).textFieldStyle(.roundedBorder).frame(width: 80).keyboardType(.decimalPad)
                Text("inches")
            }
            Text("Weather updated " + (d.upd.isEmpty ? "never" : d.upd)).font(.caption).foregroundColor(.secondary)
            Button { Task { await m.fetchWeather(block.uid) } } label: { Text("📍 Get live weather for my location").frame(maxWidth: .infinity) }.buttonStyle(.bordered)
            if let s = m.wxMessage[block.uid], !s.isEmpty { Text(s).font(.caption).foregroundColor(.secondary) }
            ForEach(Array(d.wx.enumerated()), id: \.offset) { i, c in
                VStack(alignment: .leading, spacing: 4) {
                    Text(c.first ?? "").font(.subheadline.bold())
                    ForEach(Array(["Condition", "Temperature", "Wind", "Humidity"].enumerated()), id: \.offset) { j, lab in
                        HStack {
                            Text(lab).font(.caption).frame(width: 88, alignment: .leading)
                            TextField(lab, text: Binding(get: { let w = m.form?.wxData(block.uid).wx ?? []; return i < w.count && j + 1 < w[i].count ? w[i][j + 1] : "" }, set: { v in m.edit { $0.wxSetCell(block.uid, i, j + 1, v) } })).textFieldStyle(.roundedBorder)
                        }
                    }
                }
            }
        }.card()
    }
}

struct PhotoViewer: View {
    let photo: Photo
    @Environment(\.dismiss) var dismiss
    var body: some View {
        NavigationStack {
            ScrollView {
                if let ui = PhotoTools.image(fromDataURL: photo.data) { Image(uiImage: ui).resizable().scaledToFit() }
                Text(photo.ts + (photo.by.isEmpty ? "" : " · " + photo.by) + (photo.loc.isEmpty ? "" : " · " + photo.loc)).font(.footnote).padding()
            }.toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
        }
    }
}
extension Photo: Hashable { public func hash(into h: inout Hasher) { h.combine(id) } }
