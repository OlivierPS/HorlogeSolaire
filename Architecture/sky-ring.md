# L’anneau du ciel, le jour et la nuit

[← Sommaire de l’architecture](../ARCHITECTURE.md)

## L’anneau du ciel

Le calcul des zones réelles du ciel (heures dorées, crépuscules civil, nautique, astronomique) est séparé des choix d’affichage. `SkyZones.zone(trueMin:latDeg:declRad:)` donne toujours la zone vraie : la nuit commence sous −18°, quel que soit le réglage de l’utilisateur. `SkyRingConfig` dit ce qu’on en montre, pour chaque type d’heure. La bande du ciel de 24 h (`SkyStripCalculator`) n’est pas concernée : elle reste complète.

```
SkyRingConfig { visibility: RingVisibility,   // .never | .nearTwilight | .always
                transitionDuration: RingTransitionDuration,  // durée de la transition : .off, 10, 20, 30, 60 min
                showsGoldenHour: Bool,
                upTo: TwilightLimit }         // .noTwilight, .civil, .nautical, .astronomical
```

`SkyRingConfig` est un type pur, `Codable`, copiable. Valeurs par défaut (`.standard`) : Near twilight, transition de 30 min, heure dorée affichée, crépuscule civil.

Le calcul se fait en trois temps, tous dans SolarCore :

- `SkyTransitions.transitions(latDeg:declRad:config:)` donne les zones de transition (`SkyTransition` : début et fin, en minutes solaires vraies) de la veille, du jour et du lendemain, fusionnées quand elles se touchent (nuit blanche, Soleil de minuit).
- `SkyRingOpacity` est une fonction pure : chaque transition apparaît en fondu pendant `transitionDuration` avant son début, reste à 1 jusqu’à sa fin, puis disparaît en fondu pendant `transitionDuration`. Si deux fenêtres se chevauchent, la plus opaque l’emporte.
- `SkyRingCalculator.frame(for:input:config:isExploring:)` calcule l’opacité d’abord ; l’anneau (360 échantillons) n’est calculé que s’il sera dessiné (`SkyRingFrame`, avec `fadedRing`). Le contenu vient de `SkyRingCalculator.ring(for:input:config:isExploring:)`, dans `SkyRingCalculator+Config.swift`.

Règles :

- **Never** : aucun arc.
- **Always** : l’anneau complet sur 24 h (cadrans de 24 h) ; sur les cadrans de 12 h, la fenêtre de 12 h qui convient (voir ci-dessous).
- **Near twilight** : en temps réel, seule la transition en cours est affichée (voir les [décisions de conception](design-decisions.md)) ; le reste du temps, l’anneau est invisible.
- **Exploration** : l’anneau est toujours pleinement visible, quelle que soit la visibilité choisie.
- **Solaire légal de 12 h** : matin ou soir selon l’heure affichée.
- **Latin de 12 h** : l’anneau montre toute la phase en cours. Le jour (du lever au coucher), ce sont les deux heures dorées ; la nuit (du coucher au lever), tous les crépuscules configurés jusqu’à `upTo`. En temps réel avec Near twilight, seule la transition en cours est montrée.

## Jour et nuit du cadran

`NightStart` (`sunriseSunset`, `civil`, `nautical`, `astronomical`) est le réglage « Night starts at » : l’altitude du Soleil sous laquelle la nuit commence (`thresholdDeg` : horizon, −6°, −12°, −18°). **Il n’agit ni sur l’anneau du ciel ni sur `ClockState.isDaytime`.**

`DialPhase` (`day` ou `night`) est la version du cadran à afficher. `DialPhase.resolve(state:input:startsAt:)` rend la phase d’un instant :

- pour le latin (et dès que le réglage vaut `sunriseSunset`), la phase suit toujours `ClockState.isDaytime`, donc le lever et le coucher du Soleil ;
- pour les autres types d’heure, le jour dure tant que l’altitude du Soleil est au moins égale au seuil de `NightStart`.

`TimeType.allowsNightStartChoice` vaut faux pour le latin. La valeur enregistrée reste conservée, mais le calcul l’ignore.

Tests : `SkyRingTests`, `SkyRingConfigRingTests`, `SwitchingZeroTests`, `DialPhaseTests`.
