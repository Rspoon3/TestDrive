//
//  Direction.swift
//  TestDrive
//

import Foundation

/// A cardinal compass direction.
///
/// Every property below is a `switch` over `self`. That is the point of this demo:
/// adding a case (e.g. `.northEast`) forces the compiler to flag every switch
/// that needs updating.
enum Direction: CaseIterable {
    case north
    case east
    case south
    case west

    // MARK: - Public Helpers

    /// The direction pointing the opposite way.
    var opposite: Direction {
        switch self {
        case .north: .south
        case .east: .west
        case .south: .north
        case .west: .east
        }
    }

    /// The direction after a 90° clockwise turn.
    var clockwise: Direction {
        switch self {
        case .north: .east
        case .east: .south
        case .south: .west
        case .west: .north
        }
    }

    /// The direction after a 90° counter-clockwise turn.
    var counterClockwise: Direction {
        switch self {
        case .north: .west
        case .east: .north
        case .south: .east
        case .west: .south
        }
    }

    /// Full display name.
    var name: String {
        switch self {
        case .north: "North"
        case .east: "East"
        case .south: "South"
        case .west: "West"
        }
    }

    /// Compass abbreviation.
    var abbreviation: String {
        switch self {
        case .north: "N"
        case .east: "E"
        case .south: "S"
        case .west: "W"
        }
    }

    /// An arrow glyph pointing in this direction.
    var arrow: Character {
        switch self {
        case .north: "↑"
        case .east: "→"
        case .south: "↓"
        case .west: "←"
        }
    }

    /// Compass bearing in degrees, clockwise from north.
    var bearing: Int {
        switch self {
        case .north: 0
        case .east: 90
        case .south: 180
        case .west: 270
        }
    }

    /// Grid offset for one step in this direction (x grows east, y grows south).
    var offset: (dx: Int, dy: Int) {
        switch self {
        case .north: (0, -1)
        case .east: (1, 0)
        case .south: (0, 1)
        case .west: (-1, 0)
        }
    }

    /// Whether this direction runs along the horizontal axis.
    var isHorizontal: Bool {
        switch self {
        case .east, .west: true
        case .north, .south: false
        }
    }
}
