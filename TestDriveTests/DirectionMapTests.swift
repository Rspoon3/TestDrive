//
//  DirectionMapTests.swift
//  TestDriveTests
//

import Testing
@testable import TestDrive

struct DirectionMapTests {
    @Test(arguments: Direction.allCases)
    func oppositeOfOppositeIsSelf(direction: Direction) {
        #expect(direction.opposite.opposite == direction)
    }

    @Test(arguments: Direction.allCases)
    func fourClockwiseTurnsReturnToStart(direction: Direction) {
        let result = direction.clockwise.clockwise.clockwise.clockwise
        #expect(result == direction)
    }

    @Test func movingForwardUpdatesPosition() {
        var map = DirectionMap(width: 3, height: 3, x: 1, y: 1, facing: .east)
        #expect(map.moveForward())
        #expect(map.x == 2)
        #expect(map.y == 1)
    }

    @Test func movingIntoEdgeIsBlocked() {
        var map = DirectionMap(width: 3, height: 3, facing: .north)
        #expect(!map.moveForward())
        #expect(map.y == 0)
    }

    @Test func distanceToEdgeMatchesPosition() {
        let map = DirectionMap(width: 5, height: 4, x: 1, y: 2)
        #expect(map.distanceToEdge(.west) == 1)
        #expect(map.distanceToEdge(.east) == 3)
        #expect(map.distanceToEdge(.north) == 2)
        #expect(map.distanceToEdge(.south) == 1)
    }
}
