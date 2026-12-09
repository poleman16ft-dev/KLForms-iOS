import XCTest
@testable import KLFormsCoreTests

fileprivate extension CoreTests {
    @available(*, deprecated, message: "Not actually deprecated. Marked as deprecated to allow inclusion of deprecated tests (which test deprecated functionality) without warnings")
    static nonisolated(unsafe) let __allTests__CoreTests = [
        ("testAndroidFormJsonDecodesAndRoundTrips", testAndroidFormJsonDecodesAndRoundTrips),
        ("testChangelog", testChangelog),
        ("testCleanSkipAndNote", testCleanSkipAndNote),
        ("testDeflateRoundTrip", testDeflateRoundTrip),
        ("testForcePolicy", testForcePolicy),
        ("testHiddenOnNoAndNA", testHiddenOnNoAndNA),
        ("testImportKeepsSkipNaTypeAndWeather", testImportKeepsSkipNaTypeAndWeather),
        ("testInflateZlibDynamicStream", testInflateZlibDynamicStream),
        ("testPasteText", testPasteText),
        ("testPrefsKeysAndConfigs", testPrefsKeysAndConfigs),
        ("testProgressAndStats", testProgressAndStats),
        ("testSkipCountRangeAndOtherSection", testSkipCountRangeAndOtherSection),
        ("testSkipFollowsQuestionAfterMoves", testSkipFollowsQuestionAfterMoves),
        ("testSkipSpecJsonEitherType", testSkipSpecJsonEitherType),
        ("testSkippedNotCounted", testSkippedNotCounted),
        ("testStampLines", testStampLines),
        ("testStoreSaveLoadDeleteImport", testStoreSaveLoadDeleteImport),
        ("testTemplateCodeRoundTripAndQr", testTemplateCodeRoundTripAndQr),
        ("testTemplateUpdatePendingApplyKeepsAnswers", testTemplateUpdatePendingApplyKeepsAnswers),
        ("testTextReport", testTextReport),
        ("testTrackAnswersNotesPhotos", testTrackAnswersNotesPhotos),
        ("testWeatherBlocksSetAll", testWeatherBlocksSetAll),
        ("testWeatherParse", testWeatherParse)
    ]
}

fileprivate extension InteropTests {
    @available(*, deprecated, message: "Not actually deprecated. Marked as deprecated to allow inclusion of deprecated tests (which test deprecated functionality) without warnings")
    static nonisolated(unsafe) let __allTests__InteropTests = [
        ("testWriteCodeForPython", testWriteCodeForPython)
    ]
}

fileprivate extension TitleTests {
    @available(*, deprecated, message: "Not actually deprecated. Marked as deprecated to allow inclusion of deprecated tests (which test deprecated functionality) without warnings")
    static nonisolated(unsafe) let __allTests__TitleTests = [
        ("testLocationAddedToTitleAndReplaced", testLocationAddedToTitleAndReplaced)
    ]
}
@available(*, deprecated, message: "Not actually deprecated. Marked as deprecated to allow inclusion of deprecated tests (which test deprecated functionality) without warnings")
func __KLFormsCoreTests__allTests() -> [XCTestCaseEntry] {
    return [
        testCase(CoreTests.__allTests__CoreTests),
        testCase(InteropTests.__allTests__InteropTests),
        testCase(TitleTests.__allTests__TitleTests)
    ]
}