//
//  TestDriveTests.swift
//  TestDriveTests
//
//  Created by Ricky Witherspoon on 10/26/25.
//

import Testing
@testable import TestDrive

@MainActor
struct SpinAndWinTests {
    @Test func timingAndSettling() {
        let spin = WheelSpin(startedAt: 0, count: 1_000, winningIndex: 999, reduceMotion: false)
        #expect(spin.position(at: 1.35) == 0)
        #expect(spin.position(at: 3.35) > 1_000)
        #expect(spin.landsAt == 5.35)
        #expect(abs(spin.position(at: 5.1) - 6_999) < 0.5)
    }

    @Test(arguments: [([7], 0), ([5, 10, 25], 0), ([5, 10, 25], 2), ([5, 10, 5], 2)])
    func landsOnChosenRow(points: [Int], index: Int) throws {
        let model = SpinAndWinModel()
        model.start(points: points, winningIndex: index, at: 10, reduceMotion: false)
        let spin = try #require(model.spin)
        let lastRow = Int(spin.position(at: spin.landsAt - 0.01).rounded())
        #expect(lastRow % points.count == index)
        #expect(model.advance(at: spin.landsAt) == Double(index))
        #expect(model.result == points[index])
        #expect(model.phase == .revealing)
    }

    @Test func normalPlayReturnsToReady() throws {
        let points = [25, 50]
        let model = SpinAndWinModel()
        model.start(points: points, winningIndex: 1, at: 4, reduceMotion: false)
        let landing = try #require(model.spin).landsAt
        _ = model.advance(at: landing - 0.1)
        #expect(model.phase == .spinning)
        #expect(model.result == nil)
        _ = model.advance(at: landing)
        #expect(model.phase == .revealing)
        _ = model.advance(at: landing + 1.2)
        #expect(model.phase == .counting)
        _ = model.advance(at: landing + 4.6)
        #expect(model.phase == .closing)
        _ = model.advance(at: landing + 5.6)
        #expect(model.phase == .ready)
        #expect(model.result == nil)
        #expect(model.spin == nil)
    }

    @Test func repeatedTapAndSkipPreserveOriginalPrize() {
        let points = [50, 500]
        let model = SpinAndWinModel()
        model.start(points: points, winningIndex: 1, at: 0, reduceMotion: false)
        model.start(points: points, winningIndex: 0, at: 1, reduceMotion: false)
        model.skip(at: 2)
        model.skip(at: 3)
        #expect(model.spin?.landsAt == 2)
        #expect(model.advance(at: 3) == 1)
        #expect(model.phase == .revealing)
        #expect(model.result == 500)
    }

    @Test func invalidInputsStayReady() {
        let model = SpinAndWinModel()
        model.start(points: [], winningIndex: nil, at: 0, reduceMotion: false)
        model.start(points: [5], winningIndex: -1, at: 0, reduceMotion: false)
        model.start(points: [5], winningIndex: 1, at: 0, reduceMotion: false)
        #expect(model.phase == .ready)
        #expect(model.spin == nil)
    }

    @Test func reducedMotionRevealsImmediately() {
        let points = [5, 10]
        let model = SpinAndWinModel()
        model.start(points: points, winningIndex: 1, at: 1, reduceMotion: true)
        #expect(model.advance(at: 1) == 1)
        #expect(model.phase == .revealing)
        #expect(model.result == 10)
        #expect(model.tick == 0)
        _ = model.advance(at: 1.5)
        #expect(model.phase == .counting)
        _ = model.advance(at: 3.5)
        #expect(model.phase == .ready)
    }
}
