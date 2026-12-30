//
//  EndoscopeZoomTests.swift
//  TestDriveTests
//

import CoreGraphics
import Testing
@testable import TestDrive

struct EndoscopeZoomTests {
    @Test func startsShowingTheWholeFrame() {
        let zoom = EndoscopeZoom()

        #expect(zoom.scale == 1)
        #expect(!zoom.isZoomed)
        #expect(zoom.cropRect(width: 640, height: 480) == CGRect(x: 0, y: 0, width: 640, height: 480))
    }

    @Test func twoTimesZoomShowsTheCenterQuarter() {
        var zoom = EndoscopeZoom()
        zoom.setScale(2)

        #expect(zoom.isZoomed)
        #expect(zoom.cropRect(width: 640, height: 480) == CGRect(x: 160, y: 120, width: 320, height: 240))
    }

    @Test func scaleIsClampedToTheAllowedRange() {
        var zoom = EndoscopeZoom()

        zoom.setScale(100)
        #expect(zoom.scale == EndoscopeZoom.scaleRange.upperBound)

        zoom.setScale(-3)
        #expect(zoom.scale == EndoscopeZoom.scaleRange.lowerBound)
    }

    @Test func panStopsAtTheEdgesOfTheFrame() {
        var zoom = EndoscopeZoom()
        zoom.setScale(2)

        zoom.pan(dx: 10, dy: 10)
        #expect(zoom.cropRect(width: 640, height: 480) == CGRect(x: 320, y: 240, width: 320, height: 240))

        zoom.pan(dx: -10, dy: -10)
        #expect(zoom.cropRect(width: 640, height: 480) == CGRect(x: 0, y: 0, width: 320, height: 240))
    }

    @Test func panDistanceIsRelativeToTheVisibleRegion() {
        var zoom = EndoscopeZoom()
        zoom.setScale(4)

        // Centered, a 4× crop of 640 px starts at x = 240. Half the visible width (160 px) is 80 px.
        zoom.pan(dx: 0.5, dy: 0)

        let expectedMinX: CGFloat = 240 + 80
        #expect(zoom.cropRect(width: 640, height: 480).minX == expectedMinX)
    }

    @Test func zoomingOutRecentersIfThePannedViewWouldLeaveTheFrame() {
        var zoom = EndoscopeZoom()
        zoom.setScale(4)
        zoom.pan(dx: 100, dy: 100) // pinned to the bottom-right

        zoom.setScale(1)

        #expect(zoom.cropRect(width: 640, height: 480) == CGRect(x: 0, y: 0, width: 640, height: 480))
        #expect(zoom.center == CGPoint(x: 0.5, y: 0.5))
    }

    @Test func stepsMoveByHalfAStepAndResetRestoresTheDefault() {
        var zoom = EndoscopeZoom()

        zoom.zoomIn()
        zoom.zoomIn()
        #expect(zoom.scale == 2)

        zoom.zoomOut()
        #expect(zoom.scale == 1.5)

        zoom.pan(dx: 1, dy: 1)
        zoom.reset()
        #expect(zoom == EndoscopeZoom())
    }

    @Test func cropsAnActualImage() throws {
        let image = try #require(
            CGContext(
                data: nil, width: 640, height: 480, bitsPerComponent: 8, bytesPerRow: 0,
                space: CGColorSpaceCreateDeviceRGB(),
                bitmapInfo: CGImageAlphaInfo.noneSkipFirst.rawValue
            )?.makeImage()
        )
        var zoom = EndoscopeZoom()
        #expect(zoom.apply(to: image).width == 640)

        zoom.setScale(4)
        let cropped = zoom.apply(to: image)
        #expect(cropped.width == 160)
        #expect(cropped.height == 120)
    }
}
