//
//  Direction.swift
//  TestDrive
//

import Foundation

/// A cardinal compass direction.
///
/// All per-case values live in a single `switch` (see `details`). The `Details`
/// struct holds them, and `@dynamicMemberLookup` forwards its properties onto
/// `Direction`, so `Direction.north.name` works without a switch per property.
/// Adding a case (e.g. `.northEast`) means updating exactly one switch.
@dynamicMemberLookup
enum Direction: CaseIterable {
    case north
    case east
    case south
    case west

    // MARK: - Public Helpers

    /// Forwards any `Details` property onto `Direction`, e.g. `Direction.north.name`.
    subscript<T>(dynamicMember keyPath: KeyPath<Details, T>) -> T {
        details[keyPath: keyPath]
    }

    // MARK: - Private Helpers

    /// The parameter values for every per-case property.
    ///
    /// Internal (not private) because it appears in the dynamic member subscript.
    struct Details {
        /// The direction pointing the opposite way.
        let opposite: Direction
        /// The direction after a 90° clockwise turn.
        let clockwise: Direction
        /// The direction after a 90° counter-clockwise turn.
        let counterClockwise: Direction
        /// Full display name.
        let name: String
        /// Compass abbreviation.
        let abbreviation: String
        /// An arrow glyph pointing in this direction.
        let arrow: Character
        /// Compass bearing in degrees, clockwise from north.
        let bearing: Int
        /// Grid offset for one step in this direction (x grows east, y grows south).
        let offset: (dx: Int, dy: Int)
        /// Whether this direction runs along the horizontal axis.
        let isHorizontal: Bool
    }

    /// The one and only switch: maps each case to its `Details`.
    private var details: Details {
        switch self {
        case .north:
            Details(
                opposite: .south,
                clockwise: .east,
                counterClockwise: .west,
                name: "North",
                abbreviation: "N",
                arrow: "↑",
                bearing: 0,
                offset: (0, -1),
                isHorizontal: false
            )
        case .east:
            Details(
                opposite: .west,
                clockwise: .south,
                counterClockwise: .north,
                name: "East",
                abbreviation: "E",
                arrow: "→",
                bearing: 90,
                offset: (1, 0),
                isHorizontal: true
            )
        case .south:
            Details(
                opposite: .north,
                clockwise: .west,
                counterClockwise: .east,
                name: "South",
                abbreviation: "S",
                arrow: "↓",
                bearing: 180,
                offset: (0, 1),
                isHorizontal: false
            )
        case .west:
            Details(
                opposite: .east,
                clockwise: .north,
                counterClockwise: .south,
                name: "West",
                abbreviation: "W",
                arrow: "←",
                bearing: 270,
                offset: (-1, 0),
                isHorizontal: true
            )
        }
    }
}
