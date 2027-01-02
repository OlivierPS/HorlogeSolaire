# Les outils de design

[← Sommaire de l’architecture](../ARCHITECTURE.md)

Mode d’emploi, à l’usage du développeur, des outils qui servent à régler et à créer des designs de cadran : les aperçus de réglage (« tuners »), les nuanciers, les tests qui font garde-fou, et les recettes pour changer une couleur ou ajouter un design.

## Où est quoi

| Quoi | Classic | Noon et Noon Glass |
| --- | --- | --- |
| Nombres du dessin (géométrie) | `ClassicMetrics` | `NoonMetrics` (`standard`, `glass`) |
| Couleurs | `ClassicLook` (`light`, `dark`) | `NoonLook` |
| Ordre et manière de dessiner | `ClassicDesign`, `HandPainter` | `NoonDesign` |
| Jeux d’aiguilles | `ClassicHandSet` (données) | deux jeux dans `NoonMetrics` : `regular`, `long` |
| Outil de réglage | `ClassicTuner.swift` | `NoonTuner.swift` |
| Catalogue, familles, teintes | `DialDesign.swift` (`DialDesignCatalog`, `DialFamily`, `DialTone`) | idem |

Les couleurs de l’interface et des zones du ciel sont dans `Palette` ; elles ne servent à aucun design en particulier. Les outils de réglage partagent `Dial/Tuning/TunerKit.swift` (cadran zoomable, curseurs avec champ de saisie, copie du code) et n’existent qu’en `#if DEBUG`.

## Le geste de réglage

1. Ouvrir l’aperçu du tuner dans le canevas Xcode.
2. Bouger les curseurs (ou taper une valeur dans le champ) en regardant le cadran, de jour et de nuit.
3. Appuyer sur « Copy Swift code » (ou « Copy metrics code » / « Copy hands code » pour Classic).
4. Coller le résultat **à la place du bloc de valeurs retenues** du bon fichier, sans toucher au reste.
5. ⌘B, puis ⌘U : les garde-fous disent si une valeur est incohérente.
6. Commit, puis seulement ensuite l’étape suivante.

Les aperçus ne partagent pas leurs réglages : tout ce qui n’a pas été copié et collé disparaît au prochain rechargement. C’est voulu : le code collé est la seule source de vérité.

## « Noon, tuner »

Fichier : `Dial/Noon/NoonTuner.swift`. Les aperçus sont « Noon, tuner », « Noon, night, long hands », « Noon Glass, day » et « Noon Glass, night ».

- **Night** montre la variante de nuit (aiguilles « phosphorescentes »).
- **Long hands** choisit le jeu d’aiguilles montré et réglé (`regular` ou `long`).
- **Glass edge (no bezel)** change de design : allumé, il charge `NoonMetrics.glass` ; éteint, `standard`. Les valeurs non copiées sont perdues au basculement : copiez avant de changer.
- Les sections suivantes règlent les aiguilles (longueur, demi-largeur de l’épaule, position de l’épaule, queue), le pivot, le point de midi, l’anneau du ciel, le symbole, le halo et la luminosité de nuit. Avec le bord de verre, un groupe « Glass edge » règle le rayon du disque, le rayon et la largeur du liseré, l’angle de la lumière, l’opacité de pointe, le retour de lumière et l’atténuation de nuit.

Où coller : « Copy Swift code » écrit `static let standard = …` pour un cadran à lunette et `static let glass = …` pour un cadran à verre. Le nom de la première ligne dit où coller : à la place du bloc du même nom dans `NoonMetrics.swift`.

## « Classic, tuner »

Fichier : `Dial/Classic/ClassicTuner.swift`. Il y a un aperçu par mise en page : solaire 12 h, solaire 24 h à une aiguille et à deux aiguilles, latin 12 h et 24 h. Les aperçus ne partagent pas leurs réglages ; on copie le code d’un aperçu, on le colle, et les autres le voient après la reconstruction.

- « Copy metrics code » donne les valeurs de `ClassicMetrics` (lunette, filets, anneau, index, chiffres, fenêtres, symbole, pivot).
- « Copy hands code » donne la géométrie des jeux d’aiguilles.

L’en-tête de chaque fichier de valeurs dit où coller. En cas de doute, ne collez pas : relisez-le d’abord.

## Les nuanciers

`Theme/PaletteSwatches.swift` donne trois aperçus : les couleurs de l’interface et partagées, Classic clair, Classic foncé. Ils servent à comparer des teintes côte à côte après un changement. Noon et Noon Glass n’ont pas encore de nuancier : leurs couleurs sont dans `NoonLook`.

## Recettes

**Changer une couleur.** Classic : modifier la valeur OKLCH du rôle dans `ClassicLook`. Noon : `NoonLook`. Interface : `Palette`. Contrôler dans le nuancier ou le tuner, puis ⌘U (les trois snapshots légaux doivent rester inchangés si on ne les visait pas).

**Créer une variante d’un design existant (exemple : Noon Glass).**
1. Ajouter une valeur de réglage (`static let` dans les métriques) à partir du design de départ, avec ce qui change (ici le bord de verre).
2. Ajouter un cas au design (`NoonDesign.Kind`) qui donne l’identifiant, la famille, la teinte et le titre.
3. Ajouter une constante de famille (`DialFamily`) si c’est un design à part entière, et la ligne du catalogue (`DialDesignCatalog.designs`).
4. Mettre à jour les tests qui énumèrent le catalogue (ordre du menu, ensemble des familles, designs proposés par type d’heure).
5. Dans le catalogue de chaînes, marquer le titre « Don’t Translate » si c’est un nom propre.
6. Régler à l’œil avec le tuner, coller, ⌘U.

**Créer une variante de Classic.** Un autre `ClassicMetrics` (géométrie), un autre `ClassicLook` (couleurs, `look` et `nightLook` du design), éventuellement une autre liste de jeux d’aiguilles (`ClassicDesign.hands`) ; puis une ligne dans le catalogue, avec identifiant, famille, teinte et capacités.

**Ajouter un jeu d’aiguilles à Classic.** Une ligne de `ClassicHandSet.standard` (ou de la liste d’une variante) : identifiant stable à vie, titre, forme (`ClassicHandShape`) et géométrie. L’identifiant est celui de `ClockSlot.handsID`.

**Créer un design entièrement nouveau.** Un type conforme à `DialDesign` : `id` (stable à vie, jamais réutilisé), `familyID`, `toneID`, `title`, `capabilities` (types d’heure, tours de cadran, variante nuit, trotteuse, fenêtres de date), `handSets` (le premier est le défaut), `secondHandColor(variant:)` et `draw(into:model:)`. Le dessin lit un `DialRenderModel` et ne décide de rien : le quoi et le quand sont des données.

## Familles, teintes et repli

Un design appartient à une famille et y a une teinte (`light` ou `dark`). Deux designs d’une même famille et d’une même teinte ne peuvent pas afficher le même type d’heure : le « frère » serait ambigu, et un test le vérifie. Un nouveau design de style différent est donc plutôt une nouvelle famille.

Quand un design ne sait pas afficher le type d’heure du slot, `effectiveID` cherche, dans l’ordre : le frère de même teinte dans la famille, un autre de la famille, puis, hors de la famille, le design par défaut du type s’il est de la même teinte, sinon le premier design de même teinte qui le sait, sinon le design par défaut. Le design enregistré dans le slot n’est jamais modifié : repasser à un type compatible le rétablit.

## Les garde-fous

- `NoonMetricsTests` : aiguilles plus courtes que l’anneau, petite aiguille plus courte que la grande, pivot plus étroit que l’épaule, anneau qui dégage le point de midi, symbole dans le disque, lunette dans le repère de 400, liseré du bord de verre dans le repère et dans le disque, exports Swift complets. Noon doit garder sa lunette et son disque de 164 : un échec ici signale en général un collage dans le mauvais bloc.
- `DialDesignCatalogTests`, `DialFamilyTests`, `DialResolutionTests` : identifiants uniques, capacités, repli par famille et par teinte, résolution du tour de cadran.
- `NoonLookTests`, `ClassicLookTests` : les couleurs d’origine ne changent pas sans qu’on le veuille.
- Les trois snapshots légaux.

Un test qui échoue après un réglage dit presque toujours quelque chose de vrai. Lire son message avant de modifier le test.

## Pièges connus

- Coller le texte copié dans le mauvais bloc (par exemple le cadran à verre dans `standard`) : le nom de la première ligne collée dit où il va.
- Basculer entre deux designs dans un tuner avant d’avoir copié : les réglages sont perdus.
- Erreurs de compilation inexplicables après un grand changement : nettoyer le dossier de build (⇧⌘K, ou ⌥⇧⌘K) et relancer.
- Aperçu qui plante en changeant de mise en page : un aperçu par mise en page, pas un seul aperçu à bascule.
- Identifiants de design et de jeu d’aiguilles : jamais renommés, jamais réutilisés.

## Sobriété

Un dessin est refait une fois par seconde au plus. Les designs n’utilisent ni flou ni ombres lourdes ; les dégradés (coniques, radiaux) et les tracés fins sont peu coûteux. Un nouveau design reste dans cette mesure : un trait de plus coûte peu, une couche de flou se paie à chaque rafraîchissement.

## Sextant, tuner

Fichier : `HorlogeSolaire/Dial/Sextant/SextantTuner.swift`. Aperçu Xcode : « Sextant, tuner ». Il réutilise `TunerScaffold`, `TunerSlider` et `TunerPasteboard` ; tout le fichier est sous `#if DEBUG`.

### Scènes et positions

Le sélecteur Shown propose Date, Seconds et Time digits. La scène est fixe : Greenwich, heure légale, 21 juin 2026 à 10:09:36. Les chiffres ne défilent pas : cet aperçu sert à régler leur dessin, pas à vérifier le passage des secondes. Night montre la palette nuit ; Gold bezel change le métal, sans changer les métriques. La trotteuse facultative n’est montrée que dans Date.

| Contrôle | Fonction |
| --- | --- |
| Weekday, hours | `weekdayMinute` : jour de semaine en Date, secondes en Seconds, heures en Time digits |
| Date, seconds | `dateMinute` : quantième en Date et Seconds, secondes en Time digits |
| Aucun curseur pour les minutes | Groupe central fixé à 6 h en Time digits |
| Digits (all groups) | Rayon commun, hauteur, proportions, espacement, inclinaison, segments éteints |
| Single digit | Alignement du seul quantième à un chiffre : Left, Right, Zero |
| Hours separator | Point ou deux points après le groupe des heures |
| 24-hour time digits | Format de l’heure complète numérique, sans changer le tour analogique |
| Symbol Y | Position unique du symbole dans toutes les scènes |

Les positions sont en minutes de cadran : 35 = 7 h, 25 = 5 h ; les fractions sont acceptées. Chaque curseur dispose d’un champ de saisie. Les autres sections règlent aiguilles, moyeu, trotteuse, graduations, anneau, lunette et halo des inserts.

### Conserver un réglage

« Copy Swift code » copie la déclaration complète de `SextantMetrics.standard`. Remplacer tout le bloc `static let standard …` existant, pas seulement une ligne : le bloc peut déjà être une fermeture contenant des surcharges. L’export ne liste que les différences par rapport à `SextantMetrics()` ; l’absence d’un champ signifie que sa valeur déclarée sera utilisée.

Reset recharge `.standard`, c’est-à-dire les réglages enregistrés dans le code, et non nécessairement `SextantMetrics()`. Rien n’est écrit dans les fichiers par les curseurs. Copier et coller avant de recharger l’aperçu, puis reconstruire et vérifier les scènes, de jour et de nuit.

### Changer les couleurs

Les couleurs ne sont pas dans les curseurs : modifier `SextantLook.swift`, dans `day` ou `night`.

- `segment` : tous les caractères numériques, le jour de semaine et le symbole soleil/lune.
- `handBody` : corps des aiguilles ; la constante locale anthracite de `night` sert également au moyeu.
- `hub` et `pin` : moyeu et axe ; `secondHand` règle séparément la trotteuse et son capuchon.
- `lume` et `glow` : inserts ; `dot`, `dotHigh`, `dotEdge`, `dotRim` : points, sans halo.

Contrôler la lisibilité à taille réelle en plus du zoom. Le rendu bronze des caractères nocturnes est un choix esthétique de simulation LCD, pas une mesure de contraste ni une simulation physique d’éclairage.
