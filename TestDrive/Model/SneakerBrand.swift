//
//  SneakerBrand.swift
//  TestDrive
//

import AppIntents

/// The sneaker brands the closet tracks.
///
/// Conforming to `AppEnum` lets Siri see the fixed set of brands, so a request like
/// "my Nike sneakers" maps to `.nike` without Siri having to query the app.
enum SneakerBrand: String, Codable, CaseIterable, Sendable, AppEnum {
    case nike
    case adidas
    case newBalance
    case asics
    case other

    // MARK: - AppEnum

    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Sneaker Brand"

    static let caseDisplayRepresentations: [SneakerBrand: DisplayRepresentation] = [
        .nike: "Nike",
        .adidas: "Adidas",
        .newBalance: "New Balance",
        .asics: "ASICS",
        .other: "Other"
    ]

    // MARK: - Public Helpers

    /// The brand name as people say and read it.
    var displayName: String {
        switch self {
        case .nike: "Nike"
        case .adidas: "Adidas"
        case .newBalance: "New Balance"
        case .asics: "ASICS"
        case .other: "Other"
        }
    }
}
