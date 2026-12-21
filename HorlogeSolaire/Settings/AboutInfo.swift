//
//  AboutInfo.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 21.12.2026.
//


//
//  AboutInfo.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 21.12.2026.
//


import Foundation
#if os(macOS)
import AppKit
#endif

/// Informations de l’écran « À propos ».
enum AboutInfo {
    /// Nom affiché de l’app (nom commercial : « Analog Solar Clock »).
    static var appName: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String
            ?? Bundle.main.object(forInfoDictionaryKey: "CFBundleName") as? String
            ?? "Analog Solar Clock"
    }
    /// « 1.0 (23) » : version et numéro de build.
    static var version: String {
        let info = Bundle.main.infoDictionary
        let short = info?["CFBundleShortVersionString"] as? String ?? "?"
        let build = info?["CFBundleVersion"] as? String ?? "?"
        return "\(short) (\(build))"
    }

    static var versionText: String { String(localized: "Version \(version)") }

    /// Copyright de l’Info.plist (voir l’étape 8a), avec un texte de secours.
    static var copyright: String {
        Bundle.main.object(forInfoDictionaryKey: "NSHumanReadableCopyright") as? String
            ?? "© 2026 Olivier Spinnler"
    }
}

#if os(macOS)
extension AboutInfo {
    /// Panneau « About » standard (icône, nom, version, copyright de l’Info.plist), avec l’attribution GeoNames.
    @MainActor
    static func showAboutPanel() {
        NSApplication.shared.orderFrontStandardAboutPanel(options: [
            .applicationName: appName,
            .credits: credits
        ])
    }

    /// Texte des crédits : même clé de localisation que `GeoNamesCredit`, liens cliquables.
    private static var credits: NSAttributedString {
        let text = String(localized: "City data: [GeoNames](https://www.geonames.org), licensed under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). Filtered and reformatted for this app.")
        let attributed = (try? AttributedString(markdown: text)).map { NSMutableAttributedString($0) }
            ?? NSMutableAttributedString(string: text)
        let style = NSMutableParagraphStyle()
        style.alignment = .center
        attributed.addAttributes([.font: NSFont.systemFont(ofSize: 11),
                                  .foregroundColor: NSColor.labelColor,
                                  .paragraphStyle: style],
                                 range: NSRange(location: 0, length: attributed.length))
        return attributed
    }
}
#endif
