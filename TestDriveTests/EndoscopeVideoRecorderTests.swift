//
//  EndoscopeVideoRecorderTests.swift
//  TestDriveTests
//

import AVFoundation
import CoreGraphics
import Testing
@testable import TestDrive

struct EndoscopeVideoRecorderTests {
    private func makeImage(width: Int, height: Int) -> CGImage {
        let context = CGContext(
            data: nil,
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: 0,
            space: CGColorSpace(name: CGColorSpace.sRGB)!,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        )!
        context.setFillColor(CGColor(red: 0.2, green: 0.6, blue: 0.9, alpha: 1))
        context.fill(CGRect(x: 0, y: 0, width: width, height: height))
        return context.makeImage()!
    }

    @Test func writesAPlayableMovieAtTheCanvasSize() async throws {
        let recorder = try EndoscopeVideoRecorder(canvasSize: CGSize(width: 640, height: 480))

        for _ in 0..<10 {
            recorder.append(makeImage(width: 640, height: 480))
            try await Task.sleep(for: .milliseconds(40))
        }
        let url = try await recorder.finish()
        defer { try? FileManager.default.removeItem(at: url) }

        let asset = AVURLAsset(url: url)
        let track = try #require(try await asset.loadTracks(withMediaType: .video).first)

        #expect(try await track.load(.naturalSize) == CGSize(width: 640, height: 480))
        #expect(try await asset.load(.duration).seconds > 0.2)
    }

    @Test func framesOfAnotherShapeAreLetterboxedNotRejected() async throws {
        let recorder = try EndoscopeVideoRecorder(canvasSize: CGSize(width: 640, height: 480))

        recorder.append(makeImage(width: 640, height: 480))
        try await Task.sleep(for: .milliseconds(40))
        recorder.append(makeImage(width: 480, height: 640))
        try await Task.sleep(for: .milliseconds(40))
        recorder.append(makeImage(width: 480, height: 640))

        let url = try await recorder.finish()
        defer { try? FileManager.default.removeItem(at: url) }

        let track = try #require(try await AVURLAsset(url: url).loadTracks(withMediaType: .video).first)
        #expect(try await track.load(.naturalSize) == CGSize(width: 640, height: 480))
    }

    @Test func oddCanvasSizesAreRoundedDownToEven() throws {
        let recorder = try EndoscopeVideoRecorder(canvasSize: CGSize(width: 641, height: 481))
        defer { recorder.cancel() }

        #expect(recorder.canvasSize == CGSize(width: 640, height: 480))
    }

    @Test func finishingWithoutFramesFails() async throws {
        let recorder = try EndoscopeVideoRecorder(canvasSize: CGSize(width: 640, height: 480))

        await #expect(throws: EndoscopeVideoRecorder.RecorderError.self) {
            try await recorder.finish()
        }
    }
}
