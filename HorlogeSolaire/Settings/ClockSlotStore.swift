//
//  ClockSlotStore.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 27.12.2026.
//

import Foundation
import Observation
import SolarCore

/// Lecture et écriture de la liste des slots dans `UserDefaults`. Sans acteur : le magasin
/// et les tests s’en servent. La liste tient dans une seule clé, en JSON
/// (avec son numéro de schéma, voir `ClockSlotList`) ; le slot affiché est dans une autre.
enum ClockSlotStorage {
    static let listKey = "slots.list"
    static let currentKey = "slots.current"

    /// La liste enregistrée, ou nil si elle est absente ou illisible.
    static func loadList(_ defaults: UserDefaults) -> ClockSlotList? {
        guard let data = defaults.data(forKey: listKey) else { return nil }
        return try? JSONDecoder().decode(ClockSlotList.self, from: data)
    }

    static func save(_ list: ClockSlotList, currentID: String, in defaults: UserDefaults) {
        if let data = try? JSONEncoder().encode(list) {
            defaults.set(data, forKey: listKey)
        }
        defaults.set(currentID, forKey: currentKey)
    }

    /// Le slot à afficher d’après l’identifiant enregistré : lui-même s’il existe et est actif,
    /// le suivant actif s’il est désactivé, le premier actif s’il est absent ou inconnu.
    static func resolveCurrent(savedID: String?, in list: ClockSlotList) -> ClockSlot {
        guard let savedID, let slot = list.slot(id: savedID) else { return list.firstActive }
        return slot.isActive ? slot : list.next(after: savedID)
    }
}

/// Le magasin des slots : la liste, gardée en mémoire (elle est lue une fois, au lancement, et
/// jamais relue ensuite), et le slot affiché. Chaque modification est écrite d’un seul coup.
/// Le calcul de chaque seconde ne lit que `currentSlot` : ni liste à décoder, ni clé à relire.
///
/// Un seul acteur : le principal, comme l’interface.
@MainActor
@Observable
final class ClockSlotStore {
    private(set) var list: ClockSlotList
    private(set) var currentID: String
    @ObservationIgnored private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        let loaded = ClockSlotStorage.loadList(defaults) ?? .initial()
        let saved = defaults.string(forKey: ClockSlotStorage.currentKey)
        self.list = loaded
        self.currentID = ClockSlotStorage.resolveCurrent(savedID: saved, in: loaded).id
    }

    // MARK: - Lecture

    /// Le slot affiché.
    var currentSlot: ClockSlot { list.slot(id: currentID) ?? list.firstActive }
    /// Le slot actif suivant, avec retour au début. Le slot affiché s’il n’y en a pas d’autre.
    var nextSlot: ClockSlot { list.next(after: currentID) }
    /// Le slot actif précédent, avec retour à la fin.
    var previousSlot: ClockSlot { list.previous(before: currentID) }
    var activeCount: Int { list.activeCount }

    // MARK: - Navigation

    /// Affiche un slot actif. Sans effet pour un identifiant inconnu, un slot inactif ou le slot déjà affiché.
    func select(_ id: String) {
        guard id != currentID, let slot = list.slot(id: id), slot.isActive else { return }
        currentID = id
        persist()
    }

    // MARK: - Modification (chaque opération refusée par la liste ne change rien)

    @discardableResult
    func add(timeType: TimeType, name: String? = nil) -> ClockSlot? {
        var updated = list
        guard let slot = updated.add(timeType: timeType, name: name) else { return nil }
        commit(updated, successor: nil)
        return slot
    }

    /// Crée un slot d’après un préréglage : même type d’heure, même référence de cadran (design), mêmes
    /// aiguilles et même variante, puis une copie de ses réglages (aucun lien durable). Le nom est celui
    /// du préréglage dans `language`, à défaut en anglais. Le lieu reste vide : le slot suit la Home location.
    /// Sans effet (nil) au plafond du nombre de slots : aucun réglage n’est écrit.
    @discardableResult
    func add(preset: SlotPreset, language: String? = Bundle.main.preferredLocalizations.first) -> ClockSlot? {
        var updated = list
        guard let slot = updated.add(timeType: preset.timeType,
                                     name: preset.title(forLanguage: language),
                                     designID: preset.reference,
                                     handsID: preset.hands,
                                     variantID: preset.variant ?? ClockSlot.defaultVariantID) else { return nil }
        SlotSettingsKeys.apply(preset.settings, suffix: slot.id, defaults: defaults)
        commit(updated, successor: nil)
        return slot
    }

    /// Duplique un slot et copie ses réglages enregistrés sous les clés du nouveau slot.
    @discardableResult
    func duplicate(id: String) -> ClockSlot? {
        var updated = list
        guard let copy = updated.duplicate(id: id) else { return nil }
        SlotSettingsKeys.copy(from: id, to: copy.id, defaults: defaults)
        commit(updated, successor: nil)
        return copy
    }

    /// Supprime un slot et ses réglages enregistrés. Si c’était le slot affiché, le suivant actif s’affiche.
    @discardableResult
    func remove(id: String) -> Bool {
        let successor = list.next(after: currentID).id
        var updated = list
        guard updated.remove(id: id) else { return false }
        SlotSettingsKeys.remove(suffix: id, defaults: defaults)
        commit(updated, successor: successor)
        return true
    }

    @discardableResult
    func move(id: String, to newIndex: Int) -> Bool {
        mutate { $0.move(id: id, to: newIndex) }
    }

    /// Dépose un slot sur un autre (glisser-déposer) : voir `ClockSlotList.move(id:onto:)`.
    @discardableResult
    func move(id: String, onto targetID: String) -> Bool {
        mutate { $0.move(id: id, onto: targetID) }
    }

    /// Active ou désactive un slot. Si le slot affiché est désactivé, le suivant actif s’affiche.
    @discardableResult
    func setActive(_ isActive: Bool, id: String) -> Bool {
        mutate { $0.setActive(isActive, id: id) }
    }

    @discardableResult
    func rename(id: String, to name: String?) -> Bool {
        mutate { $0.rename(id: id, to: name) }
    }

    /// Un design remplacé par un autre parce qu’il ne sait pas afficher le nouveau type d’heure du slot.
    struct DesignReplacement: Equatable {
        let from: String
        let to: String
    }

    /// Le résultat de `changeTimeType`.
    struct TimeTypeChange: Equatable {
        let applied: Bool
        let replacement: DesignReplacement?
    }

    /// Change le type d’heure d’un slot ; ses réglages enregistrés restent sous ses clés. Le design du slot est gardé
    /// s’il sait afficher le nouveau type au tour de cadran du slot ; sinon il est remplacé par le design par défaut de
    /// ce type (`DialDesignCatalog.replacementID`), dans la même écriture. Le résultat dit si le design a été remplacé,
    /// pour que l’interface en informe l’utilisateur.
    func changeTimeType(_ timeType: TimeType, id: String) -> TimeTypeChange {
        var replacement: DesignReplacement?
        let applied = mutate { list in
            guard let slot = list.slot(id: id), list.setTimeType(timeType, id: id) else { return false }
            let cycleHours = DialLook.stored(for: slot, defaults: defaults).cycleHours
            if let to = DialDesignCatalog.replacementID(for: slot.designID, timeType: timeType, cycleHours: cycleHours) {
                list.setDesign(to, id: id)
                replacement = DesignReplacement(from: slot.designID, to: to)
            }
            return true
        }
        return TimeTypeChange(applied: applied, replacement: replacement)
    }

    /// Comme `changeTimeType`, pour qui n’a pas besoin de savoir si le design a été remplacé.
    @discardableResult
    func setTimeType(_ timeType: TimeType, id: String) -> Bool {
        changeTimeType(timeType, id: id).applied
    }

    /// Change le design d’un slot ; ses réglages enregistrés restent sous ses clés.
    @discardableResult
    func setDesign(_ designID: String, id: String) -> Bool {
        mutate { $0.setDesign(designID, id: id) }
    }

    /// Change le jeu d’aiguilles d’un slot (nil : celui par défaut du design) ; ses réglages enregistrés restent sous ses clés.
    @discardableResult
    func setHands(_ handsID: String?, id: String) -> Bool {
        mutate { $0.setHands(handsID, id: id) }
    }

    /// Fixe le lieu d’un slot, ou le fait suivre Home (nil) ; ses réglages enregistrés ne changent pas.
    @discardableResult
    func setPlace(_ place: PlaceRecord?, id: String) -> Bool {
        mutate { $0.setPlace(place, id: id) }
    }

    // MARK: - Interne

    private func mutate(_ change: (inout ClockSlotList) -> Bool) -> Bool {
        let successor = list.next(after: currentID).id
        var updated = list
        guard change(&updated) else { return false }
        commit(updated, successor: successor)
        return true
    }

    /// Adopte la nouvelle liste. Le slot affiché reste actif : sinon, on passe au `successor`
    /// (calculé avant la modification), à défaut au suivant actif.
    private func commit(_ updated: ClockSlotList, successor: String?) {
        list = updated
        if list.slot(id: currentID)?.isActive != true {
            if let successor, list.slot(id: successor)?.isActive == true {
                currentID = successor
            } else {
                currentID = list.next(after: currentID).id
            }
        }
        persist()
    }

    private func persist() {
        ClockSlotStorage.save(list, currentID: currentID, in: defaults)
    }
}
