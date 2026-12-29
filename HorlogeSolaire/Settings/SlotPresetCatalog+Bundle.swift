//
//  SlotPresetCatalog+Bundle.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 29.12.2026.
//

import Foundation

extension SlotPresetCatalog {
    /// Le fichier `SlotPresets.json` de l’app, lu une seule fois (au premier accès). Sans fichier lisible,
    /// le catalogue est vide et `rejections` dit pourquoi : l’appelant choisit son repli.
    static let bundled: SlotPresetCatalog = load(from: .main)

    /// Lit `<resource>.json` dans un bundle. Ne lève jamais d’erreur : un échec donne un catalogue vide.
    static func load(from bundle: Bundle, resource: String = "SlotPresets") -> SlotPresetCatalog {
        guard let url = bundle.url(forResource: resource, withExtension: "json") else {
            return SlotPresetCatalog(presets: [],
                                     rejections: [Rejection(id: nil, reason: "\(resource).json not found in the bundle")])
        }
        do {
            return try decode(Data(contentsOf: url))
        } catch {
            return SlotPresetCatalog(presets: [],
                                     rejections: [Rejection(id: nil, reason: "\(resource).json: \(error)")])
        }
    }
}
