//
//  DemoRequest.swift
//  TestDrive
//

import Foundation

/// A fake long-running request used to demonstrate "switch to latest" behavior.
struct DemoRequest: Identifiable {
    /// How a request ended up.
    enum Outcome {
        case running
        case completed
        case cancelled
    }

    let id = UUID()

    /// When the request started, in `ProcessInfo.systemUptime` seconds.
    let start: TimeInterval

    /// When the request finished or was cancelled. `nil` while it is still running.
    var end: TimeInterval?

    var outcome: Outcome = .running
}
