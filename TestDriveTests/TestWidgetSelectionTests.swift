import Foundation
import Testing
@testable import TestDrive

struct TestWidgetSelectionTests {

    /// Bytes shaped like a template archive: unrelated data, the link, then whatever format byte follows it.
    private func archive(containing link: String, trailingByte: UInt8 = 0x51) -> Data {
        var data = Data([0x00, 0xD1, 0x56, 0x1A, 0x71, 0xFF])
        data.append(Data("some other attachment ".utf8))
        data.append(Data(link.utf8))
        data.append(trailingByte)
        data.append(Data([0x00, 0x10, 0x20]))
        return data
    }

    // MARK: - Reading the choice

    @Test("Every widget's deep link is read back as that widget", arguments: TestWidget.allCases)
    func roundTrip(widget: TestWidget) {
        #expect(TestWidget(templateArchive: archive(containing: widget.deepLink)) == widget)
    }

    @Test("A format byte right after the link doesn't change the answer",
          arguments: [0x00, 0x51, 0x5F, 0x41, 0x7A, 0x30, 0xFF] as [UInt8])
    func trailingByte(byte: UInt8) {
        for widget in TestWidget.allCases {
            #expect(TestWidget(templateArchive: archive(containing: widget.deepLink, trailingByte: byte)) == widget)
        }
    }

    @Test("A shorter name never claims a longer one that starts with it")
    func longestNameWins() {
        #expect(TestWidget(templateArchive: archive(containing: TestWidget.splitFlapMetal.deepLink)) == .splitFlapMetal)
        #expect(TestWidget(templateArchive: archive(containing: TestWidget.splitFlap.deepLink)) == .splitFlap)
    }

    @Test("An unknown link earlier in the data doesn't hide a valid one later")
    func skipsUnknownLinks() {
        var data = Data("testdrive://widget/doesNotExist ".utf8)
        data.append(archive(containing: TestWidget.orbit.deepLink))

        #expect(TestWidget(templateArchive: data) == .orbit)
    }

    // MARK: - Nothing to read

    @Test("Data without a widget link returns nil")
    func noLink() {
        #expect(TestWidget(templateArchive: Data()) == nil)
        #expect(TestWidget(templateArchive: Data("nothing to see here".utf8)) == nil)
        #expect(TestWidget(templateArchive: archive(containing: "https://example.com/widget/orbit")) == nil)
        #expect(TestWidget(templateArchive: archive(containing: "testdrive://other/orbit")) == nil)
    }

    @Test("A link to an unknown widget returns nil")
    func unknownName() {
        #expect(TestWidget(templateArchive: archive(containing: "testdrive://widget/doesNotExist")) == nil)
    }

    // MARK: - Featured

    @Test("The featured widget is the first one declared")
    func featured() {
        #expect(TestWidget.featured == TestWidget.allCases.first)
    }
}
