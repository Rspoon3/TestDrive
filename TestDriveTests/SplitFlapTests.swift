import ChronoArchiveKit
import Foundation
import Testing
@testable import TestDrive

struct SplitFlapTests {
    @Test(arguments: [TestWidget.splitFlap, .splitFlapMetal], [ChronoWidgetFamily.systemSmall, .systemMedium])
    func rollover(widget: TestWidget, family: ChronoWidgetFamily) throws {
        let midnight = Calendar.current.startOfDay(for: .now)
        let start = midnight.addingTimeInterval(-61)
        let request = ChronoArchiveCompiler.CompileRequest(
            targetSize: family.defaultPointSize, family: family, widgetKind: widget.kind,
            baseDate: start.addingTimeInterval(0.75)
        )
        let data = try widget.compile(request: request, entryCount: 3).data
        let reader = try ChronoArchiveReader(data: data)
        let metadata = try reader.decodeMetadata()
        let template = try #require(ChronoTemplateExtractor.extract(from: data))
        #expect(template.family == family)
        #expect(template.widgetKind == widget.kind)
        #expect(template.size == family.defaultPointSize)
        let plist = try PropertyListSerialization.propertyList(from: template.auxiliaryPlist, format: nil)
        let root = try #require(plist as? [String: Any])
        let entries = try #require(root["entryMetadata"] as? [[String: Date]])
        #expect(entries.compactMap { $0["date"] } == [start, start.addingTimeInterval(1), start.addingTimeInterval(2)])
        let views = try #require(root["viewMetadata"] as? [[String: Any]])
        #expect(views.count == metadata.stateAttachments.count)
        #expect((views.first?["url"] as? [String: String])?["relative"] == widget.deepLink)

        // 00:01:01 → 00:01:00 → 00:00:59. Only the last tick has a three-digit carry.
        let states = metadata.stateAttachments
        #expect(states.count == 3 * template.environmentPermutations.count)
        #expect(Set(states).count == 3)
        let counts = try stride(from: 0, to: states.count, by: template.environmentPermutations.count).map {
            try movingLeaves(in: reader.attachmentData(at: states[$0]))
        }
        #expect(counts == [2, 2, 6])
    }

    @Test(arguments: [TestWidget.splitFlap, .splitFlapMetal])
    func motionIsOptional(widget: TestWidget) throws {
        for placeholder in [true, false] {
            let request = ChronoArchiveCompiler.CompileRequest(widgetKind: widget.kind, isPlaceholder: placeholder)
            let archive = try widget.compile(request: request, entryCount: 3, animate: placeholder)
            let reader = try ChronoArchiveReader(data: archive.data)
            let states = try reader.decodeMetadata().stateAttachments
            #expect(Set(states).count == (placeholder ? 1 : 3))
            for state in Set(states) {
                let count = try movingLeaves(in: reader.attachmentData(at: state))
                #expect(count == 0)
            }
        }
    }

    /// Follow the root URL modifier's child list to the vertical scale animation items.
    private func movingLeaves(in state: Data) throws -> Int {
        var messages = [state]
        for tag: UInt64 in [2, 1, 2, 2, 1, 2, 1, 11, 2] {
            messages = try messages.flatMap { message -> [Data] in
                let fields = try #require(ChronoProtobufReader.decodeFields(from: message))
                return fields.compactMap { field -> Data? in
                    guard field.tag == tag, case .lengthDelimited(let data) = field.value else { return nil }
                    return data
                }
            }
        }
        return messages.count
    }
}
