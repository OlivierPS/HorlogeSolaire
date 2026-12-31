# Lexique

[← Sommaire de l’architecture](../ARCHITECTURE.md)

Ce lexique fixe le vocabulaire de la version 2. La colonne « État » dit ce qui existe dans le code de `v2` et ce qui reste à faire. En cas de conflit entre ce lexique et d’anciens commentaires, le lexique prévaut.

| Terme (UI, anglais) | Terme français | Sens | État |
| --- | --- | --- | --- |
| **Dial** | Cadran | L’objet qu’on lit, comme une montre ou une horloge réelle, indépendant de l’heure qu’il affiche : un design (avec sa variante), un jeu d’aiguilles, un nombre d’aiguilles, 12 h ou 24 h et, en 24 h, la position du zéro. Le terme est aujourd’hui encore employé pour un `TimeType`. | Sens cible ; non séparé dans le code |
| **Time type** | Type d’heure | Ce que le cadran affiche : `TimeType` (`trueSolar`, `meanSolar`, `latin`, `legal`). Il combine deux axes : le système d’heures (normales ou latines) et l’échelle de temps (solaire vraie, solaire moyenne, légale). | Existe (`TimeType`) ; se change dans Look (ligne « Time type ») |
| **Slot** | Slot (emplacement) | Une entrée de la liste que l’on parcourt : un cadran, un type d’heure, l’anneau du ciel, le début de la nuit, les indications, un nom facultatif (texte libre de l’utilisateur) et un lieu facultatif. Le mot « slot » désigne tout ce qui est affiché : le cadran et ses indications complémentaires. | Existe (modèle, liste, magasin, écran, panneaux et interface de gestion) |
| **Home location** | Domicile | Le lieu de référence : celui que l’horloge affiche en temps réel hors exploration, et celui que suit un slot sans lieu propre. Identifiant du code : `PlaceMemory.main`. Ce nom remplace « Main location », plus éloigné du vocabulaire d’Apple (Plans, Météo, Maison). | Existe (`PlaceMemory.main`) ; section Home location de l’onglet Settings |
| **Saved place** | Lieu mémorisé | Un lieu nommé que l’utilisateur a gardé, pour s’y rendre d’un bouton (dix au plus, hors Home location) : `SavedPlace`, dans `PlaceList`. Se gère sur place : renommer, retirer. | Existe |
| **Slot place** | Lieu du slot | Le lieu qu’un slot affiche au repos : le sien (`ClockSlot.place`), sinon la Home location. Se fixe par « Use for this slot » pendant une exploration ; une exploration passe par-dessus sans le modifier. Le lieu du slot est marqué d’une épingle. | Existe |
| **Design** | Design | Le dessin choisi dans le catalogue (`designID`). Facultativement bitmap ou dessiné ; il déclare les mises en page qu’il supporte (12 h ou 24 h, nombre d’aiguilles, positions du zéro). | `designID` stocké dans le slot (champ `reference` des préréglages) ; le catalogue (`DialDesignCatalog`) contient `classic00` (clair, variante nuit) et `classic01` (foncé) ; le cadran dessine le design du slot (`designID`), que le sélecteur « Design » du panneau Look change (`ClockSlotStore.setDesign`) |
| **Hands** | Aiguilles | Le jeu d’aiguilles (`handsID`, `nil` = jeu par défaut du design). À distinguer du nombre d’aiguilles (une ou deux), qui relève de la mise en page du cadran. Remplacera `HandStyle` (`clock.handStyle`). | `handsID` stocké dans le slot ; ignoré par le dessin (`HandStyle` reste en usage) |
| **Variant** | Variante | Le jeu de couleurs de jour d’un design (`variantID`). | `variantID` stocké dans le slot ; ignoré par le dessin |
| **Night variant** | Variante nuit | La contrepartie facultative de la variante pour la nuit ; elle n’a pas d’identifiant propre. Elle s’affiche quand `DialPhase` vaut `night`. Règle de repli quand elle manque : on reste sur la variante de jour, sans modification. | Phase : existe (`DialPhase`) ; variante : à venir |
| **Hours** | Heures (12 h ou 24 h) | Le réglage du nombre d’heures du tour de cadran : `CycleHours`, `DialLook.cycleHours`. À ne pas confondre avec les heures latines (*Latin hours*). | Existe |
| **Zero position** | Position du zéro | L’origine de l’échelle : `ZeroPosition`. | Existe |
| **Preset** | Préréglage | Une copie de réglages appliquée à la création d’un slot, sans lien durable : type d’heure, référence du cadran, aiguilles, variante et tous les réglages du slot, sauf le lieu. Le nom du préréglage devient le nom initial du slot. Six sont livrés avec l’app (`SlotPresets.json`) ; l’utilisateur n’en crée pas (« Duplicate » en tient lieu). À ne pas confondre avec les presets de dates et d’heures d’Explore. | Existe (`SlotPreset`, menu « New ») ; voir `presets.md` |
| **Night starts at** | Début de la nuit | `NightStart` : l’instant où l’indicateur jour/nuit et la version du cadran passent à la nuit. N’agit ni sur l’anneau ni sur `ClockState.isDaytime`. Absent de l’interface et ignoré par le code pour le latin. | Existe |
| **Sky ring** | Anneau du ciel | L’anneau de zones colorées (heure dorée, crépuscules) autour du cadran : `SkyRingConfig`, `SkyRingCalculator`. | Existe |
| **Sky strip** | Bande du ciel | La bande de 24 h sous le cadran (`SkyStripCalculator`, `DialDisplay.skyStrip`). Toujours complète ; indépendante de l’anneau. | Existe |
| **Additional information** | Informations complémentaires | Les indications autour du cadran (titre du slot, lecture numérique, heure légale, date, condition du ciel, lieu, bande du ciel), réglées pour chaque slot (la trotteuse, elle, se règle dans la section Dial) : `DialDisplay`. Section de Look. | Existe |
| **Transition duration** | Durée de la transition | `RingTransitionDuration` : la durée du fondu d’apparition et de disparition de l’anneau en Near twilight (clé `ring.margin`). | Existe |

Le mot « slot » a aussi servi pour les mémoires de lieux (`PlaceMemory`, du temps des cinq mémoires) : le nom du test `PlaceMemorySlotsTests` en garde la trace. Dans ce document et dans le code récent, « slot » ne désigne que `ClockSlot`.

Règle de vocabulaire de l’interface : ce qui est affiché (le cadran et ses indications complémentaires) s’appelle un **slot**, jamais « clock » ni « horloge ». Seule l’exploration emploie ce mot, dans son sens propre (« Changing the time freezes the clock »). Le nom d’un slot n’est pas une information de l’app : c’est un texte libre, dont l’utilisateur garde la cohérence (voir [Gérer les slots dans l’interface](conventions.md)).

Mots de l’anneau : **Show ring** (`RingVisibility` : Never, Near twilight, Always), **Golden hour** (`showsGoldenHour`) et **Up to** (`TwilightLimit`, le crépuscule le plus sombre affiché).
