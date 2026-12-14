//
//  DirectionMap.swift
//  TestDrive
//

import Foundation

/// A small grid map with a position and a facing direction.
///
/// Like `Direction`, most of its behavior is a `switch` over the enum, which
/// shows how the same cases get switched on again and again across a codebase.
struct DirectionMap {
    /// Grid width in cells.
    let width: Int
    /// Grid height in cells.
    let height: Int
    /// Current x position (0 is the west edge).
    private(set) var x: Int
    /// Current y position (0 is the north edge).
    private(set) var y: Int
    /// The direction currently being faced.
    private(set) var facing: Direction

    // MARK: - Initializer

    /// Creates a map.
    /// - Parameters:
    ///   - width: Grid width in cells.
    ///   - height: Grid height in cells.
    ///   - x: Starting x position.
    ///   - y: Starting y position.
    ///   - facing: Starting direction.
    init(width: Int, height: Int, x: Int = 0, y: Int = 0, facing: Direction = .north) {
        self.width = width
        self.height = height
        self.x = x
        self.y = y
        self.facing = facing
    }

    // MARK: - Public Helpers

    /// Whether a step in `direction` stays on the map (switch #1 in this type).
    func canMove(_ direction: Direction) -> Bool {
        switch direction {
        case .north: y > 0
        case .south: y < height - 1
        case .west: x > 0
        case .east: x < width - 1
        }
    }

    /// How many cells remain between the current position and the edge in `direction` (switch #2).
    func distanceToEdge(_ direction: Direction) -> Int {
        switch direction {
        case .north: y
        case .south: height - 1 - y
        case .west: x
        case .east: width - 1 - x
        }
    }

    /// A short description of what lies ahead of the given direction (switch #3).
    func edgeDescription(_ direction: Direction) -> String {
        switch direction {
        case .north: canMove(.north) ? "Open road north" : "Mountains to the north"
        case .east: canMove(.east) ? "Open road east" : "Ocean to the east"
        case .south: canMove(.south) ? "Open road south" : "Desert to the south"
        case .west: canMove(.west) ? "Open road west" : "Forest to the west"
        }
    }

    /// Fuel cost to drive in `direction`; headwinds make some directions pricier (switch #4).
    func fuelCost(_ direction: Direction) -> Int {
        switch direction {
        case .north: 3
        case .east: 1
        case .south: 1
        case .west: 2
        }
    }

    /// Turns to face `direction`.
    mutating func turn(to direction: Direction) {
        facing = direction
    }

    /// Turns 90° clockwise.
    mutating func turnRight() {
        facing = facing.clockwise
    }

    /// Turns 90° counter-clockwise.
    mutating func turnLeft() {
        facing = facing.counterClockwise
    }

    /// Steps one cell in the facing direction.
    /// - Returns: `true` if the move happened, `false` if blocked by the map edge.
    @discardableResult
    mutating func moveForward() -> Bool {
        guard canMove(facing) else { return false }
        x += facing.offset.dx
        y += facing.offset.dy
        return true
    }

    /// A one-line summary of the current state.
    var summary: String {
        "(\(x), \(y)) facing \(facing.name) \(facing.arrow) [\(facing.bearing)°]"
    }
}
