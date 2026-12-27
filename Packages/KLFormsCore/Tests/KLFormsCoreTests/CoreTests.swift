import XCTest
@testable import KLFormsCore

final class CoreTests: XCTestCase {
    func sample() -> Template {
        Template(id: "t1", name: "Sample", project: "P", title: "Sample", weather: true,
                 info: [InfoField(k: "Location", v: "Yard"), InfoField(k: "Form date")],
                 sections: [Section(title: "A", items: [Question(uid: "a", t: "One?"), Question(uid: "b", t: "Two?"), Question(uid: "c", t: "Three?"), Question(uid: "d", t: "Four?", type: "text")]),
                            Section(title: "B", items: [Question(uid: "e", t: "Five?", type: "np"), Question(uid: "f", t: "Six?", na: true)])])
    }

    // MARK: skip rules
    func testSkipCountRangeAndOtherSection() {
        var t = sample()
        XCTAssertEqual(skipUids(t, 0, 0, .count(2)), ["b", "c"])
        XCTAssertEqual(skipUids(t, 0, 0, .text("1.3")), ["c"])
        XCTAssertEqual(skipUids(t, 0, 0, .text("1.2-1.4")), ["b", "c", "d"])
        XCTAssertEqual(skipUids(t, 0, 0, .text("1.3, 2.2")), ["c", "f"])
        XCTAssertEqual(skipUids(t, 0, 0, .text("1.4-2.2")), ["d", "e", "f"])
        t.sections[0].items[0].skipU = ["f", "zzz", "a"]
        XCTAssertEqual(skipUids(t, 0, 0, .none), ["f"])
    }
    func testHiddenOnNoAndNA() {
        var t = sample(); t.sections[0].items[0].skip = .count(2)
        var f = newForm(t)
        XCTAssertTrue(hiddenFor(f.tpl, f.items).isEmpty)
        f.items["a"]!.ans = "No"
        XCTAssertEqual(hiddenFor(f.tpl, f.items), ["b": "1.1", "c": "1.1"])
        f.items["a"]!.ans = "N/A"
        XCTAssertEqual(hiddenFor(f.tpl, f.items).count, 2)
        f.items["a"]!.ans = "Yes"
        XCTAssertTrue(hiddenFor(f.tpl, f.items).isEmpty)
    }
    func testSkipFollowsQuestionAfterMoves() {
        var t = sample()
        t.sections[0].items[1].skip = .text("1.3")     // q b skips c
        skipFix(&t)
        XCTAssertEqual(t.sections[0].items[1].skipU, ["c"])
        // move c to the end of section A, add a new question first
        let c = t.sections[0].items.remove(at: 2)
        t.sections[0].items.append(c)
        t.sections[0].items.insert(Question(uid: "n", t: "New"), at: 0)
        skipFix(&t)
        // b is now 1.3, c is 1.5 -> the skip box must say 1.5
        XCTAssertEqual(t.sections[0].items[2].uid, "b")
        XCTAssertEqual(t.sections[0].items[2].skip, .text("1.5"))
        // delete c: skip is cleared
        t.sections[0].items.removeAll { $0.uid == "c" }
        skipFix(&t)
        XCTAssertTrue(t.sections[0].items.first { $0.uid == "b" }!.skip.isNone)
    }
    func testCleanSkipAndNote() {
        XCTAssertEqual(cleanSkip("3"), .count(3)); XCTAssertEqual(cleanSkip("99"), .count(50)); XCTAssertEqual(cleanSkip("0"), .none)
        XCTAssertEqual(cleanSkip("abc 1.2"), .text("1.2")); XCTAssertEqual(cleanSkip(""), .none)
        XCTAssertEqual(skipNote(.count(2), "No"), "The next 2 questions are skipped because this is No")
        XCTAssertEqual(skipNote(.count(1), "N/A"), "The next 1 question is skipped because this is N/A")
        XCTAssertEqual(skipNote(.text("1.4 - 1.6"), "No"), "Question(s) 1.4-1.6 skipped because this is No")
    }
    func testSkipSpecJsonEitherType() throws {
        let q = try JSONDecoder().decode(Question.self, from: Data(#"{"uid":"x","t":"T","type":"yn","skip":2,"na":1}"#.utf8))
        XCTAssertEqual(q.skip, .count(2)); XCTAssertTrue(q.na)
        let q2 = try JSONDecoder().decode(Question.self, from: Data(#"{"uid":"x","t":"T","skip":"1.4-1.6"}"#.utf8))
        XCTAssertEqual(q2.skip, .text("1.4-1.6")); XCTAssertEqual(q2.type, "yn")
    }

    // MARK: progress and report
    func testProgressAndStats() {
        var f = newForm(sample())
        f.items["a"]!.ans = "Yes"; f.items["b"]!.ans = "No"; f.items["d"]!.ans = "text"
        f.items["e"]!.note = "note only"; f.items["f"]!.ans = "N/A"
        f.items["a"]!.photos = [Photo(data: "data:image/jpeg;base64,AA==")]
        XCTAssertEqual(progressOf(f), Progress(done: 5, total: 6))
        let st = Report.stats(f)
        XCTAssertEqual(st.yes, 1); XCTAssertEqual(st.no, 1); XCTAssertEqual(st.na, 1); XCTAssertEqual(st.unanswered, 1)
        XCTAssertEqual(st.notes, 1); XCTAssertEqual(st.photos, 1)
    }
    func testSkippedNotCounted() {
        var t = sample(); t.sections[0].items[0].skip = .count(2)
        var f = newForm(t); f.items["a"]!.ans = "No"
        XCTAssertEqual(progressOf(f).total, 4)
        XCTAssertEqual(Report.stats(f).skipped, 2)
    }
    func testNotesSummary() {
        var f = newForm(sample())
        f.items["a"]!.note = "Cracked lead"
        f.info[0] = "PV Array"
        let r = Report.text(f)
        XCTAssertTrue(r.contains("NOTES SUMMARY (1)\nPV Array\n- Cracked lead"))
        f.items["a"]!.note = ""
        XCTAssertFalse(Report.text(f).contains("NOTES SUMMARY"))
    }

    func testTextReport() {
        var f = newForm(sample())
        f.items["a"]!.ans = "Yes"; f.items["a"]!.ansAt = "2026-12-06 10:00:00"; f.items["a"]!.ansBy = "Lou"
        f.items["a"]!.note = "ok"
        let r = Report.text(f, preparedBy: "Lou", now: "2026-12-06 10:05")
        XCTAssertTrue(r.hasPrefix("SAMPLE\nGenerated 2026-12-06 10:05 (app v4.20.1)\nPrepared by Lou\nSummary: 1 Yes, 0 No, 4 unanswered, 1 note(s), 0 photo(s)"))
        XCTAssertTrue(r.contains("1.1 One?\n   Answer: Yes [2026-12-06 10:00:00 by Lou]\n   Note: ok"))
        XCTAssertTrue(r.contains("1.4 Four?\n   Response: (none)"))
        XCTAssertTrue(r.contains("Location: Yard"))
        XCTAssertTrue(r.contains("Weather (rain  in): Now  , wind , humidity \n"))
    }

    // MARK: template codes
    func testDeflateRoundTrip() throws {
        let samples = ["", "a", "abcabcabcabcabcabc", String(repeating: "KL Forms template ", count: 400), (0..<3000).map { _ in String(UnicodeScalar(UInt8.random(in: 32..<126))) }.joined()]
        for s in samples {
            let u = Array(s.utf8)
            XCTAssertEqual(try Deflate.inflate(Deflate.deflate(u)), u)
        }
    }
    func testInflateZlibDynamicStream() throws {
        // made by zlib level 9 (dynamic Huffman); the decoded text is "KL Forms template, Yes/No question? " x60 + 500 random letters
        let b64 = "7c87EhgpDATQq3CArfIRNtvELucbwiB+EoiPhgFO77mD04kU9Kvq1s9f6j/ueSiBXEkL/KP+h/HjN6t2w5DI5V/18zOf+cxnPvOZz3zmL8wontmEK+LzMGvvT0zK2T6rn8Rq4cLcwvTWWGjK+oMrbR1PCe65xHbf9oHSMniaz87a9BQbLhXz6LE/DJo3mQv3znJagOc8cI2LzvSGsAmFHdVYV55So6G93/NuBmfE4sxbbz6yVJ0X5zQctrCBKPk+6rvWSYqP4TfCzJpS8GYhhT4XmvvEw4VGIhfT5KGXVJeB6jO9fmdd3ZlJYGBdYALM5gx7ePPbFI3ZLduDJgNVeS+6p4etzdEEyqQbFhh0MPo0rVy47JiIHcXZ8twebtFq0fC9s57Kyh03VWPj9iBmJpeOKHTn/dL4VFrBhn0OODY5tftKS8ay0/ij7rrXzOMqwW5tQjFlVZR711z30+8y0hhHRMkkK7n3gbrd3D1RO6QCUFNvH8/l62SujL3nPw=="
        let out = String(decoding: try Deflate.inflate([UInt8](Data(base64Encoded: b64)!)), as: UTF8.self)
        XCTAssertEqual(out.count, 2660)
        XCTAssertTrue(out.hasPrefix(String(repeating: "KL Forms template, Yes/No question? ", count: 60)))
    }
    func testTemplateCodeRoundTripAndQr() throws {
        let t = Builtin.template()
        let c = TemplateIO.code(t)
        XCTAssertTrue(c.hasPrefix("KLT1:"))
        let wrapped = TemplateIO.qrWrap(c)
        XCTAssertTrue(wrapped.hasPrefix("klforms://c/KLT1:"))
        XCTAssertFalse(wrapped.contains("+")); XCTAssertFalse(wrapped.contains("="))
        XCTAssertLessThan(wrapped.count, 2900)
        XCTAssertEqual(TemplateIO.qrUnwrap(wrapped), c)
        let back = try TemplateIO.parse(try TemplateIO.decodeText(TemplateIO.qrUnwrap(wrapped)))
        XCTAssertEqual(back.name, t.name)
        XCTAssertEqual(back.sections.map { $0.items.map { $0.t } }, t.sections.map { $0.items.map { $0.t } })
        XCTAssertEqual(back.info.count, t.info.count)
    }
    func testImportKeepsSkipNaTypeAndWeather() throws {
        var t = sample(); t.sections[0].items[0].skip = .text("1.3"); t.sections[1].items[1].na = true
        t.wxp = [WxBlock(uid: "wx", at: 0, title: "Morning"), WxBlock(uid: "w2", at: 1, title: "Afternoon")]
        let back = try TemplateIO.parse(TemplateIO.exportJson(t))
        XCTAssertEqual(back.sections[0].items[0].skip, .text("1.3"))
        XCTAssertTrue(back.sections[1].items[1].na)
        XCTAssertEqual(back.sections[1].items[0].type, "np")
        XCTAssertEqual(back.wxp?.map { $0.title }, ["Morning", "Afternoon"]); XCTAssertEqual(back.wxp?.map { $0.at }, [0, 1])
        XCTAssertThrowsError(try TemplateIO.parse("nope"))
        XCTAssertThrowsError(try TemplateIO.parse(#"{"sections":[{"title":"x","items":[]}]}"#))
    }
    func testPasteText() throws {
        let t = try TemplateIO.parseTextForm("My Checklist\nSafety\n1. Is it safe?\n2. Is JHA done?\nWork\n3. Work started?")
        XCTAssertEqual(t.name, "My Checklist"); XCTAssertEqual(t.sections.map { $0.title }, ["Safety", "Work"])
        XCTAssertEqual(t.sections.map { $0.items.count }, [2, 1])
        XCTAssertThrowsError(try TemplateIO.parseTextForm(""))
        let one = try TemplateIO.parseTextForm("Plain\n- a\n- b")
        XCTAssertEqual(one.sections[0].title, "Plain")
        XCTAssertEqual(try TemplateIO.parseTextForm("Plain\n- a", existing: [one]).name, "Plain (pasted)")
    }

    // MARK: change log
    func testTrackAnswersNotesPhotos() {
        var f = newForm(sample()); var st = Track.State(f)
        f.items["a"]!.ans = "Yes"
        Track.apply(&f, &st, me: "Lou")
        XCTAssertEqual(f.log.last?.d, "Item 1.1 answered Yes")
        XCTAssertEqual(f.items["a"]!.ansBy, "Lou"); XCTAssertFalse(f.items["a"]!.ansAt.isEmpty)
        let n = f.log.count
        f.items["a"]!.ans = "No"                       // within 90 s by the same person: log line is updated, not added
        Track.apply(&f, &st, me: "Lou")
        XCTAssertEqual(f.log.count, n); XCTAssertEqual(f.log.last?.d, "Item 1.1 answered No")
        f.items["a"]!.photos = [Photo(id: "p1", data: "x")]
        Track.apply(&f, &st, me: "Lou")
        XCTAssertEqual(f.log.last?.d, "Photo added to item 1.1")
        f.items["a"]!.photos = []
        Track.apply(&f, &st, me: "Lou")
        XCTAssertEqual(f.log.last?.d, "Photo removed from item 1.1")
        f.title = "New title"; f.info[0] = "Barn"
        Track.apply(&f, &st, me: "Lou")
        XCTAssertTrue(f.log.contains { $0.d == "Title changed to \"New title\"" }); XCTAssertTrue(f.log.contains { $0.d == "Info \"Location\" set to \"Barn\"" })
        f.items["d"]!.ans = "typed"
        Track.apply(&f, &st, me: "Lou")
        XCTAssertEqual(f.log.last?.d, "Item 1.4 response edited")
    }

    // MARK: template update
    func testTemplateUpdatePendingApplyKeepsAnswers() {
        let lib = sample()
        var f = newForm(lib)
        XCTAssertNil(TplUpdate.pending(f, library: [lib]))
        f.items["a"]!.ans = "Yes"; f.items["a"]!.note = "keep me"; f.info[0] = "Typed"; f.title = "My title"
        var nt = lib; nt.sections[0].items.append(Question(uid: "z", t: "Added?")); nt.sections[0].items[1].t = "Two changed?"
        let p = TplUpdate.pending(f, library: [nt])
        XCTAssertNotNil(p)
        XCTAssertEqual(TplUpdate.diff(f, nt), "1 question added, 1 reworded")
        TplUpdate.apply(&f, nt)
        XCTAssertEqual(f.items["a"]!.ans, "Yes"); XCTAssertEqual(f.items["a"]!.note, "keep me")
        XCTAssertEqual(f.info[0], "Typed"); XCTAssertEqual(f.title, "My title")
        XCTAssertNotNil(f.items["z"]); XCTAssertNil(TplUpdate.pending(f, library: [nt]))
        f.tplSkip = TplUpdate.sig(nt) // "Not now"
        nt.sections[0].items[0].t = "Changed again"
        XCTAssertNotNil(TplUpdate.pending(f, library: [nt]))
    }
    func testForcePolicy() {
        XCTAssertTrue(TplUpdate.canForce(shared: false, sheetMode: false, primary: false, policy: "creator"))
        XCTAssertFalse(TplUpdate.canForce(shared: true, sheetMode: true, primary: false, policy: "creator"))
        XCTAssertTrue(TplUpdate.canForce(shared: true, sheetMode: true, primary: true, policy: "creator"))
        XCTAssertTrue(TplUpdate.canForce(shared: true, sheetMode: true, primary: false, policy: "anyone"))
    }

    // MARK: weather, stamp, prefs, changelog, JSON compatibility
    func testWeatherParse() throws {
        let j = #"{"current":{"time":"2026-12-06T15:00","temperature_2m":61.6,"relative_humidity_2m":33,"wind_speed_10m":4.2,"weather_code":2},"hourly":{"time":["2026-12-06T13:00","2026-12-06T14:00","2026-12-06T15:00","2026-12-06T16:00"],"precipitation":[0.1,0.05,0.2,0.9]}}"#
        let r = try Weather.parse(Data(j.utf8), now: Date(timeIntervalSince1970: 1_796_000_000))
        XCTAssertEqual(r.rain, "0.35"); XCTAssertEqual(r.cells[0].dropFirst().map { $0 }, ["Partly cloudy", "62°F", "4mph", "33%"])
        XCTAssertTrue(r.cells[0][0].hasPrefix("Now "))
    }
    func testWeatherBlocksSetAll() {
        var t = sample(); t.wxp = [WxBlock(uid: "wx", at: 0), WxBlock(uid: "w2", at: 2, title: "PM")]
        var f = newForm(t)
        f.wxSetAll("w2", rain: "0.10", upd: "now", wx: [["Now", "Clear", "70°F", "3mph", "20%"]])
        f.wxSetAll("wx", rain: "0.00", upd: "x", wx: [["Now", "Fog", "40°F", "1mph", "90%"]])
        XCTAssertEqual(f.wxData("w2").rain, "0.10"); XCTAssertEqual(f.rain, "0.00")
        XCTAssertEqual(wxAt(f.tpl, 2).map { $0.title }, ["PM"])
    }
    func testStampLines() {
        Clock.timeZone = TimeZone(identifier: "America/Chicago")!
        var f = newForm(Builtin.template()); f.info[1] = "2026-12-03"
        var c = StampConfig(); c.by = true; c.custom = "Line A\n\nLine B"
        let d = Date(timeIntervalSince1970: 1_796_345_000)
        let L = Stamp.lines(c, d, fix: (33.9137, -98.4934), form: f, by: "Lou")
        XCTAssertTrue(L[0].hasPrefix("Dec 3, 2026 "), L[0])
        XCTAssertEqual(L[1], "33.9137000N 98.4934000W"); XCTAssertEqual(L[2], "Sequoia I"); XCTAssertEqual(L[3], "PV Array")
        XCTAssertEqual(Array(L.suffix(3)), ["Lou", "Line A", "Line B"])
        XCTAssertEqual(Stamp.formDay("12/3/26"), "Dec 3, 2026")
    }
    func testPrefsKeysAndConfigs() {
        let p = MemoryPrefs()
        XCTAssertEqual(StampConfig.load(p), StampConfig())
        var c = StampConfig(); c.on = false; c.size = "L"; c.save(p)
        XCTAssertEqual(StampConfig.load(p).size, "L"); XCTAssertTrue(p.get("kl_stamp")!.contains("\"dsrc\":\"now\""))
        let q = MemoryPrefs(); q.set("kl_stamp", "{\"dsrc\":\"form\",\"size\":\"S\"}")
        XCTAssertEqual(StampConfig.load(q).dsrc, "now"); XCTAssertEqual(StampConfig.load(q).size, "S")
        var f2 = StampConfig.load(q); f2.dsrc = "form"; f2.save(q); XCTAssertEqual(StampConfig.load(q).dsrc, "form")
        var w = WatermarkConfig(); w.op = 70; w.save(p); XCTAssertEqual(WatermarkConfig.load(p).op, 70)
        XCTAssertEqual(Keys.pf("f1"), "kl_pf_f1"); XCTAssertEqual(Keys.gss("f1"), "kl_gss_f1")
        XCTAssertEqual(Report.preparedBy(name: "Lou", role: "", company: "KL", email: "", phone: ""), "Lou · KL")
    }
    func testChangelog() {
        let e = Changelog.parse("# Changelog\n\n## v4.19.0 — 2026-12-03 20:20 CT\n- QR code button\n- Second line\n\n## v4.18.0 — 2026-12-03 19:00 CT\n- Skips follow\n")
        XCTAssertEqual(e.count, 2); XCTAssertEqual(e[0].v, "v4.19.0"); XCTAssertEqual(e[0].t, "2026-12-03 20:20 CT"); XCTAssertEqual(e[0].notes.count, 2)
    }
    func testAndroidFormJsonDecodesAndRoundTrips() throws {
        let json = #"{"id":"fabc","tplId":"builtin-bv","tpl":{"id":"builtin-bv","name":"X","project":"P","title":"X","weather":true,"info":[{"k":"Location","v":"PV"}],"sections":[{"title":"S","sub":"","warn":"","items":[{"uid":"1.1","t":"Q?","type":"yn","skip":0},{"uid":"1.2","t":"Q2?","type":"yn","skip":"1.3","skipU":["1.3"]},{"uid":"1.3","t":"Q3","type":"text","na":false}]}]},"title":"T","project":"P","info":["PV"],"extra":[{"k":"a","v":"b"}],"rain":"0.1","wxUpd":"","wx":[["Now","Clear","1","2","3"]],"items":{"1.1":{"ans":"Yes","ansAt":"2026-12-01 10:00:00","note":"n","photos":[{"id":"p1","data":"data:image/jpeg;base64,AA==","w":10,"h":5,"ts":"t","by":"b","loc":"l"}]}},"openNote":{"1.1":true},"created":"c","updated":"u","log":[{"id":"l1","t":"x","ms":1,"by":"b","k":"title","d":"d"}],"mt":{"title":5},"dph":{}, "unknownFutureKey": 1}"#
        let f = try JSONDecoder().decode(Form.self, from: Data(json.utf8))
        XCTAssertEqual(f.items["1.1"]!.ans, "Yes"); XCTAssertEqual(f.items["1.2"]!.ans, ""); XCTAssertEqual(f.items["1.1"]!.photos[0].w, 10)
        XCTAssertEqual(f.tpl.sections[0].items[1].skip, .text("1.3")); XCTAssertEqual(f.mt["title"], 5)
        let back = try JSONDecoder().decode(Form.self, from: JSONEncoder().encode(f))
        XCTAssertEqual(back, f)
    }

    // MARK: store
    func testStoreSaveLoadDeleteImport() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("klstore-" + rnd())
        let s = FormStore(dir: dir)
        XCTAssertEqual(s.index.templates.map { $0.id }, ["builtin-bv"])
        var f = newForm(Builtin.template()); f.items["1.1"]!.ans = "Yes"
        XCTAssertTrue(s.save(f))
        let s2 = FormStore(dir: dir)
        XCTAssertEqual(s2.index.order, [f.id]); XCTAssertEqual(s2.index.meta[f.id]?.total, 14); XCTAssertEqual(s2.index.meta[f.id]?.done, 1)
        XCTAssertEqual(s2.load(f.id)?.items["1.1"]?.ans, "Yes")
        let t = try s2.importTemplate(TemplateIO.code(Builtin.template()))
        XCTAssertEqual(t.name, "BV Inverter Lead Remediation/Tenting (imported)")
        s2.delete(f.id)
        XCTAssertNil(s2.load(f.id)); XCTAssertTrue(s2.index.order.isEmpty)
        s2.deleteTemplate("builtin-bv"); XCTAssertNotNil(s2.template("builtin-bv"))
    }
}

final class InteropTests: XCTestCase {
    func testWriteCodeForPython() throws {
        if let p = ProcessInfo.processInfo.environment["KL_DUMP_CODE"] {
            try TemplateIO.code(Builtin.template()).write(toFile: p, atomically: true, encoding: .utf8)
            try TemplateIO.exportJson(Builtin.template()).write(toFile: p + ".json", atomically: true, encoding: .utf8)
        }
    }
}

final class TitleTests: XCTestCase {
    func testLocationAddedToTitleAndReplaced() {
        var f = newForm(Builtin.template()); f.title = "BLA Replacement"
        f.info[0] = "Sk-40"; f.applyLocTitle()
        XCTAssertEqual(f.title, "BLA Replacement Sk-40")
        f.info[0] = "Sk-41"; f.applyLocTitle()
        XCTAssertEqual(f.title, "BLA Replacement Sk-41")
        f.info[0] = ""; f.applyLocTitle()
        XCTAssertEqual(f.title, "BLA Replacement")
        f.title = "Already Sk-9"; f.info[0] = "sk-9"; f.locApp = nil; f.applyLocTitle()
        XCTAssertEqual(f.title, "Already Sk-9")
        f.title = "Same"; f.info[0] = "X"; f.applyLocTitle(enabled: false)
        XCTAssertEqual(f.title, "Same")
    }

    func testPhotoDescription() {
        var d = ItemData(); d.note = "my own note"
        d.photos = [Photo(id: "p1", data: "x"), Photo(id: "p2", data: "y")]
        d.setPhotoDesc("p1", "Cracked lead near panel 4")
        d.setPhotoDesc("p2", "Loose bolt")
        XCTAssertEqual(d.note, "my own note\n\u{1F4F7} Cracked lead near panel 4\n\u{1F4F7} Loose bolt")
        d.setPhotoDesc("p1", "Cracked lead")
        XCTAssertEqual(d.note, "my own note\n\u{1F4F7} Cracked lead\n\u{1F4F7} Loose bolt")
        XCTAssertEqual(d.photos[0].desc, "Cracked lead")
        d.note += "\nextra"
        d.removePhoto("p2")
        XCTAssertEqual(d.note, "my own note\n\u{1F4F7} Cracked lead\nextra")
        XCTAssertEqual(d.photos.count, 1)
        d.setPhotoDesc("p1", "")
        XCTAssertEqual(d.note, "my own note\nextra")
    }
}
