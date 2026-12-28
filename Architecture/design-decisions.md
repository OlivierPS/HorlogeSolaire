# Décisions de conception

[← Sommaire de l’architecture](../ARCHITECTURE.md)

- **Une mise en page, pas un type d’heure de plus.** Le 24 h est un réglage de chaque type d’heure.
- **Sobriété.** Aucune emphase des chiffres sur les cadrans de 24 h à deux aiguilles (largeur des repères de 12 h : 4). Les cadrans de 24 h à une aiguille agrandissent un peu les chiffres toutes les trois heures.
- **Minuit.** Il s’écrit 24 sur le cadran, mais la lecture numérique reste 00:00.
- **Zéro choisi seulement là où il a un sens.** Latin de 12 h et solaires de 24 h ; ailleurs, il est imposé.
- **Latin.** Une seule aiguille (l’index). En 24 h : lever à gauche, midi en haut, deux séries de chiffres romains. Le nom de l’heure (serif italique) et la lecture numérique sont deux réglages indépendants : quand les deux sont affichés, le nom passe au-dessus.
- **Une seule aiguille : seulement pour le latin.** Tous les autres types d’heure peuvent se lire avec une ou deux aiguilles, sur un cadran de 12 h ou de 24 h. Les restrictions actuelles (un solaire de 12 h a toujours deux aiguilles) sont celles du dessin de la version 1 et seront levées par les designs.
- **« Switching » est facultatif.** Le défaut du latin de 12 h reste « Bottom ». Le saut de 180° tombe sur un événement qui a un sens (lever, coucher) ; on l’adoucit par un fondu, sans le masquer.
- **Anneau du ciel : calcul et affichage séparés.** SolarCore calcule les zones réelles ; les choix d’affichage (visibilité, heure dorée, limite des crépuscules, transition) sont des préférences par type d’heure. Le latin de 12 h montre toute la phase en cours, ce qui évite à la fois la superposition des arcs d’avant et d’après le lever et un anneau à moitié vide.
- **Near twilight, en temps réel.** Seule la transition en cours est affichée et animée. Sur un cadran de 24 h, au lever, on ne voit pas l’arc du coucher, et réciproquement. En exploration, l’anneau est toujours complet, pour que l’on comprenne le ciel de la date choisie.
- **Near twilight, sur le latin.** Le réglage s’applique comme pour les autres cadrans.
- **« Night starts at » n’existe pas pour le latin.** Le réglage n’apparaît pas dans l’interface. La bascule jour/nuit se fait toujours au lever et au coucher du Soleil. La valeur enregistrée pour ce type d’heure reste conservée (elle servira si le type d’heure d’un slot change), mais le code l’**ignore** (`DialPhase.resolve`), il ne se contente pas de la masquer. Un test le garantit (voir [Pour la suite](../ARCHITECTURE.md)).
- **« Night starts at » ne touche pas l’anneau.** Il règle seulement l’indicateur jour/nuit et la version du cadran à afficher (`DialPhase`). Les zones de l’anneau restent celles du ciel réel.
- **Date.** Fenêtre à 3 h sur les cadrans solaires et légal (elle remplace le chiffre qui s’y trouve en 24 h) ; texte sous le cadran latin, juste sous l’heure légale, toujours avec le jour de la semaine complet.
- **Abréviation du jour.** Trois lettres exactement, sans point, en majuscules dans la fenêtre.
- **Additional information.** Cette section de Look propose les réglages dans l’ordre où ils apparaissent à l’écran, de haut en bas ; l’ordre du cadran latin diffère donc de celui des autres cadrans.
- **« Keep screen on »** est un réglage de l’app entière : il est dans l’onglet Settings (`AppSettings`).
- **Économie de ressources.** L’opacité de l’anneau se calcule avant l’anneau lui-même : l’échantillonnage de 360 points n’a lieu que si l’anneau est visible.

- **Slots à identifiants opaques.** L’identifiant d’un slot (`slot01`, `slot02`…) ne contient ni le type d’heure ni la position, et n’est jamais réutilisé : changer le type d’heure d’un slot ne déplace aucune clé. Le prochain identifiant se calcule dans la liste.
- **Le nom est un champ du slot.** `name` nil donne le nom localisé du type d’heure ; un nom saisi le remplace. C’est un texte libre : l’app n’y affiche aucune information qu’elle garantirait vraie, et la cohérence avec le type d’heure et le lieu est l’affaire de l’utilisateur. Pour l’y aider, l’éditeur rappelle l’état du slot et offre « Use as name » (voir « Gérer les slots dans l’interface »).
- **Aucun repli par slot.** Un slot ne lit que ses clés. La reprise des anciens réglages se fait une fois, à la migration, qui copie des valeurs lisibles : un réglage jamais enregistré reste absent et prend sa valeur par défaut.
- **Migrations réversibles.** Aucune ancienne clé n’est supprimée ; une liste de slots déjà enregistrée l’emporte sur la migration ; le drapeau est posé à la fin, pour qu’une interruption la relance.
- **Un slot par fenêtre.** Chaque fenêtre garde le sien ; le magasin ne retient que le dernier slot affiché. Les panneaux modifient le slot de leur fenêtre.
- **Magasin en mémoire.** La liste n’est lue qu’au lancement. Le calcul de chaque seconde ne relit ni la liste ni `dials.disabled` (l’ancien `EnabledDials.enabledCount` relisait les préférences à chaque tick).
- **Vocabulaire de l’interface.** « Slot » désigne ce qui est affiché (voir le [Lexique](glossary.md)). « Next Dial » et « Previous Dial » gardent leur nom pour l’instant et seront révisés (voir le [Points à nettoyer](../ARCHITECTURE.md)).
- **Settings en quatre onglets.** Look règle l’affichage du slot, Explore le lieu et le temps explorés (temporaires), Slots la liste, Settings toute l’app. Les sections de Look et d’Explore s’ouvrent et se ferment ; fermée, une section rappelle sa valeur ou signale une exploration active. L’état de chaque section est mémorisé par fenêtre.
- **Navigation et gestion séparées.** La liste des slots actifs, dans l’onglet Slots, sert à passer d’un slot à l’autre, avec l’effet visible à côté de l’horloge. La sheet « Manage slots… » ne sert qu’à gérer : un tap n’y a pas de sens de navigation, ce qui laisse la place à un glisser-déposer sans geste ambigu.
- **Création et suppression.** L’éditeur de nom s’ouvre aussitôt après un ajout ou une duplication, pour qu’aucun slot ne reste indiscernable d’un autre ; la copie s’appelle « <nom> copy ». La suppression demande une confirmation, car elle efface aussi les réglages du slot ; elle est refusée pour le dernier slot et pour le seul slot actif.
- **Lieu : pas d’accès réseau pour le fuseau.** « My location » prend le fuseau de l’appareil et « Find nearby city » s’appuie sur la table de villes embarquée ; il n’y a pas de géocodage inverse, pour économiser le réseau. Un écart entre la position et le fuseau de l’appareil (cas du simulateur) n’est pas traité.
