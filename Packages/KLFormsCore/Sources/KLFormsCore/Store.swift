import Foundation

/// Forms and templates saved as JSON files (same JSON as Android's kl_index_v3 / kl_form_<id>).
public final class FormStore {
    public let dir: URL
    public private(set) var index: Index
    private static let enc: JSONEncoder = { let e = JSONEncoder(); return e }()

    public init(dir: URL) {
        self.dir = dir
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        if let d = try? Data(contentsOf: dir.appendingPathComponent("kl_index_v3.json")), let i = try? JSONDecoder().decode(Index.self, from: d) { index = i }
        else { index = Index() }
    }
    private func url(_ id: String) -> URL { dir.appendingPathComponent("kl_form_\(id).json") }
    public func saveIndex() { if let d = try? Self.enc.encode(index) { try? d.write(to: dir.appendingPathComponent("kl_index_v3.json"), options: .atomic) } }
    public func mutateIndex(_ f: (inout Index) -> Void) { f(&index); saveIndex() }

    public func load(_ id: String) -> Form? {
        guard let d = try? Data(contentsOf: url(id)) else { return nil }
        return try? JSONDecoder().decode(Form.self, from: d)
    }
    @discardableResult public func save(_ f: Form) -> Bool {
        guard let d = try? Self.enc.encode(f) else { return false }
        do { try d.write(to: url(f.id), options: .atomic) } catch { return false }
        index.meta[f.id] = metaOf(f)
        if !index.order.contains(f.id) { index.order.insert(f.id, at: 0) }
        saveIndex(); return true
    }
    public func delete(_ id: String) {
        try? FileManager.default.removeItem(at: url(id))
        index.order.removeAll { $0 == id }; index.meta[id] = nil
        if index.last == id { index.last = nil }
        saveIndex()
    }
    public func template(_ id: String) -> Template? { index.templates.first { $0.id == id } }
    public func saveTemplate(_ t: Template) {
        if let i = index.templates.firstIndex(where: { $0.id == t.id }) { index.templates[i] = t } else { index.templates.append(t) }
        saveIndex()
    }
    public func deleteTemplate(_ id: String) { index.templates.removeAll { $0.id == id && $0.id != "builtin-bv" }; saveIndex() }
    @discardableResult public func importTemplate(_ text: String) throws -> Template {
        var t = try TemplateIO.parse(try TemplateIO.decodeText(text))
        if index.templates.contains(where: { $0.name == t.name }) { t.name += " (imported)" }
        index.templates.append(t); saveIndex(); return t
    }
}
