import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

public struct HTTPRequest { public var method: String; public var url: String; public var headers: [String: String]; public var body: Data?
    public init(method: String, url: String, headers: [String: String] = [:], body: Data? = nil) { self.method = method; self.url = url; self.headers = headers; self.body = body } }
public struct HTTPResponse { public var status: Int; public var data: Data
    public init(status: Int, data: Data) { self.status = status; self.data = data } }
public protocol HTTPClient { func send(_ r: HTTPRequest) async throws -> HTTPResponse }

public struct DriveError: Error, LocalizedError {
    public var status: Int; public var message: String
    public var errorDescription: String? { message }
}

/// Your own Google Drive: the "KL Forms" folder, one link-shared photos folder per report (Android v4.12/4.17 logic).
public final class DriveClient {
    public static let files = "https://www.googleapis.com/drive/v3/files"
    public static let upload = "https://www.googleapis.com/upload/drive/v3/files"
    let http: HTTPClient; let token: () async throws -> String; let prefs: PrefStore
    private var photoChain: Task<Void, Never>?

    public init(http: HTTPClient, prefs: PrefStore, token: @escaping () async throws -> String) { self.http = http; self.prefs = prefs; self.token = token }

    func call(_ method: String, _ url: String, json: Any? = nil) async throws -> [String: Any] {
        var h = ["Authorization": "Bearer " + (try await token())]
        var body: Data?
        if let j = json { body = try JSONSerialization.data(withJSONObject: j); h["Content-Type"] = "application/json" }
        let r = try await http.send(HTTPRequest(method: method, url: url, headers: h, body: body))
        guard (200..<300).contains(r.status) else { throw DriveError(status: r.status, message: "Google Drive said \(r.status)") }
        return (try? JSONSerialization.jsonObject(with: r.data) as? [String: Any]) ?? [:]
    }

    public func rootFolder() async throws -> String {
        if let id = prefs.get(Keys.gfolder), !id.isEmpty { return id }
        let q = "name='KL Forms' and mimeType='application/vnd.google-apps.folder' and trashed=false".addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed)!
        let found = try await call("GET", "\(Self.files)?q=\(q)&fields=files(id)")
        if let a = found["files"] as? [[String: Any]], let id = a.first?["id"] as? String { prefs.set(Keys.gfolder, id); return id }
        let made = try await call("POST", "\(Self.files)?fields=id", json: ["name": "KL Forms", "mimeType": "application/vnd.google-apps.folder"])
        let id = made["id"] as? String ?? ""
        prefs.set(Keys.gfolder, id); return id
    }

    public func photoMap(_ fid: String) -> [String: String] {
        guard let s = prefs.get(Keys.pf(fid)), let o = try? JSONSerialization.jsonObject(with: Data(s.utf8)) as? [String: String] else { return [:] }
        return o
    }
    func saveMap(_ fid: String, _ m: [String: String]) {
        prefs.set(Keys.pf(fid), String(data: (try? JSONSerialization.data(withJSONObject: m, options: [.sortedKeys])) ?? Data("{}".utf8), encoding: .utf8))
    }
    public func folderId(_ fid: String) -> String { prefs.get(Keys.pfold(fid)) ?? "" }
    public func folderURL(_ fid: String) -> String { let i = folderId(fid); return i.isEmpty ? "" : "https://drive.google.com/drive/folders/\(i)?usp=sharing" }
    public static func fileURL(_ id: String) -> String { "https://drive.google.com/file/d/\(id)/view?usp=sharing" }

    func ensureFolder(_ f: Form, fresh: Bool) async throws -> String {
        let cur = fresh ? "" : folderId(f.id)
        if !cur.isEmpty { return cur }
        let root = try await rootFolder()
        let r = try await call("POST", "\(Self.files)?fields=id", json: ["name": "KL Forms - \(f.title.isEmpty ? "report" : f.title) - photos", "mimeType": "application/vnd.google-apps.folder", "parents": [root]])
        let id = r["id"] as? String ?? ""
        _ = try await call("POST", "\(Self.files)/\(id)/permissions?fields=id", json: ["type": "anyone", "role": "reader"])
        prefs.set(Keys.pfold(f.id), id); prefs.set(Keys.pf(f.id), "{}")
        return id
    }

    static func jpegBytes(_ dataURL: String) throws -> Data {
        guard let r = dataURL.range(of: ";base64,"), let d = Data(base64Encoded: String(dataURL[r.upperBound...])) else { throw DriveError(status: 0, message: "Bad photo data") }
        return d
    }

    func uploadOne(folder: String, name: String, jpeg: Data) async throws -> String {
        let b = "klb" + rnd()
        let meta = String(data: try JSONSerialization.data(withJSONObject: ["name": name, "mimeType": "image/jpeg", "parents": [folder]]), encoding: .utf8)!
        var body = Data("--\(b)\r\nContent-Type: application/json; charset=UTF-8\r\n\r\n\(meta)\r\n--\(b)\r\nContent-Type: image/jpeg\r\n\r\n".utf8)
        body.append(jpeg); body.append(Data("\r\n--\(b)--".utf8))
        let r = try await http.send(HTTPRequest(method: "POST", url: "\(Self.upload)?uploadType=multipart&fields=id",
            headers: ["Authorization": "Bearer " + (try await token()), "Content-Type": "multipart/related; boundary=\(b)"], body: body))
        guard (200..<300).contains(r.status) else { throw DriveError(status: r.status, message: "Google Drive said \(r.status)") }
        return ((try? JSONSerialization.jsonObject(with: r.data) as? [String: Any])?["id"] as? String) ?? ""
    }

    public struct SyncResult: Equatable { public var total: Int; public var up: Int; public var folder: String }

    /// Photos of questions that are not skipped, in form order (Android pfList).
    public static func photoList(_ f: Form) -> [(num: String, i: Int, p: Photo)] {
        let hid = hiddenFor(f.tpl, f.items)
        var out: [(String, Int, Photo)] = []
        for s in numbered(f.tpl) { for it in s.items where hid[it.id] == nil {
            for (i, p) in (f.items[it.id]?.photos ?? []).enumerated() { out.append((it.num, i + 1, p)) } } }
        return out
    }

    /// Upload every photo not already in Drive. Runs one at a time (queued) so the background upload and Generate Report do not clash.
    public func sync(_ f: Form, progress: ((Int, Int) -> Void)? = nil) async throws -> SyncResult {
        let list = Self.photoList(f)
        if list.isEmpty { return SyncResult(total: 0, up: 0, folder: "") }
        let prev = photoChain
        let task = Task<SyncResult, Error> {
            await prev?.value
            var tried = false, up = 0
            while true {
                do {
                    let folder = try await self.ensureFolder(f, fresh: tried)
                    var map = self.photoMap(f.id)
                    let todo = list.filter { map[$0.p.id] == nil }
                    var n = 0
                    for x in todo {
                        progress?(n, todo.count)
                        let ts = x.p.ts.replacingOccurrences(of: "[^0-9A-Za-z]+", with: "-", options: .regularExpression).trimmingCharacters(in: CharacterSet(charactersIn: "-"))
                        let name = "Item \(x.num) - photo \(x.i)" + (ts.isEmpty ? "" : " - \(ts)") + ".jpg"
                        let id = try await self.uploadOne(folder: folder, name: name, jpeg: try Self.jpegBytes(x.p.data))
                        map[x.p.id] = id; up += 1; n += 1
                        self.saveMap(f.id, map)
                    }
                    progress?(todo.count, todo.count)
                    return SyncResult(total: list.count, up: up, folder: folder)
                } catch let e as DriveError where e.status == 404 && !tried { tried = true; up = 0 }
            }
        }
        photoChain = Task { _ = try? await task.value }
        return try await task.value
    }

    public func forget(_ fid: String) { prefs.set(Keys.pf(fid), nil); prefs.set(Keys.pfold(fid), nil) }

    /// Move the report's photo folder to the Drive trash (restorable for 30 days).
    public func trashFolder(_ fid: String) async throws {
        let id = folderId(fid)
        if id.isEmpty { return }
        do { _ = try await call("PATCH", "\(Self.files)/\(id)", json: ["trashed": true]) }
        catch let e as DriveError where e.status == 404 { }
        forget(fid)
    }
}
