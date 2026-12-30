//
//  SidePanel.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 15.12.2026.
//


/// Panneau latéral ouvert à côté (ou sous) l’horloge. Details et Settings s’ouvrent indépendamment l’un de l’autre
/// (Details au-dessus de Settings quand les deux le sont).
enum SidePanel: Hashable {
    case details
    case settings
}
