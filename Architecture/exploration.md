# L’exploration

[← Sommaire de l’architecture](../ARCHITECTURE.md)

L’onglet Explore de Settings (`ExploreSettings`) change ce que l’horloge affiche sans toucher aux réglages du slot : le lieu (`exploration`) et la date et l’heure (`timeExploration`) sont temporaires, tenus par `ClockScreen`, et jamais enregistrés. L’onglet a deux sections ouvrables, Place (`PlaceSettings`, voir [Les lieux](places.md)) et Time (`TimeSettings`). Toutes deux sont fermées au départ, et une seule est ouverte à la fois (voir « Accordéon » dans [L’écran principal](clock-screen.md)). Fermée, une section signale une exploration en cours : le nom du lieu, en or, ou l’icône `calendar.badge.clock`.

## Le lieu exploré

L’exploration d’un lieu est un calque temporaire posé sur le lieu du slot (`slot.resolvedPlace(home:)`, voir [Les lieux](places.md)) : elle ne modifie pas le slot. Home est un lieu comme un autre : s’y rendre pendant une exploration la continue. On en sort par « Back to slot place », sous l’horloge ; « Use for this slot » y apparaît quand le lieu exploré n’est pas celui du slot, et en fait son lieu. « Add to places », dans le message d’exploration, mémorise un lieu exploré nommé.

## Le temps exploré

`TimeExploration` porte `wall` (année, mois, jour, heure et minute, lus en UTC : la même heure murale vaut dans le fuseau de n’importe quel lieu) et `timeFixed`.

- Changer la date laisse l’horloge tourner : seule la date compte, l’heure suit l’horloge du lieu affiché.
- Changer l’heure la fige (`timeFixed` vrai) : la date et l’heure sont alors l’heure légale du lieu affiché.
- Quand tout est revenu à la valeur par défaut (aujourd’hui, horloge qui tourne), il n’y a plus d’exploration (`isDefault`, `timeExploration` nil).

`TimeSettings` reçoit le fuseau du lieu affiché (`timeZone`, venu de `ClockScreen.activePlace`, pour savoir ce qu’est « aujourd’hui ») et le lieu affiché (`place`, soit `exploration ?? slotPlace`, où `slotPlace` est le lieu du slot, fourni par `ExploreSettings`).

## La section Time

De haut en bas, chaque bouton est sous le sélecteur qu’il modifie.

| Sélecteur | Boutons | Effet |
| --- | --- | --- |
| Date | Presets, Today | Presets : un jour à venir ; Today : le jour d’aujourd’hui (grisé le jour même) |
| Legal time | Presets, Current time | Presets : une heure légale ou un repère solaire ; Current time : l’horloge repart (grisé tant qu’elle tourne) |

Selon la largeur, les deux boutons d’une rangée s’affichent avec leur icône, puis sans icône, puis l’un sous l’autre (`ViewThatFits`). Les deux menus ont un libellé d’accessibilité distinct : « Date presets » et « Time presets ».

## Presets de dates

- Le menu part d’**aujourd’hui** (la date réelle dans le fuseau de référence), et non de la date choisie : il reste stable quand on navigue dans le temps. Il couvre les **douze mois suivants**, aujourd’hui compris, sur l’année courante et la suivante (`isUpcoming`), dans l’ordre chronologique.
- Section « Solstices & equinoxes » : les quatre événements de `Season`.
- Section « Equation of time » : les huit points remarquables de `EquationOfTimePoints` (quatre zéros et quatre extrema) ; les points d’inflexion sont écartés.
- Un preset ne change que la **date** : l’heure n’est pas touchée, et l’horloge continue de tourner si elle tournait. Le jour d’un solstice ou d’un équinoxe est celui du fuseau de référence. Le libellé du menu donne la date, avec l’année, et non l’heure de l’événement.
- La règle de sélection est dans `TimeSettings` (`dayNumber`, `isUpcoming`, `upcomingSeasons`, `upcomingEotPoints`) et n’a pas de test ; elle pourra passer dans SolarCore (voir [CHANTIERS.md](../CHANTIERS.md)).

## Presets d’heures et DayEvents

`DayEvents.make(year:month:day:place:)` (SolarCore, `Calculation/DayEvents.swift`) donne, pour un jour civil dans le fuseau d’un lieu, quatre repères en heure légale (minutes depuis 00:00, de 0 à 1439) : minuit solaire, lever, midi solaire et coucher. Lever et coucher sont nil sans latitude, ou quand le Soleil ne se lève pas ou ne se couche pas ce jour-là. Un lieu invalide donne nil.

- **Calcul** : un `ClockInput` de type d’heure `.legal` à midi légal du jour ; lever et coucher sont `ClockState.sunriseMin` et `sunsetMin`, arrondis à la minute comme dans Details (le preset et le panneau Details donnent donc la même minute) ; le midi solaire est `720 − (heure vraie − heure légale)` et le minuit solaire `−(heure vraie − heure légale)`.
- **Dans la journée choisie** : chaque repère est ramené dans [0, 1440) par un modulo : le jour ne change jamais. Selon la longitude par rapport au méridien du fuseau, le minuit solaire tombe donc peu après 00:00 (Lausanne) ou peu avant 24:00 (Greenwich en hiver, Kolkata).
- **Limites** : le calcul part de l’état du Soleil à midi, ce qui laisse un écart sous la minute aux latitudes habituelles, et de quelques minutes près des limites du jour et de la nuit polaires ; les deux jours de changement d’heure, le minuit solaire peut être décalé d’une heure.

Le menu a deux sections.

- **Legal time** : 00:00 et 12:00. 06:00 s’y ajoute quand il n’y a pas de lever, 18:00 quand il n’y a pas de coucher.
- **Sun** : Solar midnight, Sunrise, Solar noon et Sunset, dans l’ordre de la journée, chacun suivi de son heure légale. Le minuit solaire est donc le premier ou le dernier selon le lieu.

Choisir un preset fixe l’heure (`settingTime(from:)`) : l’horloge se fige, la date n’est pas touchée. Les heures s’affichent dans le format de la langue de l’utilisateur. Le menu se recalcule quand la date choisie ou le lieu affiché changent ; ce calcul n’a pas lieu chaque seconde.

## Le panneau « détails » d’exploration

Pendant une exploration (lieu ou temps), le bouton ⓘ, toujours affiché et teinté en or, ouvre `ExplorationDetailsPanel` au-dessus de Settings : on le consulte sans quitter l’onglet Explore. Il n’apparaît jamais de lui-même, et se referme quand une exploration commence ou se termine (voir [L’écran principal](clock-screen.md)).

Ses valeurs sont dans `ExplorationDetails` (SolarCore, `Calculation/ExplorationDetails.swift`), assemblé par `ExplorationDetails.make(details:events:)` à partir de `TimeDetails` (l’instant affiché : écart vrai − légal, hauteur du Soleil, durée des heures latines, état du Soleil) et de `DayEvents` (le jour civil de l’instant affiché, dans le fuseau du lieu affiché : midi solaire, lever et coucher, déjà en heure légale et arrondis comme les presets d’heures). La durée du jour est le coucher moins le lever, tels qu’affichés, et celle de la nuit complète les 24 h : les trois valeurs restent cohérentes. Le Soleil du jour est `.regular`, `.polarDay`, `.noSunrise` ou `.unknown` (sans latitude).

Six lignes, de la plus essentielle à la plus anecdotique : Solar noon (legal time) ; True solar − legal ; Sun altitude ; Sunrise / sunset (legal time) ; Day / night length ; Latin hour duration (day / night). `ExplorationDetailsPanel` retient la première variante de `ViewThatFits(in: .vertical)` qui tient dans la hauteur proposée, de six lignes à une : moins de lignes plutôt qu’un défilement.

## Tests

`DayEventsTests` (SolarCore) : Greenwich au solstice d’hiver (lever, coucher, midi et minuit solaires), symétrie du lever et du coucher et heure d’été à Lausanne, minuit solaire avant 24:00 à Kolkata, absence de lever et de coucher à Tromsø aux deux solstices, lieu sans latitude, lieu invalide.

`ExplorationDetailsTests` (SolarCore) : Greenwich au solstice de décembre (midi solaire, écart d’environ +2 min, jour d’environ 7 h 49, jour plus nuit égal 24 h), durée des heures latines, nuit et jour polaires à Tromsø, lieu sans latitude.
