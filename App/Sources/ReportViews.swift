import SwiftUI
import UIKit
import KLFormsCore

struct ReportScreen: View {
    @EnvironmentObject var m: AppModel
    @State private var shareItems: [Any]?
    @State private var busy = false

    var body: some View {
        if let f = m.form {
            let st = Report.stats(f)
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Text(f.title).font(.title3.bold())
                    VStack(alignment: .leading, spacing: 6) {
                        statRow("Yes", st.yes, .green); statRow("No", st.no, .red)
                        if st.na > 0 { statRow("N/A", st.na, .gray) }
                        if st.skipped > 0 { statRow("Skipped", st.skipped, .gray) }
                        statRow("Unanswered", st.unanswered, .orange)
                        statRow("Notes", st.notes, .blue); statRow("Photos", st.photos, .blue)
                    }.card()
                    Button { UIPasteboard.general.string = reportText(f); m.toast("Report text copied") } label: { Label("Copy report text", systemImage: "doc.on.doc").frame(maxWidth: .infinity) }.buttonStyle(.bordered)
                    Button { shareItems = [reportText(f)] } label: { Label("Share report text", systemImage: "square.and.arrow.up").frame(maxWidth: .infinity) }.buttonStyle(.bordered)
                    Button { makePDF(f) } label: { Label(busy ? "Building PDF..." : "Create PDF", systemImage: "doc.richtext").frame(maxWidth: .infinity) }.buttonStyle(.borderedProminent).disabled(busy)
                    Text(reportText(f)).font(.system(size: 11, design: .monospaced)).textSelection(.enabled).card()
                }.padding(16)
            }
            .navigationTitle("Report").navigationBarTitleDisplayMode(.inline)
            .sheet(isPresented: Binding(get: { shareItems != nil }, set: { if !$0 { shareItems = nil } })) { ShareSheet(items: shareItems ?? []) }
        }
    }
    func statRow(_ l: String, _ n: Int, _ c: Color) -> some View {
        HStack { Circle().fill(c).frame(width: 10, height: 10); Text(l); Spacer(); Text("\(n)").bold() }
    }
    func folderURL(_ f: Form) -> String { m.prefs.get(Keys.pf(f.id)) ?? "" }
    func reportText(_ f: Form) -> String { Report.text(f, preparedBy: m.preparedBy, folderURL: folderURL(f)) }

    func makePDF(_ f: Form) {
        busy = true
        let text = reportText(f)
        let form = f
        Task.detached {
            let url = PDFBuilder.build(form, text: text)
            await MainActor.run { busy = false; if let url = url { shareItems = [url] } else { m.toast("Could not build the PDF") } }
        }
    }
}

enum PDFBuilder {
    static func build(_ f: Form, text: String) -> URL? {
        let page = CGRect(x: 0, y: 0, width: 612, height: 792), margin: CGFloat = 40
        let width = page.width - margin * 2
        let r = UIGraphicsPDFRenderer(bounds: page)
        var y = margin
        func attrs(_ size: CGFloat, bold: Bool = false, color: UIColor = .black) -> [NSAttributedString.Key: Any] {
            [.font: bold ? UIFont.boldSystemFont(ofSize: size) : UIFont.systemFont(ofSize: size), .foregroundColor: color]
        }
        let data = r.pdfData { ctx in
            func newPage() { ctx.beginPage(); y = margin }
            func draw(_ s: String, _ size: CGFloat = 10, bold: Bool = false, color: UIColor = .black, indent: CGFloat = 0) {
                let a = attrs(size, bold: bold, color: color)
                let rect = CGRect(x: margin + indent, y: 0, width: width - indent, height: .greatestFiniteMagnitude)
                let h = ceil((s as NSString).boundingRect(with: rect.size, options: [.usesLineFragmentOrigin], attributes: a, context: nil).height)
                if y + h > page.height - margin { newPage() }
                (s as NSString).draw(in: CGRect(x: margin + indent, y: y, width: width - indent, height: h), withAttributes: a)
                y += h + 3
            }
            func drawImage(_ img: UIImage) {
                let maxW: CGFloat = 220, maxH: CGFloat = 165
                let sc = min(maxW / img.size.width, maxH / img.size.height, 1)
                let w = img.size.width * sc, h = img.size.height * sc
                if y + h > page.height - margin { newPage() }
                img.draw(in: CGRect(x: margin + 14, y: y, width: w, height: h)); y += h + 6
            }
            newPage()
            draw(f.title, 18, bold: true)
            let st = Report.stats(f)
            draw("Summary: \(st.yes) Yes, \(st.no) No, \(st.unanswered) unanswered, \(st.notes) note(s), \(st.photos) photo(s)", 10, color: .darkGray)
            y += 6
            let nl = Report.notesList(f)
            if !nl.isEmpty {
                draw("Notes summary (\(nl.count))", 13, bold: true, color: UIColor(red: 0.12, green: 0.23, blue: 0.37, alpha: 1))
                if !Report.locVal(f).isEmpty { draw(Report.locVal(f), 10.5, bold: true, indent: 4) }
                for n in nl { draw("\u{2022}  " + n.note, 10, indent: 4) }
                y += 6
            }
            for (k, v) in Report.infoRows(f) where k != "Included references" { draw("\(k): \(v.isEmpty ? "-" : v)") }
            for b in wxAt(f.tpl, 0) { draw(Report.wxText(f, b), 9, color: .darkGray) }
            y += 6
            let hid = hiddenFor(f.tpl, f.items)
            for (sk, s) in numbered(f.tpl).enumerated() {
                y += 6; draw("\(s.n). \(s.title)", 13, bold: true, color: UIColor(red: 0.12, green: 0.23, blue: 0.37, alpha: 1))
                for it in s.items {
                    let d = f.items[it.id] ?? ItemData()
                    draw("\(it.num) \(it.t)", 10, bold: true)
                    if let by = hid[it.id] { draw("Skipped (because of the answer to \(by))", 9, color: .gray, indent: 14); continue }
                    if it.type == "yn" {
                        let c: UIColor = d.ans == "Yes" ? .systemGreen : d.ans == "No" ? .systemRed : .darkGray
                        draw("Answer: " + (d.ans.isEmpty ? "(unanswered)" : d.ans) + (d.ansAt.isEmpty ? "" : "  [\(d.ansAt)]"), 10, color: c, indent: 14)
                    } else if it.type == "text" {
                        draw("Response: " + (d.ans.isEmpty ? "(none)" : d.ans), 10, indent: 14)
                    }
                    if !d.note.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { draw("Note: " + d.note, 10, indent: 14) }
                    for p in d.photos { if let ui = PhotoTools.image(fromDataURL: p.data) { drawImage(ui); draw(p.ts + (p.by.isEmpty ? "" : " by " + p.by), 8, color: .gray, indent: 14); if !p.desc.isEmpty { draw(p.desc, 9, indent: 14) } } }
                }
                for b in wxAt(f.tpl, sk + 1) { draw(Report.wxText(f, b), 9, color: .darkGray) }
            }
            if !f.log.isEmpty {
                y += 10; draw("Change log", 13, bold: true)
                for e in f.log.reversed().prefix(300) { draw("\(e.t)  \(e.by.isEmpty ? "Unnamed" : e.by)  \(e.d)", 8, color: .darkGray) }
            }
        }
        let name = slug(f.title).isEmpty ? "report" : slug(f.title)
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(name + ".pdf")
        do { try data.write(to: url); return url } catch { return nil }
    }
}
