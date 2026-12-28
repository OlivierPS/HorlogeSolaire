//
//  SlotLookTests.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 27.12.2026.
//

import Foundation
import Testing
import SolarCore
@testable import HorlogeSolaire

@MainActor
struct SlotLookTests {

    /// Fournit des UserDefaults isolés, supprimés à la fin du test.
    private func withDefaults(_ body: (UserDefaults) -> Void) {
        let name = "test.SlotLook.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        defer { defaults.removePersistentDomain(forName: name) }
        body(defaults)
    }

    private func makeSlot(_ serial: Int, _ type: TimeType) -> ClockSlot {
        ClockSlot(id: String(format: "slot%02d", serial), timeType: type)
    }

    private let sample = SlotSettingsSnapshot(values: [
        PrefKey.handStyle: .string("breguet"),
        PrefKey.dialBackground: .string("dark"),
        PrefKey.dayNight: .string("background"),
        PrefKey.cycleHours: .int(24),
        PrefKey.zeroPosition: .string("top"),
        PrefKey.twoHands: .bool(true),
        PrefKey.ringVisibility: .string("always"),
        PrefKey.ringTransitionDuration: .int(60),
        PrefKey.ringGolden: .bool(false),
        PrefKey.ringUpTo: .string("astronomical"),
        PrefKey.nightStartsAt: .string("nautical"),
        DialDisplay.keyBase: .int(DialDisplay([.readout, .place]).rawValue)
    ])

    // MARK: - Clés et valeurs par défaut

    @Test func keysFollowTheSlotSchema() {
        let latin = makeSlot(3, .latin)
        #expect(DialLook.key(PrefKey.ringVisibility, for: latin) == "ring.mode.slot03")
        #expect(DialLook.key(PrefKey.nightStartsAt, for: latin) == "night.startsAt.slot03")
        #expect(DialDisplay.key(for: latin) == "display.options.slot03")
    }

    @Test func emptyDefaultsGiveTheDefaultLookAndTheFirstLaunchDisplayOfTheTimeType() {
        withDefaults { d in
            let expected = DialLook(handStyle: .dauphine, dialBackground: PrefDefault.dialBackground,
                                    dayNight: PrefDefault.dayNight, cycleHours: .twelve,
                                    zeroPosition: .bottom, twoHands: false)
            for slot in ClockSlotList.initial().slots {
                #expect(DialLook.stored(for: slot, defaults: d) == expected, "\(slot.id)")
                #expect(DialDisplay.stored(for: slot, defaults: d) == DialDisplay.firstLaunch(for: slot.timeType),
                        "\(slot.id)")
            }
        }
    }

    // MARK: - Lecture

    @Test func everyInventoryBaseIsReadBackForASlot() {
        withDefaults { d in
            let slot = makeSlot(7, .meanSolar)
            SlotSettingsKeys.apply(sample, suffix: slot.id, defaults: d)
            let expected = DialLook(
                handStyle: .breguet, dialBackground: .dark, dayNight: .background,
                cycleHours: .twentyFour, zeroPosition: .top, twoHands: true,
                ring: SkyRingConfig(visibility: .always, transitionDuration: .sixtyMinutes,
                                    showsGoldenHour: false, upTo: .astronomical),
                nightStart: .nautical)
            #expect(DialLook.stored(for: slot, defaults: d) == expected)
            #expect(DialDisplay.stored(for: slot, defaults: d) == [.readout, .place])
        }
    }

    @Test func slotsOfTheSameTimeTypeAreIndependent() {
        withDefaults { d in
            let first = makeSlot(3, .latin)
            let second = makeSlot(5, .latin)
            d.set(24, forKey: DialLook.key(PrefKey.cycleHours, for: second))
            d.set(5, forKey: DialDisplay.key(for: second))
            #expect(DialLook.stored(for: first, defaults: d).cycleHours == .twelve)
            #expect(DialLook.stored(for: second, defaults: d).cycleHours == .twentyFour)
            #expect(DialDisplay.stored(for: first, defaults: d) == DialDisplay.firstLaunch(for: .latin))
            #expect(DialDisplay.stored(for: second, defaults: d).rawValue == 5)
        }
    }

    @Test func oldKeysAreNotReadForASlot() {
        withDefaults { d in
            let latin = makeSlot(3, .latin)
            d.set(24, forKey: PrefKey.cycleHours)
            d.set(24, forKey: DialLook.key(PrefKey.cycleHours, for: .latin))
            d.set(5, forKey: DialDisplay.key(for: .latin))
            d.set(true, forKey: DisplayKey.showReadout)
            #expect(DialLook.stored(for: latin, defaults: d).cycleHours == .twelve)
            #expect(DialDisplay.stored(for: latin, defaults: d) == DialDisplay.firstLaunch(for: .latin))
        }
    }

    @Test func invalidValuesFallBackToTheDefaults() {
        withDefaults { d in
            let legal = makeSlot(4, .legal)
            d.set("sometimes", forKey: DialLook.key(PrefKey.ringVisibility, for: legal))
            d.set(45, forKey: DialLook.key(PrefKey.ringTransitionDuration, for: legal))
            d.set("midnight", forKey: DialLook.key(PrefKey.nightStartsAt, for: legal))
            d.set("yes", forKey: DialLook.key(PrefKey.twoHands, for: legal))
            let look = DialLook.stored(for: legal, defaults: d)
            #expect(look.ring == SkyRingConfig.standard)
            #expect(look.nightStart == .sunriseSunset)
            #expect(!look.twoHands)
        }
    }

    @Test func layoutDependsOnTheTimeTypeOfTheSlot() {
        let look = DialLook(handStyle: .dauphine, dialBackground: .light, dayNight: .symbol,
                            cycleHours: .twentyFour, zeroPosition: .top, twoHands: true)
        let solar = look.layout(for: makeSlot(1, .trueSolar))
        let latin = look.layout(for: makeSlot(3, .latin))
        #expect(solar == look.layout(for: .trueSolar))
        #expect(latin == look.layout(for: .latin))
        #expect(solar.minuteHand)
        #expect(!latin.minuteHand)
    }

    // MARK: - Même résultat qu’avant la migration

    /// Après la migration, lire un slot donne exactement ce que donnait la lecture par type d’heure
    /// (clé du type, repli sur la clé globale, anciens affichages globaux) : l’horloge ne change pas.
    @Test func afterTheMigrationASlotReadsLikeItsOldTimeType() {
        withDefaults { d in
            d.set(24, forKey: DialLook.key(PrefKey.cycleHours, for: .latin))
            d.set("top", forKey: DialLook.key(PrefKey.zeroPosition, for: .latin))
            d.set("breguet", forKey: PrefKey.handStyle)
            d.set("always", forKey: DialLook.key(PrefKey.ringVisibility, for: .legal))
            d.set(true, forKey: DialLook.key(PrefKey.twoHands, for: .meanSolar))
            d.set("dark", forKey: PrefKey.dialBackground)
            d.set("civil", forKey: DialLook.key(PrefKey.nightStartsAt, for: .trueSolar))
            d.set(5, forKey: DialDisplay.key(for: .latin))
            d.set(true, forKey: DisplayKey.showReadout)
            SlotsMigration.run(d)
            let list = ClockSlotStorage.loadList(d)
            #expect(list != nil)
            for slot in list?.slots ?? [] {
                #expect(DialLook.stored(for: slot, defaults: d) == DialLook.stored(for: slot.timeType, defaults: d),
                        "\(slot.id)")
                #expect(DialDisplay.stored(for: slot, defaults: d) == DialDisplay.stored(for: slot.timeType, defaults: d),
                        "\(slot.id)")
            }
        }
    }

    // MARK: - Début de la nuit et latin

    private let zurich = TimeZone(identifier: "Europe/Zurich")!

    /// Lausanne, le 21 décembre 2026, 17:45 : le Soleil est couché depuis environ une heure,
    /// entre la fin du crépuscule civil et celle du crépuscule nautique.
    private var eveningInstant: Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zurich
        let parts = DateComponents(year: 2026, month: 12, day: 21, hour: 17, minute: 45)
        return calendar.date(from: parts)!
    }

    private func phase(of slot: ClockSlot, nightStart: NightStart) -> DialPhase? {
        let input = ClockInput(instant: eveningInstant, longitudeDeg: 6.6323, latitudeDeg: 46.5197,
                               timeZone: zurich, timeType: slot.timeType)
        let state = ClockCalculator.state(for: input)
        return DialPhase.resolve(state: state, input: input, startsAt: nightStart)
    }

    /// Le réglage enregistré est conservé pour un slot latin, mais le calcul l’ignore :
    /// la bascule jour/nuit suit toujours le lever et le coucher du Soleil.
    @Test func nightStartsAtIsStoredButIgnoredForALatinSlot() {
        withDefaults { d in
            let latin = makeSlot(3, .latin)
            d.set("astronomical", forKey: DialLook.key(PrefKey.nightStartsAt, for: latin))
            let stored = DialLook.stored(for: latin, defaults: d).nightStart
            #expect(stored == .astronomical, "la valeur est conservée")
            let ignored = phase(of: latin, nightStart: stored)
            let sunset = phase(of: latin, nightStart: .sunriseSunset)
            #expect(ignored == sunset)
            #expect(ignored == .night)
        }
    }

    @Test func nightStartsAtStillAppliesToOtherSlots() {
        let solar = makeSlot(1, .trueSolar)
        let atSunset = phase(of: solar, nightStart: .sunriseSunset)
        let astronomical = phase(of: solar, nightStart: .astronomical)
        #expect(atSunset == .night)
        #expect(astronomical == .day, "le Soleil est encore au-dessus de −18°")
    }

    @Test func theChoiceIsOfferedForEveryTimeTypeButLatin() {
        for type in TimeType.allCases {
            #expect(type.allowsNightStartChoice == (type != .latin), "\(type)")
        }
    }
}
