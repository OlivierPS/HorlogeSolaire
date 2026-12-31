//
//  ClockSlotList.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 27.12.2026.
//

import Foundation

/// La liste ordonnée des slots. Type pur : aucune dépendance à l’interface ni aux préférences.
///
/// Invariants, garantis par chaque opération :
/// - de 1 à `maxCount` slots, aux identifiants uniques ;
/// - au moins un slot actif.
///
/// Les opérations qui les violeraient sont refusées (`false` ou `nil`) et ne changent rien.
/// Les identifiants des nouveaux slots viennent d’un compteur qui ne recule jamais : l’identifiant
/// d’un slot supprimé n’est donc pas réutilisé, et ses anciennes clés de réglages ne reviennent pas.
public struct ClockSlotList: Sendable, Equatable, Codable {
    /// Plafond du nombre de slots.
    public static let maxCount = 20
    /// Version du format enregistré (voir `encode(to:)`).
    public static let schemaVersion = 1

    public private(set) var slots: [ClockSlot]
    /// Prochain numéro d’ordre pour un identifiant généré.
    public private(set) var nextSerial: Int

    // MARK: - Construction

    /// Nil si les invariants ne sont pas respectés.
    public init?(slots: [ClockSlot], nextSerial: Int = 1) {
        guard Self.isValid(slots) else { return nil }
        self.init(validSlots: slots, nextSerial: nextSerial)
    }

    private init(validSlots: [ClockSlot], nextSerial: Int) {
        self.slots = validSlots
        let used = validSlots.compactMap { ClockSlot.serial(inID: $0.id) }.max() ?? 0
        self.nextSerial = max(nextSerial, used + 1, 1)
    }

    /// Un nouvel utilisateur : un slot par type d’heure, dans l’ordre de défilement actuel
    /// (`slot01` à `slot04`), tous actifs. Le compteur repart donc à 5.
    public static func initial() -> ClockSlotList {
        let slots = TimeType.allCases.enumerated().map { pair in
            ClockSlot(id: ClockSlot.generatedID(serial: pair.offset + 1), timeType: pair.element)
        }
        return ClockSlotList(validSlots: slots, nextSerial: slots.count + 1)
    }

    private static func isValid(_ slots: [ClockSlot]) -> Bool {
        guard (1...maxCount).contains(slots.count),
              Set(slots.map(\.id)).count == slots.count,
              slots.allSatisfy({ !$0.id.isEmpty }),
              slots.contains(where: \.isActive) else { return false }
        return true
    }

    // MARK: - Lecture

    public var count: Int { slots.count }
    public var activeSlots: [ClockSlot] { slots.filter(\.isActive) }
    public var activeCount: Int { slots.reduce(0) { $0 + ($1.isActive ? 1 : 0) } }
    public var canAdd: Bool { slots.count < Self.maxCount }

    /// Le premier slot actif (il y en a toujours un).
    public var firstActive: ClockSlot { slots.first(where: \.isActive) ?? slots[0] }

    public func index(of id: String) -> Int? { slots.firstIndex { $0.id == id } }
    public func slot(id: String) -> ClockSlot? { index(of: id).map { slots[$0] } }

    // MARK: - Navigation

    /// Le slot actif suivant, en revenant au début après le dernier. S’il n’y a pas d’autre slot actif,
    /// le slot lui-même. Le slot de départ peut être inactif (il vient d’être désactivé).
    /// Un identifiant inconnu donne le premier slot actif.
    public func next(after id: String) -> ClockSlot { neighbor(of: id, step: 1) }

    /// Le slot actif précédent, en repartant de la fin avant le premier.
    public func previous(before id: String) -> ClockSlot { neighbor(of: id, step: -1) }

    private func neighbor(of id: String, step: Int) -> ClockSlot {
        guard let start = index(of: id) else { return firstActive }
        let size = slots.count
        for offset in 1...size {
            let candidate = slots[((start + step * offset) % size + size) % size]
            if candidate.isActive { return candidate }
        }
        return firstActive
    }

    // MARK: - Modification

    /// Ajoute un slot actif à la fin, avec un nouvel identifiant. Nil si le plafond est atteint.
    @discardableResult
    public mutating func add(timeType: TimeType, name: String? = nil,
                             designID: String = ClockSlot.defaultDesignID, handsID: String? = nil,
                             variantID: String = ClockSlot.defaultVariantID,
                             place: PlaceRecord? = nil) -> ClockSlot? {
        guard canAdd else { return nil }
        let slot = ClockSlot(id: allocateID(), name: name, timeType: timeType, isActive: true,
                             designID: designID, handsID: handsID, variantID: variantID, place: place)
        slots.append(slot)
        return slot
    }

    /// Supprime un slot. Refusé pour le dernier slot, pour le dernier slot actif, et pour un identifiant inconnu.
    @discardableResult
    public mutating func remove(id: String) -> Bool {
        guard slots.count > 1, let position = index(of: id) else { return false }
        if slots[position].isActive && activeCount == 1 { return false }
        slots.remove(at: position)
        return true
    }

    /// Place le slot à une nouvelle position (`newIndex` : sa position finale, de 0 à `count - 1`).
    @discardableResult
    public mutating func move(id: String, to newIndex: Int) -> Bool {
        guard let position = index(of: id), slots.indices.contains(newIndex) else { return false }
        if position != newIndex {
            let slot = slots.remove(at: position)
            slots.insert(slot, at: newIndex)
        }
        return true
    }

    /// Dépose un slot sur un autre (glisser-déposer) : le slot prend la place du slot visé. Venant d’au-dessus,
    /// il se retrouve juste après lui ; venant d’en dessous, juste avant. Les autres slots, actifs ou non, gardent
    /// leur ordre relatif : l’ordre de balayage est donc celui que montre une liste qui ne présente que les
    /// slots actifs. Déposer un slot sur lui-même est permis et ne change rien ; refusé pour un identifiant inconnu.
    @discardableResult
    public mutating func move(id: String, onto targetID: String) -> Bool {
        guard index(of: id) != nil, let target = index(of: targetID) else { return false }
        return move(id: id, to: target)
    }

    /// Active ou désactive un slot. Refusé pour désactiver le dernier slot actif et pour un identifiant inconnu.
    @discardableResult
    public mutating func setActive(_ isActive: Bool, id: String) -> Bool {
        guard let position = index(of: id) else { return false }
        if slots[position].isActive == isActive { return true }
        if !isActive && activeCount <= 1 { return false }
        slots[position].isActive = isActive
        return true
    }

    /// Renomme un slot. Un nom vide ou nil rend le nom par défaut du type d’heure.
    @discardableResult
    public mutating func rename(id: String, to name: String?) -> Bool {
        guard let position = index(of: id) else { return false }
        slots[position].name = ClockSlot.normalizedName(name)
        return true
    }

    /// Change le type d’heure d’un slot. L’identifiant, le nom, l’état d’activité, le design, les aiguilles,
    /// la variante, le lieu et les réglages enregistrés sous ses clés ne changent pas : revenir au type
    /// précédent redonne exactement le même slot. Refusé pour un identifiant inconnu.
    @discardableResult
    public mutating func setTimeType(_ timeType: TimeType, id: String) -> Bool {
        guard let position = index(of: id) else { return false }
        slots[position].timeType = timeType
        return true
    }

    /// Change le design d’un slot. L’identifiant, le nom, l’état d’activité, le type d’heure, les aiguilles,
    /// la variante, le lieu et les réglages enregistrés ne changent pas. La liste ne connaît pas le catalogue :
    /// un identifiant de design inconnu est accepté (le dessin le résout au design par défaut). Refusé pour un
    /// identifiant de design vide et pour un identifiant de slot inconnu.
    @discardableResult
    public mutating func setDesign(_ designID: String, id: String) -> Bool {
        guard !designID.isEmpty, let position = index(of: id) else { return false }
        slots[position].designID = designID
        return true
    }

    /// Change le jeu d’aiguilles d’un slot ; nil rend celui par défaut du design. Le reste du slot et ses réglages
    /// enregistrés ne changent pas. La liste ne connaît pas les jeux d’aiguilles des designs : un identifiant inconnu
    /// est accepté (le dessin le résout au jeu par défaut). Refusé pour un identifiant vide et pour un slot inconnu.
    @discardableResult
    public mutating func setHands(_ handsID: String?, id: String) -> Bool {
        guard handsID?.isEmpty != true, let position = index(of: id) else { return false }
        slots[position].handsID = handsID
        return true
    }

    /// Fixe le lieu d’un slot, ou le fait suivre Home (nil). Le lieu est copié : le changer ou le retirer des lieux
    /// mémorisés ensuite ne touche pas le slot. Refusé pour un lieu invalide et pour un identifiant inconnu.
    @discardableResult
    public mutating func setPlace(_ place: PlaceRecord?, id: String) -> Bool {
        guard let position = index(of: id) else { return false }
        let normalized = place?.normalized()
        if let normalized, !normalized.isValid { return false }
        slots[position].place = normalized
        return true
    }

    /// Duplique un slot : même type, design, aiguilles, variante, nom et lieu, nouvel identifiant,
    /// inséré juste après l’original et actif. Nil si le plafond est atteint ou si l’identifiant est inconnu.
    /// (Les réglages stockés sous les clés `<base>.<identifiant>` se copient côté app.)
    @discardableResult
    public mutating func duplicate(id: String) -> ClockSlot? {
        guard canAdd, let position = index(of: id) else { return nil }
        let copy = slots[position].duplicated(id: allocateID())
        slots.insert(copy, at: position + 1)
        return copy
    }

    /// Prochain identifiant libre ; le compteur avance et ne recule jamais.
    private mutating func allocateID() -> String {
        var serial = nextSerial
        while slots.contains(where: { $0.id == ClockSlot.generatedID(serial: serial) }) {
            serial += 1
        }
        nextSerial = serial + 1
        return ClockSlot.generatedID(serial: serial)
    }

    // MARK: - Codable (JSON, numéro de schéma)

    private enum CodingKeys: String, CodingKey {
        case schema, nextSerial, slots
    }

    /// Un slot illisible n’empêche pas de lire les autres.
    private struct Lossy<Wrapped: Decodable>: Decodable {
        let value: Wrapped?
        init(from decoder: Decoder) throws {
            value = try? Wrapped(from: decoder)
        }
    }

    /// Lecture tolérante : les champs absents prennent leur défaut, les slots illisibles ou en double
    /// sont écartés, la liste est tronquée au plafond, et un slot actif est garanti. Une liste vide
    /// donne la liste initiale. Seule une structure qui n’est pas un objet JSON fait échouer la lecture.
    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let decoded = try container.decodeIfPresent([Lossy<ClockSlot>].self, forKey: .slots) ?? []
        let serial = try container.decodeIfPresent(Int.self, forKey: .nextSerial) ?? 1
        self = Self.repaired(slots: decoded.compactMap(\.value), nextSerial: serial)
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(Self.schemaVersion, forKey: .schema)
        try container.encode(nextSerial, forKey: .nextSerial)
        try container.encode(slots, forKey: .slots)
    }

    static func repaired(slots: [ClockSlot], nextSerial: Int) -> ClockSlotList {
        var seen = Set<String>()
        var kept = slots.filter { seen.insert($0.id).inserted }
        if kept.count > maxCount { kept = Array(kept.prefix(maxCount)) }
        guard !kept.isEmpty else { return .initial() }
        if !kept.contains(where: \.isActive) { kept[0].isActive = true }
        return ClockSlotList(validSlots: kept, nextSerial: nextSerial)
    }
}
