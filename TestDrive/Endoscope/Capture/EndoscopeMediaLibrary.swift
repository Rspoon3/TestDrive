//
//  EndoscopeMediaLibrary.swift
//  TestDrive
//

import CoreGraphics
import Foundation
import ImageIO
import Photos
import UniformTypeIdentifiers

/// Saves photos and videos from the endoscope to the user's Photos library.
nonisolated enum EndoscopeMediaLibrary {
    /// Reasons saving can fail.
    enum SaveError: LocalizedError {
        /// The user hasn't allowed adding to Photos.
        case accessDenied
        /// The image couldn't be turned into JPEG data.
        case encodingFailed

        var errorDescription: String? {
            switch self {
            case .accessDenied: "Allow Photos access in Settings to save captures."
            case .encodingFailed: "The photo couldn't be encoded."
            }
        }
    }

    /// Saves a still image to Photos as a high-quality JPEG.
    static func savePhoto(_ image: CGImage) async throws {
        try await requireAccess()

        let data = NSMutableData()
        guard let destination = CGImageDestinationCreateWithData(data, UTType.jpeg.identifier as CFString, 1, nil) else {
            throw SaveError.encodingFailed
        }
        CGImageDestinationAddImage(destination, image, [kCGImageDestinationLossyCompressionQuality: 0.95] as CFDictionary)
        guard CGImageDestinationFinalize(destination) else {
            throw SaveError.encodingFailed
        }

        try await PHPhotoLibrary.shared().performChanges {
            PHAssetCreationRequest.forAsset().addResource(with: .photo, data: data as Data, options: nil)
        }
    }

    /// Saves a movie file to Photos. The file is moved into the library, so it is gone from `url` afterwards.
    static func saveVideo(at url: URL) async throws {
        try await requireAccess()

        let options = PHAssetResourceCreationOptions()
        options.shouldMoveFile = true

        try await PHPhotoLibrary.shared().performChanges {
            PHAssetCreationRequest.forAsset().addResource(with: .video, fileURL: url, options: options)
        }
    }

    // MARK: - Private Helpers

    /// Asks for add-only access the first time and throws if it isn't granted.
    private static func requireAccess() async throws {
        let status = await PHPhotoLibrary.requestAuthorization(for: .addOnly)
        guard status == .authorized || status == .limited else {
            throw SaveError.accessDenied
        }
    }
}
