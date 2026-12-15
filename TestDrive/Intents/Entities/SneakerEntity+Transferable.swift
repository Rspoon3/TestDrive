//
//  SneakerEntity+Transferable.swift
//  TestDrive
//

import CoreTransferable
import UniformTypeIdentifiers

/// Lets Siri hand a sneaker to another app, as in "Send my favorite sneakers to my partner
/// in Messages". Without a transfer representation the entity can't leave the app.
extension SneakerEntity: Transferable {
    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .plainText) { sneaker in
            Data(sneaker.shareText.utf8)
        }
    }
}
