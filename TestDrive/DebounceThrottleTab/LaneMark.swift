//
//  LaneMark.swift
//  TestDrive
//

import Foundation

/// A single dot on a timeline lane.
struct LaneMark: Identifiable {
    let id = UUID()

    /// When the mark happened, in `ProcessInfo.systemUptime` seconds.
    let time: TimeInterval

    /// `true` if the operator let this value through, `false` if it was ignored.
    let isEmitted: Bool
}
