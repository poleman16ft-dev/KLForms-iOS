import SwiftUI
import KLFormsCore

struct TemplateEditorView: View {
    @EnvironmentObject var m: AppModel
    @Environment(\.dismiss) var dismiss
    @State private var t: Template
    let isNew: Bool
    @State private var confirmDiscard = false

    init(initial: Template, isNew: Bool) {
        let draft = isNew ? nil : nil as Template?
        _t = State(initialValue: draft ?? initial)
        self.isNew = isNew
    }

    var body: some View {
        SwiftUI.Form {
            Section("Template") {
                TextField("Template name", text: $t.name)
                TextField("Project", text: $t.project)
                TextField("Form title", text: $t.title)
            }
            Section("Form detail fields") {
                ForEach(Array(t.info.indices), id: \.self) { i in
                    HStack {
                        TextField("Field name", text: Binding(get: { i < t.info.count ? t.info[i].k : "" }, set: { if i < t.info.count { t.info[i].k = $0 } }))
                        Button { move(&t.info, i, -1) } label: { Image(systemName: "arrow.up") }.buttonStyle(.borderless).disabled(i == 0)
                        Button { move(&t.info, i, 1) } label: { Image(systemName: "arrow.down") }.buttonStyle(.borderless).disabled(i == t.info.count - 1)
                        Button(role: .destructive) { if i < t.info.count { t.info.remove(at: i) } } label: { Image(systemName: "trash") }.buttonStyle(.borderless)
                    }
                }
                Button("＋ Add field") { t.info.append(InfoField(k: "")) }
            }
            Section("Weather blocks") {
                ForEach(Array((t.wxp ?? []).indices), id: \.self) { i in
                    VStack(alignment: .leading) {
                        TextField("Title", text: Binding(get: { (t.wxp ?? [])[safe: i]?.title ?? "" }, set: { if t.wxp != nil, i < t.wxp!.count { t.wxp![i].title = $0 } }))
                        Picker("Placed", selection: Binding(get: { (t.wxp ?? [])[safe: i]?.at ?? 0 }, set: { if t.wxp != nil, i < t.wxp!.count { t.wxp![i].at = $0 } })) {
                            Text("Before section 1").tag(0)
                            ForEach(Array(t.sections.enumerated()), id: \.offset) { si, s in Text("After section \(si + 1)").tag(si + 1) }
                        }
                        Button("Remove", role: .destructive) { if t.wxp != nil, i < t.wxp!.count { t.wxp!.remove(at: i) } }.font(.footnote)
                    }
                }
                Button("＋ Add weather block") { var w = t.wxp ?? []; w.append(WxBlock(uid: newUid(), at: 0, title: "Weather")); t.wxp = w }
            }
            ForEach(Array(t.sections.indices), id: \.self) { si in sectionEditor(si) }
            Section { Button("＋ Add section") { t.sections.append(Section(title: "New section")) } }
        }
        .navigationTitle(isNew ? "New template" : "Edit template").navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) { Button("Cancel") { confirmDiscard = true } }
            ToolbarItem(placement: .confirmationAction) {
                Menu("Save") {
                    Button("Save") { commit(start: false) }
                    Button("Save & start a form") { commit(start: true) }
                }
            }
        }
        .alert("Discard changes?", isPresented: $confirmDiscard) {
            Button("Discard", role: .destructive) { dismiss() }
            Button("Keep editing", role: .cancel) {}
        }
    }

    func sectionEditor(_ si: Int) -> some View {
        Section {
            TextField("Section title", text: Binding(get: { si < t.sections.count ? t.sections[si].title : "" }, set: { if si < t.sections.count { t.sections[si].title = $0 } }))
            TextField("Sub-title (optional)", text: Binding(get: { si < t.sections.count ? t.sections[si].sub : "" }, set: { if si < t.sections.count { t.sections[si].sub = $0 } }))
            TextField("Warning (optional)", text: Binding(get: { si < t.sections.count ? t.sections[si].warn : "" }, set: { if si < t.sections.count { t.sections[si].warn = $0 } }))
            HStack {
                Button("Up") { move(&t.sections, si, -1) }.disabled(si == 0)
                Button("Down") { move(&t.sections, si, 1) }.disabled(si == t.sections.count - 1)
                Spacer()
                Button("Delete section", role: .destructive) { if si < t.sections.count { t.sections.remove(at: si) } }
            }.buttonStyle(.bordered).font(.footnote)
            ForEach(Array(t.sections[si].items.indices), id: \.self) { qi in questionEditor(si, qi) }
            Button("＋ Add question") { t.sections[si].items.append(Question(t: "")) }
        } header: { Text("Section \(si + 1)") }
    }

    func questionEditor(_ si: Int, _ qi: Int) -> some View {
        func q() -> Question? { si < t.sections.count && qi < t.sections[si].items.count ? t.sections[si].items[qi] : nil }
        func upd(_ f: (inout Question) -> Void) { if q() != nil { f(&t.sections[si].items[qi]) } }
        return VStack(alignment: .leading, spacing: 6) {
            Text("\(si + 1).\(qi + 1)").font(.caption.bold()).foregroundColor(.secondary)
            TextField("Question", text: Binding(get: { q()?.t ?? "" }, set: { v in upd { $0.t = v } }), axis: .vertical)
            Picker("Type", selection: Binding(get: { q()?.type ?? "yn" }, set: { v in upd { $0.type = v } })) {
                Text("Yes / No").tag("yn"); Text("Text").tag("text"); Text("Note only").tag("np")
            }.pickerStyle(.segmented)
            if q()?.type == "yn" {
                Toggle("Allow N/A", isOn: Binding(get: { q()?.na ?? false }, set: { v in upd { $0.na = v } }))
                Picker("If answered Yes, skip", selection: Binding(get: { skipKind(q()?.skip ?? .none) }, set: { v in upd { $0.skip = v == 0 ? .none : .count(max(1, skipCount($0.skip))) } })) {
                    Text("Nothing").tag(0); Text("Next questions").tag(1)
                }
                if skipKind(q()?.skip ?? .none) == 1 {
                    Stepper("Skip next \(skipCount(q()?.skip ?? .none)) question(s)", value: Binding(get: { max(1, skipCount(q()?.skip ?? .none)) }, set: { v in upd { $0.skip = .count(v) } }), in: 1...50)
                }
            }
            HStack {
                Button("Up") { move(&t.sections[si].items, qi, -1) }.disabled(qi == 0)
                Button("Down") { move(&t.sections[si].items, qi, 1) }.disabled(qi == t.sections[si].items.count - 1)
                Menu("Move to") {
                    ForEach(Array(t.sections.enumerated()), id: \.offset) { i, s in
                        if i != si { Button("Section \(i + 1)") { moveQ(si, qi, to: i) } }
                    }
                }
                Spacer()
                Button("Delete", role: .destructive) { if q() != nil { t.sections[si].items.remove(at: qi) } }
            }.buttonStyle(.bordered).font(.footnote)
        }.padding(.vertical, 4)
    }

    func skipKind(_ s: SkipSpec) -> Int { if case .none = s { return 0 }; return 1 }
    func skipCount(_ s: SkipSpec) -> Int { if case .count(let n) = s { return n }; return 1 }
    func move<T>(_ a: inout [T], _ i: Int, _ d: Int) { let j = i + d; guard a.indices.contains(i), a.indices.contains(j) else { return }; a.swapAt(i, j) }
    func moveQ(_ si: Int, _ qi: Int, to: Int) {
        guard t.sections.indices.contains(si), t.sections[si].items.indices.contains(qi), t.sections.indices.contains(to) else { return }
        let q = t.sections[si].items.remove(at: qi); t.sections[to].items.append(q)
    }

    func commit(start: Bool) {
        var x = t
        x.name = x.name.trimmingCharacters(in: .whitespaces)
        if x.name.isEmpty { m.toast("Give the template a name"); return }
        if x.title.trimmingCharacters(in: .whitespaces).isEmpty { x.title = x.name }
        x.sections = x.sections.map { var s = $0; s.items = s.items.filter { !$0.t.trimmingCharacters(in: .whitespaces).isEmpty }; return s }
        skipFix(&x)
        m.saveTemplate(x)
        dismiss()
        if start { m.useTemplate(x.id) }
    }
}

extension Array { subscript(safe i: Int) -> Element? { indices.contains(i) ? self[i] : nil } }
