# Le type d’heure et la mise en page

[← Sommaire de l’architecture](../ARCHITECTURE.md)

## Quatre types d’heure, deux mises en page

`TimeType` (ex-`DialKind`) compte quatre cas, dans l’ordre de défilement : `trueSolar`, `meanSolar`, `latin`, `legal`. Les valeurs brutes (`rawValue`) forment les suffixes des clés de préférences : elles ne changent jamais.

Un type d’heure se déduit de trois propriétés : `style` (`.solar` ou `.latinIndex`), `solarMode` (`.trueTime` ou `.meanTime`) et `usesLegalTime`. Elles recouvrent deux axes distincts :

- le système d’heures : normales (`.solar`) ou latines (`.latinIndex`) ;
- l’échelle de temps : solaire vraie, solaire moyenne ou légale. Le type latin utilise le temps solaire vrai (`solarMode` vaut `.trueTime`, `usesLegalTime` est faux).

Le passage de 12 h à 24 h n’est **pas** un type d’heure de plus : c’est une mise en page (`DialLayout`), choisie séparément pour chaque type d’heure. Ce choix évite de doubler la liste, et chaque type garde ses propres réglages.

```
DialLayout { cycleHours: .twelve | .twentyFour,
             zeroPosition: ZeroPosition?,   // nil = origine habituelle
             minuteHand: Bool }             // solaire 24 h : deux aiguilles
```

`ClockInput.init(…timeType:layout:)` (dans `ClockInput+TimeType.swift`) traduit un type d’heure et sa mise en page en un `ClockInput` complet.

## Origine de l’échelle

`ZeroPosition` (`top`, `right`, `bottom`, `left`, `switching`) donne l’origine de l’échelle (angle 0° en haut, sens horaire). `ClockInput.resolvedZeroPosition` donne la valeur effective, et `ClockState.originDeg` l’angle effectif.

| Type d’heure | 12 h | 24 h |
| --- | --- | --- |
| Solaire et légal | 12 en haut | 00:00 en bas (midi en haut) ; au choix en haut ou en bas |
| Latin | Heure 0 en bas ; au choix en haut, en bas ou « switching » | Lever à gauche, midi en haut ; imposé |

`TimeType.allowsZeroPositionChoice(cycleHours:)` dit où ce choix est proposé : le latin de 12 h et les solaires de 24 h. `TimeType.allowsTwoHandsChoice(cycleHours:)` dit où le nombre d’aiguilles est un choix : les solaires de 24 h. Un solaire de 12 h a aujourd’hui toujours deux aiguilles ; le latin n’a qu’un index. Ces deux règles décrivent le dessin de la version 1, pas une limite voulue du modèle : seul le latin impose une seule aiguille (voir [Décisions de conception](design-decisions.md)).

## Le zéro « switching »

Il est réservé au latin de 12 h. L’heure 0 est en bas tant que le Soleil est levé (τ < 12) et en haut tant qu’il est couché : midi reste en haut et minuit en bas, comme sur un solaire de 24 h. Le cadran se retourne donc de 180° au lever et au coucher.

- `ZeroPosition.switching.degrees` vaut la valeur de jour (180°). L’angle effectif dépend de l’heure : c’est `ClockState.originDeg`, calculé par `ClockCalculator.handOriginDeg(for:effectiveStyle:tau:)`.
- Partout ailleurs, `switching` est ignoré par `ClockInput.init(…timeType:layout:)`, et le sélecteur de « Zero position » ne le propose pas (`TimeType.zeroChoices(cycleHours:)`, dans SolarCore). La valeur enregistrée n’est pas touchée : un slot latin réglé sur « Switching » puis passé au solaire de 24 h garde « Switching » dans ses réglages (il revient avec le latin de 12 h), mais le sélecteur affiche la position que le calcul applique, « Bottom » (`TimeType.shownZeroPosition(stored:cycleHours:)`). Tests : `ZeroPositionChoicesTests`.
- Au repli polaire, le latin retombe sur le solaire de 12 h : 12 en haut, comme d’habitude.
- Le zéro « switching » est piloté par `ClockState.isDaytime`, qui reste purement géométrique (Soleil au-dessus ou au-dessous de l’horizon). La phase latine jour/nuit, qui décide de l’anneau, est une notion distincte (voir [« L’anneau du ciel »](sky-ring.md)).
- Tests : `SwitchingZeroTests`.

## Ce que produit le calcul

`ClockState` est l’unique source de vérité pour le dessin et pour les textes. Retenir surtout :

- `effectiveStyle` : le style réellement affiché. Aux latitudes sans lever ou coucher, le latin retombe sur `.solar`, et la mise en page (12 h ou 24 h) est conservée.
- `cycleHours`, `originDeg` : la mise en page effective, repli polaire compris.
- `hands: HandAngles` : `hourDeg` est nil quand il n’y a qu’une aiguille, dont l’angle est alors dans `minuteDeg` (latin, solaire de 24 h à une aiguille). Le dessin s’en sert pour savoir s’il y a une piste des minutes.
- `displayText` : la lecture numérique. Minuit s’écrit 24 sur un cadran de 24 h, mais la lecture reste 00:00. Les secondes viennent de `readoutText(withSeconds:)` (« HH:mm:ss »), seulement quand `isLegalTime` est vrai : l’heure légale est la seule exacte à la seconde.
- `latinHour`, `tau` : l’heure latine, avec son nom complet (`fullName`).
- `isDaytime` (géométrique), `currentZone`, `isLegalTime`.
