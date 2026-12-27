//
//  ClockSlot.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 27.12.2026.
//

import Foundation

/// Un slot : tout ce qu’on voit à l’écran au repos, et ce qu’on change d’un balayage (ou d’une flèche).
/// Cette structure ne porte que l’identité et les choix de base. Les réglages détaillés (apparence,
/// indications, anneau du ciel, début de la nuit) restent dans les clés « <base>.<identifiant> ».
///
/// - `name` : nil = nom localisé par défaut du type d’heure ; un nom saisi le remplace.
/// - `place` : nil = suit « Main location ». Prévu dans le modèle, pas encore utilisé par l’écran.
/// - `designID`, `handsID`, `variantID` : stockés et copiés avec le slot, mais ignorés par le dessin
///   (jusqu’au fil « Designs : moteur »). Ce sont des chaînes stables à vie, jamais réutilisées.
///   Un identifiant inconnu se résout au design ou à la variante par défaut (côté dessin).
public struct ClockSlot: Sendable, Equatable, Codable, Identifiable {
    public static let defaultDesignID = "classic00"
    public static let defaultVariantID = "default"

    /// Identifiant stable, sans point. Il termine les clés de réglages (`look.cycleHours.<id>`).
    public let id: String
    public var name: String?
    public var timeType: TimeType
    public var isActive: Bool
    public var designID: String
    /// Nil : le jeu d’aiguilles par défaut du design.
    public var handsID: String?
    public var variantID: String
    public var place: PlaceRecord?

    public init(id: String, name: String? = nil, timeType: TimeType, isActive: Bool = true,
                designID: String = ClockSlot.defaultDesignID, handsID: String? = nil,
                variantID: String = ClockSlot.defaultVariantID, place: PlaceRecord? = nil) {
        self.id = id
        self.name = ClockSlot.normalizedName(name)
        self.timeType = timeType
        self.isActive = isActive
        self.designID = designID
        self.handsID = handsID
        self.variantID = variantID
        self.place = place
    }

    // MARK: - Identifiants

    /// Identifiant d’un des quatre slots d’origine : `trueSolar00`, `meanSolar00`, `latin00`, `legal00`.
    public static func historicalID(for timeType: TimeType) -> String {
        timeType.rawValue + "00"
    }

    /// Le slot d’origine d’un type d’heure : réglages actuels, actif, sans nom ni lieu.
    public static func historical(_ timeType: TimeType) -> ClockSlot {
        ClockSlot(id: historicalID(for: timeType), timeType: timeType)
    }

    /// Le type d’heure dont l’identifiant est celui d’un slot d’origine, sinon nil.
    /// Seuls ces identifiants retombent sur les anciennes clés globales (sans suffixe).
    public static func historicalTimeType(forID id: String) -> TimeType? {
        TimeType.allCases.first { historicalID(for: $0) == id }
    }

    /// Identifiant d’un nouveau slot : « slot » et un numéro d’ordre sur deux chiffres au moins.
    /// Le numéro ne dépend pas du type d’heure, qui pourra changer sans toucher aux clés.
    static func generatedID(serial: Int) -> String {
        serial < 10 ? "slot0\(serial)" : "slot\(serial)"
    }

    /// Le numéro d’ordre contenu dans un identifiant généré, sinon nil.
    static func serial(inID id: String) -> Int? {
        guard id.hasPrefix("slot") else { return nil }
        return Int(id.dropFirst(4))
    }

    // MARK: - Nom

    /// Nom sans espaces superflus ; nil si vide (le nom par défaut du type d’heure s’applique).
    public static func normalizedName(_ raw: String?) -> String? {
        guard let trimmed = raw?.trimmingCharacters(in: .whitespacesAndNewlines),
              !trimmed.isEmpty else { return nil }
        return trimmed
    }

    // MARK: - Copie

    /// Même slot sous un autre identifiant, actif : sert à la duplication.
    func duplicated(id newID: String) -> ClockSlot {
        ClockSlot(id: newID, name: name, timeType: timeType, isActive: true,
                  designID: designID, handsID: handsID, variantID: variantID, place: place)
    }

    // MARK: - Codable (champs facultatifs décodables)

    private enum CodingKeys: String, CodingKey {
        case id, name, timeType, isActive, designID, handsID, variantID, place
    }

    /// Les champs absents prennent leur valeur par défaut. Un identifiant vide ou un type d’heure
    /// inconnu fait échouer le décodage du slot (la liste l’écarte, voir `ClockSlotList`).
    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let id = try container.decode(String.self, forKey: .id)
        guard !id.isEmpty else {
            throw DecodingError.dataCorruptedError(forKey: .id, in: container,
                                                   debugDescription: "Empty slot identifier")
        }
        let rawType = try container.decode(String.self, forKey: .timeType)
        guard let timeType = TimeType(rawValue: rawType) else {
            throw DecodingError.dataCorruptedError(forKey: .timeType, in: container,
                                                   debugDescription: "Unknown time type ‘\(rawType)’")
        }
        self.init(id: id,
                  name: try container.decodeIfPresent(String.self, forKey: .name),
                  timeType: timeType,
                  isActive: try container.decodeIfPresent(Bool.self, forKey: .isActive) ?? true,
                  designID: try container.decodeIfPresent(String.self, forKey: .designID)
                      ?? ClockSlot.defaultDesignID,
                  handsID: try container.decodeIfPresent(String.self, forKey: .handsID),
                  variantID: try container.decodeIfPresent(String.self, forKey: .variantID)
                      ?? ClockSlot.defaultVariantID,
                  place: try container.decodeIfPresent(PlaceRecord.self, forKey: .place))
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encodeIfPresent(name, forKey: .name)
        try container.encode(timeType.rawValue, forKey: .timeType)
        try container.encode(isActive, forKey: .isActive)
        try container.encode(designID, forKey: .designID)
        try container.encodeIfPresent(handsID, forKey: .handsID)
        try container.encode(variantID, forKey: .variantID)
        try container.encodeIfPresent(place, forKey: .place)
    }
}
