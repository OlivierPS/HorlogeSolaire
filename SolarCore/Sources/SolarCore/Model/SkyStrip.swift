//
//  SkyStrip.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 14.12.2026.
//


/// Bande de 24 h du ciel, toujours en heure solaire : 0 h à gauche, 24 h à droite.
/// Les abscisses vont de 0 à `SkyStrip.width`.
public struct SkyStrip: Sendable, Equatable {
    public static let sampleCount = 144
    public static let width = 360.0

    /// Une zone par échantillon de 10 min.
    public let zones: [SkyZone]
    /// Limites des 12 heures latines du jour (13 repères, du lever au coucher).
    public let dayMarks: [Double]
    /// Limites des 12 heures latines de la nuit (13 repères, du coucher au lever suivant).
    public let nightMarks: [Double]
    /// Position du moment actuel.
    public let cursor: Double
}
