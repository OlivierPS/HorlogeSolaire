# Les préréglages

[← Sommaire de l’architecture](../ARCHITECTURE.md)

Un **préréglage** (*preset*) sert à créer un slot : c’est une copie de réglages appliquée à la création, sans lien durable. Il fixe le type d’heure, la référence du cadran et tous les réglages du slot, sauf le lieu (le slot suit la Home location). Son nom devient le nom initial du slot.

Six préréglages sont livrés avec l’app. L’utilisateur n’en crée pas : « Duplicate » joue ce rôle. Ils servent uniquement à peupler le menu « New » de la sheet de gestion des slots. À ne pas confondre avec les presets de dates et d’heures d’Explore (voir [L’exploration](exploration.md)).

## Le fichier

`HorlogeSolaire/Resources/SlotPresets.json`, à côté de `cities.json`, embarqué dans l’app. On le modifie avec un éditeur de JSON, sans toucher au Swift ; il faut recompiler. Son schéma (valeurs admises, champs obligatoires) est dans `Tools/SlotPresets.schema.json`, relié par le champ `$schema` que le chargeur ignore.

```json
{
  "$schema": "../../Tools/SlotPresets.schema.json",
  "schemaVersion": 1,
  "presets": [
    {
      "id": "solar-minimalist",
      "name": { "en": "Solar, minimalist", "fr": "Solaire, minimaliste" },
      "timeType": "trueSolar",
      "reference": "classic00",
      "dial": { "hours": 12, "zeroPosition": "bottom", "numberOfHands": 2, "handsStyle": "dauphine", "background": "light" },
      "dayAndNight": { "indicator": "background", "nightStartsAt": "civil" },
      "skyRing": { "show": "nearTwilight", "transitionMinutes": 30, "upTo": "nautical", "goldenHour": true },
      "information": { "slotName": false, "timeReadout": false, "legalTime": false, "skyCondition": true,
                       "place": false, "skyStrip": false, "secondHand": true, "dateOnDial": false,
                       "weekdayOnDial": false, "latinHourName": true, "dateLine": "off" }
    }
  ]
}
```

Les champs suivent les sections du panneau Look (Dial, Day and night, Sky ring, Additional information) et les libellés de l’interface. Tout est obligatoire, sauf `hands` et `variant` : un préréglage est une liste complète de réglages, même pour ceux qui n’ont pas de sens pour son type d’heure (par exemple la date sur un cadran latin). Si l’utilisateur change ensuite le type d’heure du slot, il retombe sur des choix raisonnables ; c’est l’affichage qui ignore ce qui ne s’applique pas.

| Champ JSON | Réglage du slot (base de clé) | Valeurs |
| --- | --- | --- |
| `id` | (aucun) | Identifiant stable, caché, jamais modifié une fois livré (`a-z`, `0-9`, tirets) |
| `name` | nom du slot | Par langue ; `en` obligatoire ; 40 caractères au plus (`SlotNameEditor.maxLength`) |
| `timeType` | `ClockSlot.timeType` | `trueSolar`, `meanSolar`, `latin`, `legal` |
| `reference` | `ClockSlot.designID` | Référence du cadran (`classic00`) |
| `hands`, `variant` | `ClockSlot.handsID`, `variantID` | Facultatifs ; absents : valeurs par défaut du design |
| `dial.hours` | `look.cycleHours` | 12, 24 |
| `dial.zeroPosition` | `look.zeroPosition` | `top`, `right`, `bottom`, `left`, `switching` |
| `dial.numberOfHands` | `look.twoHands` | 1 ou 2 (2 donne vrai) |
| `dial.handsStyle` | `clock.handStyle` | `dauphine`, `breguet` |
| `dial.background` | `look.dialBackground` | `light`, `dark` |
| `dayAndNight.indicator` | `sky.dayNight` | `background`, `symbol`, `off` |
| `dayAndNight.nightStartsAt` | `night.startsAt` | `sunriseSunset`, `civil`, `nautical`, `astronomical` |
| `skyRing.show` | `ring.mode` | `never`, `nearTwilight`, `always` |
| `skyRing.transitionMinutes` | `ring.margin` | 0, 10, 20, 30, 60 |
| `skyRing.upTo` | `ring.upTo` | `none`, `civil`, `nautical`, `astronomical` |
| `skyRing.goldenHour` | `ring.golden` | booléen |
| `information.*` | `display.options` | Dix booléens et `dateLine` (ci-dessous) |

Les indications sont des booléens positifs : `slotName` (bit `description`, réglage « Slot title » dans l’interface), `timeReadout` (`readout`), `legalTime`, `skyCondition` (`condition`), `place`, `skyStrip`, `secondHand`, `weekdayOnDial` (`weekday`), puis `dateOnDial` et `latinHourName`, dont les bits sont **inversés** dans `DialDisplay` (`dateHidden`, `latinNameHidden`) : le chargeur les traduit, le JSON n’en laisse rien voir. `dateLine` vaut `off`, `weekdayDayMonthYear`, `dayMonthYear`, `weekdayDayMonth` ou `dayMonth` (bits 10 à 12). Les bits 13 (`readoutSeconds`, secondes de la lecture numérique, heure légale seulement), 14 (`legalTimeSeconds`) et 15 (`solarTime`) n’ont pas de champ : ils sont éteints dans tous les préréglages. Si un préréglage doit un jour l’allumer, le champ sera facultatif (absent = faux), pour ne pas rejeter les autres.

## Les six préréglages livrés

| `id` | Type d’heure | Heures | Aiguilles | Style | Particularités |
| --- | --- | --- | --- | --- | --- |
| `solar` | `trueSolar` | 12 | 2 | Dauphine | Date sur le cadran, heure légale, bande du ciel ; anneau jusqu’au crépuscule nautique, avec heure dorée |
| `solar-minimalist` | `trueSolar` | 12 | 2 | Dauphine | Comme `solar`, sans date, sans heure légale, sans bande |
| `legal` | `legal` | 12 | 2 | Breguet | Date et jour de la semaine sur le cadran, heure légale, bande, trotteuse ; anneau jusqu’au civil, sans heure dorée |
| `legal-minimalist` | `legal` | 12 | 2 | Breguet | Date seule, indicateur jour/nuit en symbole, sans trotteuse, sans heure légale, sans bande |
| `latin-24h` | `latin` | 24 | 1 | Breguet | Début de la nuit au coucher du Soleil, heure légale, bande |
| `latin-switching` | `latin` | 12 | 1 | Breguet | Zéro « Switching » ; comme `latin-24h` pour le reste |

Le zéro vaut « Bottom » pour les solaires et les légaux (sans effet en 12 h, il donne midi en haut si l’utilisateur passe en 24 h) et « Switching » pour les deux latins (ignoré en 24 h, où le zéro est imposé à gauche).

Le solaire moyen n’a pas de préréglage, volontairement : on pousse doucement vers le solaire vrai, plus facile à comprendre. Il se choisit dans Look, ligne « Time type ».

## Du fichier au slot

- `SlotPresetCatalog.decode(_:)` (`Settings/SlotPreset.swift`) lit le JSON et le traduit : chaque valeur est vérifiée contre l’enum de l’app, et le préréglage obtient un `SlotSettingsSnapshot` complet (les douze bases de `SlotSettingsKeys`, `display.options` compris). Le décodage est tolérant : un préréglage invalide est écarté et noté dans `rejections`, les autres sont gardés. Un numéro de schéma inconnu ou un fichier mal formé fait échouer tout le décodage.
- `SlotPresetCatalog.bundled` (`SlotPresetCatalog+Bundle.swift`) lit `SlotPresets.json` du bundle une seule fois, au premier accès (premier affichage du menu « New »). Sans fichier lisible, le catalogue est vide.
- `ClockSlotStore.add(preset:)` crée le slot à la fin de la liste : type d’heure, `designID`, `handsID` et `variantID` du préréglage, nom du préréglage, lieu vide ; puis il copie les réglages (`SlotSettingsKeys.apply`) avant d’enregistrer la liste. Au plafond de 20 slots, rien n’est écrit. Le slot créé n’est pas affiché.
- **Langue du nom** : `SlotPreset.title` utilise `Bundle.main.preferredLocalizations.first`, la langue de l’interface, et non `Locale.current` (région et formats), pour que le menu soit aligné avec le reste de l’interface. Une variante (« fr-CH ») se replie sur la langue de base, puis sur l’anglais.

## Le menu « New »

`SlotsSheet.newMenu` liste `SlotPresetCatalog.bundled.presets`. Si le catalogue est vide (fichier absent de la cible, accident d’emballage), le menu retombe sur les quatre types d’heure. Après un ajout, aucun éditeur ne s’ouvre : la liste défile jusqu’au nouveau slot (sans animation avec Reduce Motion) et VoiceOver annonce « Slot added ». « Rename… » est une action volontaire ; l’éditeur a deux boutons, « Cancel » et « Done ».

## Ajouter, modifier ou retirer un préréglage

1. Modifier `SlotPresets.json` (copier un préréglage existant, donner un `id` neuf : on ne change jamais l’`id` d’un préréglage livré). Un nom au plus de 40 caractères, `en` obligatoire. Le menu garde six à dix entrées.
2. Recompiler et lancer ⌘U : `SlotPresetsFileTests` exige zéro rejet et la liste exacte des `id` (à mettre à jour dans le test quand on ajoute ou retire un préréglage).
3. Retirer un préréglage ne touche aucun slot existant : il n’y a pas de lien durable.
4. Un fichier ajouté à Xcode doit appartenir aux cibles de l’app (File inspector, Target Membership), sinon le menu retombe sur les types d’heure.
5. Si une option par slot s’ajoute à l’app, chaque préréglage doit la définir (voir [Conventions de travail](conventions.md), « Ajouter une option par slot ») : un champ dans le JSON et dans le schéma, et la correspondance dans `SlotPresetCatalog`. Sans cela, tous les préréglages sont rejetés (« the settings do not cover every base ») et les tests échouent.

## Tests

- `SlotPresetTests` : décodage d’un préréglage valide (douze bases, valeurs, 1 ou 2 aiguilles), bits d’affichage dont les deux bits inversés, formats de la ligne de date, seize types de rejet (le reste du fichier est conservé), `id` en double, schéma inconnu, JSON mal formé, noms et langues.
- `SlotPresetsFileTests` : le vrai fichier (aucun rejet, les six `id`, six noms anglais distincts, au plus dix préréglages, types d’heure, aiguilles et zéro cohérents, aller-retour par `SlotSettingsKeys`, `DialLook` et `DialDisplay`).
- `ClockSlotStorePresetTests` : création d’un slot (nom, type, design, aiguilles, variante, réglages), repli sur l’anglais, valeurs par défaut, slots voisins intacts, plafond, les six préréglages réels.
- Le menu lui-même se vérifie à la main (six noms, ajout, défilement, repli).

## Décisions de conception

- **JSON dans le bundle, pas en dur dans Swift** : modifiable avec un éditeur de JSON ; le catalogue d’assets sert aux images et aux couleurs. Un plist n’apporterait pas de validation des valeurs admises.
- **Vocabulaire de l’interface, booléens et sections du panneau Look** : le fichier se lit comme l’interface ; le chargeur traduit vers les clés internes. Un test refuse tout fichier qui ne couvre pas toutes les bases.
- **Préréglages complets** : même les réglages sans effet sur le type d’heure du préréglage sont fixés.
- **Chargeur tolérant, tests stricts** : l’app ne plante pas pour un préréglage mal édité ; les tests échouent avant la livraison.
- **Pas d’éditeur de nom automatique** après « New » : le nom est celui du préréglage, et « Rename… » est volontaire (sur iPhone, l’éditeur ouvrait le clavier à chaque ajout).
- **Zéro : valeur enregistrée et valeur affichée** (voir [Le type d’heure](time-types.md)) : un préréglage latin porte « Switching » même en 24 h.
- **Pas de préréglages de l’utilisateur** pour l’instant : « Duplicate » en tient lieu.
