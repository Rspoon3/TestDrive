//
//  SneakerIntentError.swift
//  TestDrive
//

import AppIntents

/// Errors the sneaker intents report back to Siri.
///
/// Conforming to `CustomLocalizedStringResourceConvertible` lets Siri read the message aloud
/// instead of saying something generic.
enum SneakerIntentError: Error, CustomLocalizedStringResourceConvertible {
    case notFound

    var localizedStringResource: LocalizedStringResource {
        switch self {
        case .notFound:
            "I couldn't find that pair in your closet."
        }
    }
}
