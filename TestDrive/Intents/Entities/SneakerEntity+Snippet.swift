//
//  SneakerEntity+Snippet.swift
//  TestDrive
//

import AppIntents
import SwiftUI

/// Shows a branded card whenever Siri presents a sneaker, instead of the plain title and
/// subtitle from `displayRepresentation`.
extension SneakerEntity: SnippetRepresentableEntity {
    static var snippet: some EntitySnippetContent<SneakerEntity> {
        CardSnippet(supportedFamilies: [.standard, .compact]) { sneaker, context in
            SneakerSnippetCard(sneaker: sneaker, family: context.family)
        }
    }
}
