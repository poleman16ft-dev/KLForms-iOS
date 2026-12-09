import SwiftUI
import UIKit
import AVFoundation
import CoreImage.CIFilterBuiltins
import CoreLocation
import PhotosUI
import KLFormsCore

// MARK: preferences (UserDefaults, same key names as Android)
final class UserDefaultsPrefs: PrefStore {
    let d = UserDefaults.standard
    func get(_ key: String) -> String? { d.string(forKey: key) }
    func set(_ key: String, _ value: String?) { if let v = value { d.set(v, forKey: key) } else { d.removeObject(forKey: key) } }
}

// MARK: Network client for the core package
struct URLSessionClient: HTTPClient {
    func send(_ r: HTTPRequest) async throws -> HTTPResponse {
        var req = URLRequest(url: URL(string: r.url)!)
        req.httpMethod = r.method
        req.httpBody = r.body
        for (k, v) in r.headers { req.setValue(v, forHTTPHeaderField: k) }
        let (d, resp) = try await URLSession.shared.data(for: req)
        return HTTPResponse(status: (resp as? HTTPURLResponse)?.statusCode ?? 0, data: d)
    }
}

// MARK: location
final class LocationFetcher: NSObject, CLLocationManagerDelegate {
    private let mgr = CLLocationManager()
    private var waiting: [CheckedContinuation<CLLocation?, Never>] = []
    override init() { super.init(); mgr.delegate = self; mgr.desiredAccuracy = kCLLocationAccuracyBest }

    func current(timeout: TimeInterval = 8) async -> CLLocation? {
        let st = mgr.authorizationStatus
        if st == .denied || st == .restricted { return nil }
        if st == .notDetermined { mgr.requestWhenInUseAuthorization() }
        return await withCheckedContinuation { cont in
            waiting.append(cont)
            mgr.requestLocation()
            DispatchQueue.main.asyncAfter(deadline: .now() + timeout) { [weak self] in self?.finish(self?.mgr.location) }
        }
    }
    private func finish(_ l: CLLocation?) { let w = waiting; waiting = []; w.forEach { $0.resume(returning: l) } }
    func locationManager(_ m: CLLocationManager, didUpdateLocations l: [CLLocation]) { finish(l.last) }
    func locationManager(_ m: CLLocationManager, didFailWithError e: Error) { finish(m.location) }
}

// MARK: photos: shrink to 1000 px, stamp the text and watermark, JPEG 70%
enum PhotoTools {
    static func shrink(_ img: UIImage, maxSide: CGFloat = 1000) -> UIImage {
        let w = img.size.width, h = img.size.height, m = max(w, h)
        let sc = min(1, maxSide / m)
        let size = CGSize(width: (w * sc).rounded(), height: (h * sc).rounded())
        let fmt = UIGraphicsImageRendererFormat(); fmt.scale = 1
        return UIGraphicsImageRenderer(size: size, format: fmt).image { _ in img.draw(in: CGRect(origin: .zero, size: size)) }
    }

    static func stamp(_ img: UIImage, lines: [String], cfg: StampConfig, wm: WatermarkConfig) -> UIImage {
        let size = img.size
        let fmt = UIGraphicsImageRendererFormat(); fmt.scale = 1
        return UIGraphicsImageRenderer(size: size, format: fmt).image { ctx in
            img.draw(in: CGRect(origin: .zero, size: size))
            if wm.on, !wm.data.isEmpty, let r = wm.data.range(of: ";base64,"), let d = Data(base64Encoded: String(wm.data[r.upperBound...])), let w = UIImage(data: d) {
                let iw = size.width * CGFloat(wm.size) / 100, ih = iw * w.size.height / max(w.size.width, 1), m = size.width * 0.02
                let x: CGFloat = wm.pos.contains("l") ? m : wm.pos.contains("r") ? size.width - iw - m : (size.width - iw) / 2
                let y: CGFloat = wm.pos.contains("t") ? m : wm.pos.contains("b") ? size.height - ih - m : (size.height - ih) / 2
                w.draw(in: CGRect(x: x, y: y, width: iw, height: ih), blendMode: .normal, alpha: CGFloat(wm.op) / 100)
            }
            guard cfg.on, !lines.isEmpty else { return }
            let factor: CGFloat = cfg.size == "S" ? 0.028 : cfg.size == "L" ? 0.048 : 0.038
            let fs = max(10, min(size.width, size.height) * factor)
            let font = UIFont.boldSystemFont(ofSize: fs)
            let shadow = NSShadow(); shadow.shadowColor = UIColor.black; shadow.shadowBlurRadius = 3; shadow.shadowOffset = CGSize(width: 1, height: 1)
            let right = cfg.pos.contains("r")
            let para = NSMutableParagraphStyle(); para.alignment = right ? .right : .left
            let attrs: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: UIColor.white, .shadow: shadow, .paragraphStyle: para]
            let lh = fs * 1.25, m = fs * 0.6
            let total = lh * CGFloat(lines.count)
            var y = cfg.pos.contains("t") ? m : size.height - m - total
            for l in lines {
                (l as NSString).draw(in: CGRect(x: m, y: y, width: size.width - 2 * m, height: lh), withAttributes: attrs)
                y += lh
            }
        }
    }

    static func dataURL(_ img: UIImage) -> String? {
        guard let d = img.jpegData(compressionQuality: 0.7) else { return nil }
        return "data:image/jpeg;base64," + d.base64EncodedString()
    }
    static func image(fromDataURL s: String) -> UIImage? {
        guard let r = s.range(of: ";base64,"), let d = Data(base64Encoded: String(s[r.upperBound...])) else { return nil }
        return UIImage(data: d)
    }
}

// MARK: camera
struct CameraPicker: UIViewControllerRepresentable {
    var onImage: (UIImage?) -> Void
    func makeUIViewController(context: Context) -> UIImagePickerController {
        let p = UIImagePickerController()
        p.sourceType = UIImagePickerController.isSourceTypeAvailable(.camera) ? .camera : .photoLibrary
        if p.sourceType == .camera { p.cameraCaptureMode = .photo; p.cameraDevice = .rear }
        p.delegate = context.coordinator
        return p
    }
    func updateUIViewController(_ vc: UIImagePickerController, context: Context) {}
    func makeCoordinator() -> Coord { Coord(onImage) }
    final class Coord: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let cb: (UIImage?) -> Void
        init(_ cb: @escaping (UIImage?) -> Void) { self.cb = cb }
        func imagePickerController(_ p: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            let img = info[.originalImage] as? UIImage
            p.dismiss(animated: true) { self.cb(img) }
        }
        func imagePickerControllerDidCancel(_ p: UIImagePickerController) { p.dismiss(animated: true) { self.cb(nil) } }
    }
}

// MARK: QR code image
enum QRImage {
    static func make(_ text: String, scale: CGFloat = 8) -> UIImage? {
        let f = CIFilter.qrCodeGenerator()
        f.message = Data(text.utf8); f.correctionLevel = "L"
        guard let out = f.outputImage?.transformed(by: CGAffineTransform(scaleX: scale, y: scale)) else { return nil }
        return UIImage(ciImage: out)
    }
}

// MARK: QR scanner
struct ScannerView: UIViewControllerRepresentable {
    var onCode: (String) -> Void
    func makeUIViewController(context: Context) -> ScannerVC { let v = ScannerVC(); v.onCode = onCode; return v }
    func updateUIViewController(_ vc: ScannerVC, context: Context) {}
}
final class ScannerVC: UIViewController, AVCaptureMetadataOutputObjectsDelegate {
    var onCode: ((String) -> Void)?
    private let session = AVCaptureSession()
    private var layer: AVCaptureVideoPreviewLayer?
    private var done = false
    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black
        guard let dev = AVCaptureDevice.default(for: .video), let input = try? AVCaptureDeviceInput(device: dev), session.canAddInput(input) else { return }
        session.addInput(input)
        let out = AVCaptureMetadataOutput()
        guard session.canAddOutput(out) else { return }
        session.addOutput(out)
        out.setMetadataObjectsDelegate(self, queue: .main)
        out.metadataObjectTypes = [.qr]
        let l = AVCaptureVideoPreviewLayer(session: session); l.videoGravity = .resizeAspectFill; view.layer.addSublayer(l); layer = l
        DispatchQueue.global(qos: .userInitiated).async { [session] in session.startRunning() }
    }
    override func viewDidLayoutSubviews() { super.viewDidLayoutSubviews(); layer?.frame = view.bounds }
    override func viewWillDisappear(_ animated: Bool) { super.viewWillDisappear(animated); if session.isRunning { session.stopRunning() } }
    func metadataOutput(_ o: AVCaptureMetadataOutput, didOutput objs: [AVMetadataObject], from c: AVCaptureConnection) {
        guard !done, let s = (objs.first as? AVMetadataMachineReadableCodeObject)?.stringValue else { return }
        done = true; session.stopRunning(); onCode?(s)
    }
}

// MARK: share sheet
struct ShareSheet: UIViewControllerRepresentable {
    var items: [Any]
    func makeUIViewController(context: Context) -> UIActivityViewController { UIActivityViewController(activityItems: items, applicationActivities: nil) }
    func updateUIViewController(_ vc: UIActivityViewController, context: Context) {}
}

// MARK: document picker (import a template file)
struct FilePicker: UIViewControllerRepresentable {
    var onText: (String) -> Void
    func makeUIViewController(context: Context) -> UIDocumentPickerViewController {
        let p = UIDocumentPickerViewController(forOpeningContentTypes: [.json, .plainText, .text], asCopy: true)
        p.delegate = context.coordinator
        return p
    }
    func updateUIViewController(_ vc: UIDocumentPickerViewController, context: Context) {}
    func makeCoordinator() -> Coord { Coord(onText) }
    final class Coord: NSObject, UIDocumentPickerDelegate {
        let cb: (String) -> Void
        init(_ cb: @escaping (String) -> Void) { self.cb = cb }
        func documentPicker(_ c: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
            if let u = urls.first, let s = try? String(contentsOf: u, encoding: .utf8) { cb(s) }
        }
    }
}

extension View {
    func card() -> some View {
        self.padding(14).background(Color(.secondarySystemBackground)).clipShape(RoundedRectangle(cornerRadius: 12))
    }
}

import KLFormsCore
/// SwiftUI also has a Form; in this app Form means the checklist form.
typealias Form = KLFormsCore.Form
