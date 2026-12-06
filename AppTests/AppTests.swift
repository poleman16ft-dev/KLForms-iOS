import XCTest
import UIKit
@testable import KLForms
import KLFormsCore

final class AppTests: XCTestCase {
    func testPrefsRoundTrip() {
        let p = UserDefaultsPrefs()
        p.set("kl_test_key", "abc"); XCTAssertEqual(p.get("kl_test_key"), "abc")
        p.set("kl_test_key", nil); XCTAssertNil(p.get("kl_test_key"))
    }
    func testPhotoDataURLRoundTrip() {
        let r = UIGraphicsImageRenderer(size: CGSize(width: 40, height: 30))
        let img = r.image { c in UIColor.red.setFill(); c.fill(CGRect(x: 0, y: 0, width: 40, height: 30)) }
        let url = PhotoTools.dataURL(img)
        XCTAssertNotNil(url); XCTAssertTrue(url!.hasPrefix("data:image/jpeg;base64,"))
        XCTAssertNotNil(PhotoTools.image(fromDataURL: url!))
    }
    func testQRImageMakes() { XCTAssertNotNil(QRImage.make("klforms://c/KLT1:abc")) }
    func testPDFBuilds() {
        var f = newForm(Builtin.template())
        f.title = "Test report"
        let url = PDFBuilder.build(f, text: "x")
        XCTAssertNotNil(url)
        if let u = url { XCTAssertGreaterThan((try? Data(contentsOf: u).count) ?? 0, 500) }
    }
}
