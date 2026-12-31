# Le dessin

[← Sommaire de l’architecture](../ARCHITECTURE.md)

`DialView` est un `Canvas` sur un repère de 400 unités. Il réunit ce que le dessin lit dans un `DialRenderModel` (état, anneau, variante jour/nuit décidée une fois, phase du jour, quantième, jour de la semaine, aiguilles, métriques) ; le design (`ClassicDesign`, choisi par `DialDesignCatalog.design(id:)` d’après `designID` : `classic00` clair, `classic01` foncé) dessine, dans cet ordre : lunette et fond, teinte du jour, filets (12 h seulement, sauf `showsRulesOn24Hour`), anneau du ciel, séparateurs (mode « Differentiate Without Color »), graduations, chiffres, fenêtres du jour de la semaine et du quantième, symbole jour/nuit, aiguilles, pivot. La trotteuse est une vue séparée, au-dessus (`SecondHandView`).

Graduations par heure (`tickScale`) : 12 h, 5 (solaire) ou 10 (latin) ; 24 h, 6 (solaire) ou 4 (latin) ; 24 h à deux aiguilles, une piste de 60 minutes avec un repère toutes les 5 minutes (la petite aiguille se lit sur les chiffres). Ces échelles dépendent aujourd’hui du type d’heure ; avec les designs de la version 2, elles relèveront du design.

`TickMetrics` rassemble les épaisseurs et les chiffres agrandis. `NumeralEmphasis` décide quels chiffres d’un solaire de 24 h sont agrandis (`none`, `everyThreeHours`, `evenHours`). Par défaut : toutes les trois heures à une aiguille, aucune emphase à deux aiguilles. Les valeurs se règlent avec les aperçus de `DialView+Previews24.swift`. Pour l’instant, `TickMetrics.standard` est la seule valeur transmise.

Les couleurs viennent du design, d’après la variante (`DialVariant.resolve` : la nuit seulement avec « Background » après le coucher ; `ClassicDesign.theme(variant:)` : `DialTheme.light` ou `.dark`) ; `Palette` donne les teintes de base ; `Color+OKLCH` les conversions.

**Capacités d’un design.** `DialCapabilities` (SolarCore, `Model`) déclare ce qu’un design sait faire : les types d’heure (`timeTypes`), les tours de cadran (`cycles`), la présence d’une variante nuit (`hasNightVariant`), d’une trotteuse (`hasSecondHand`) et de fenêtres de date (`hasDateWindows`). `supports(_:cycleHours:)` dit si un design affiche un type d’heure sur un tour donné. Donnée pure, testée seule ; l’app s’en sert pour proposer les designs compatibles et pour estomper « Background » (voir « Designs : moteur » dans [CHANTIERS.md](../CHANTIERS.md)).

**Aiguilles.** Le slot porte un `handsID` (nil : le défaut du design). Chaque design déclare ses jeux (`DialDesign.handSets`, le premier est le défaut) et résout l’identifiant (`resolvedHandsID`) : un identifiant inconnu donne le défaut. Dans Look, « Hands style » est un sous-choix du design (`ClockSlotStore.setHands`).
