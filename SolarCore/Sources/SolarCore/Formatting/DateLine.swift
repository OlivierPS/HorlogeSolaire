//
//  DateLine.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 29.12.2026.
//

import Foundation

/// Les formats de la ligne de date sous le cadran. Les valeurs brutes sont enregistrées (bits 10 à 12 des
/// réglages d’affichage d’un slot) : elles ne changent jamais.
public enum DateLineFormat: Int, CaseIterable, Sendable {
    case off = 0
    /// « Mardi 29 décembre 2026 ».
    case weekdayDayMonthYear = 1
    /// « 29 décembre 2026 ».
    case dayMonthYear = 2
    /// « Mardi 29 décembre ».
    case weekdayDayMonth = 3
    /// « 29 décembre ».
    case dayMonth = 4

    /// Les formats proposés à l’utilisateur : tous sauf `.off`.
    public static var formats: [DateLineFormat] { allCases.filter { $0 != .off } }

    /// Modèle de date localisé : l’ordre des éléments et la ponctuation suivent la langue de l’utilisateur.
    fileprivate var template: String? {
        switch self {
        case .off: nil
        case .weekdayDayMonthYear: "EEEEdMMMMy"
        case .dayMonthYear: "dMMMMy"
        case .weekdayDayMonth: "EEEEdMMMM"
        case .dayMonth: "dMMMM"
        }
    }
}

public enum DateLine {
    /// Le texte d’un jour dans un format, avec une majuscule initiale ; nil pour `.off`.
    /// `date` est lue dans `timeZone` : le jour affiché par le cadran est un minuit UTC (`ClockCalculator.shownDate`),
    /// l’exemple d’un menu peut passer l’instant présent et le fuseau de l’appareil.
    public static func text(format: DateLineFormat, date: Date,
                            timeZone: TimeZone = .gmt, locale: Locale = .current) -> String? {
        guard let template = format.template else { return nil }
        let formatter = DateFormatter()
        formatter.locale = locale
        formatter.timeZone = timeZone
        formatter.setLocalizedDateFormatFromTemplate(template)
        let text = formatter.string(from: date)
        return String(text.prefix(1)).uppercased(with: locale) + String(text.dropFirst())
    }
}
