//
//  EndoscopeFrame.swift
//  TestDrive
//

import Foundation

/// One complete video frame from the endoscope.
nonisolated struct EndoscopeFrame: Sendable {
    /// Raw YUYV 4:2:2 pixel data (`Y0 U Y1 V` per pixel pair), `width * height * 2` bytes.
    let pixels: Data

    /// Frame width in pixels.
    let width: Int

    /// Frame height in pixels.
    let height: Int

    /// Whether the camera's hardware snapshot button was held when this frame was captured.
    let isButtonPressed: Bool

    /// Monotonic frame counter, starting at 0 for the first frame of a stream.
    let sequence: Int
}
