# Changelog — LSTracker Mobile

## 2.2.4+11 (2026-12-01)

Version à installer avec le serveur web 2.2.4. Avec un serveur plus ancien,
les listes et la fenêtre de saisie précédentes s’appliquent.

### Corrections

- Tableaux de bord : chaque liste ouverte depuis une carte reprend le total
  de la carte. Les résultats récupérés sans site et les résultats prêts sans
  laboratoire apparaissent sur une ligne « Site non renseigné » ou « Labo non
  renseigné ». Un type d’échantillon vide compte dans « Autre » et un type
  hors de la liste usuelle a sa propre ligne. Le nom du site manquant est
  repris du référentiel local des sites.
- Navigation : un onglet de la barre du bas ou l’action Sync ne rouvre plus
  l’écran déjà affiché et revient à un écran déjà ouvert au lieu d’en
  empiler un nouveau. Les écrans ouverts depuis les tableaux de bord ne
  s’ouvrent plus deux fois.
- Connexion : sur un refus, le message du serveur s’affiche (tentatives
  restantes en orange, compte bloqué en rouge) ; sans message, le texte
  générique.
- La version des métadonnées envoyée par le serveur est gardée telle quelle.

### Évolutions

- Rôles : Accepter, Rejeter, Résultat prêt et Analyses échouées sont
  réservés au biologiste et à l’administrateur ; le convoyeur ne les voit
  plus. Il garde « Modifier le dépôt » tant que le laboratoire n’a pas reçu
  l’échantillon.
- Nature du prélèvement visible à chaque étape : la ligne « Prélèvement »
  des listes (échantillons, résultats prêts, résultats récupérés) et du
  récapitulatif reste affichée ; sans nature, « Nature non renseignée »,
  grisé en italique. Le récapitulatif donne aussi le type de bilan et
  s’affiche sur Résultat prêt, Analyses échouées et Modifier le dépôt ; la
  fiche, la résolution des conflits et la liste des refus montrent la
  nature.
- Référentiels : « Nature du bilan demandé » et « Nature du prélèvement »
  viennent du serveur et restent disponibles hors ligne. Seuls les éléments
  actifs sont proposés ; la valeur d’un échantillon existant reste affichée.
- Dates : les calendriers des dates d’étape ne proposent que les N derniers
  jours (N reçu du serveur, 30 par défaut), les autres jours étant grisés.
  Un échantillon saisi il y a plus longtemps reste modifiable et s’envoie
  normalement. La date de prélèvement se choisit du 1er janvier 2024 au jour
  de la collecte ; un prélèvement antérieur de plus de 60 jours à la
  collecte affiche « Prélèvement ancien, vérifiez la date. » sans bloquer.
- Écrans de saisie : dépôt au laboratoire, récupération et dépôt des
  résultats rappellent, grisés, le kilométrage d’arrivée sur site, la date
  de prélèvement et la date de collecte ; les indications de kilométrage
  passent en orange. Récupération des résultats : « Doit être ≥ X km », X
  étant le dernier relevé connu du convoyeur sur le téléphone. Les cartes
  des résultats récupérés indiquent le site de collecte. La liste des
  échantillons indique la date de collecte ; l’acceptation et le rejet
  rappellent les dates de prélèvement et de collecte. Résultat prêt, seul ou
  en lot : date d’acceptation rappelée, puis date et heure de réalisation et
  de validation, qui ne peuvent précéder l’acceptation.
- Synchronisation : un échantillon refusé par le serveur est signalé sur
  l’écran Synchronisation et sur sa fiche, avec le message du serveur. Il
  repart après correction ou sur « Renvoyer ».
- Écran « À propos » (menu du compte et écran de connexion) : version,
  environnement, serveur, identifiant de connexion et rôle, dernière
  synchronisation, échantillons en attente et refusés, version des
  métadonnées, système et téléphone. « Copier les informations » les
  transmet au support, sans jeton, mot de passe, donnée patient ni
  identifiant interne du compte.

### Exploitation

- Base locale v7 (référentiels, suivi des refus, version des métadonnées en
  texte), migrée automatiquement à l’ouverture.
- Les natures et la fenêtre de saisie s’appliquent après un rechargement des
  métadonnées : connexion ou écran Synchronisation.
- Dépendances ajoutées : `package_info_plus`, `device_info_plus`.
- Vérifier la version installée dans « À propos » : « 2.2.4 (build 11) ».

## 2.2.3 (build 10) — 2026-11-25

### Libellés harmonisés avec le web

- « En transit » devient « En cours d’acheminement » : carte et liste du
  tableau de bord laboratoire, statut de la fiche échantillon.
- « Résultats collectés » devient « Résultats récupérés au laboratoire » :
  cartes des quatre tableaux de bord, liste et sites des résultats récupérés,
  fiche échantillon, message de confirmation. L’action « Collecter résultats »
  devient « Récupérer les résultats ».
- La fiche échantillon et l’écran des conflits de synchronisation affichent
  le statut en français (« En cours d’acheminement », « Accepté au
  laboratoire de district »…) au lieu du code technique (`ON_TRANSIT`).
- Titres d’écran et messages sans tiret long : « Tableau de bord : Admin »,
  « Dépôt au labo (3 sélection(s)) », « Hors ligne : vos modifications… ».
- Valeur absente : « Non renseigné » sur la fiche échantillon, l’acceptation,
  la déclaration de résultat prêt, les conflits et le kilométrage de collecte
  (sans unité) ; « - » dans les listes.

## 2.2.3 (build 9) — 2026-09-23

### Accès au détail depuis les tableaux de bord

- **Tableau de bord laboratoire** : les quatre cartes de la section « Suivi »
  (En transit, Résultats prêts, Résultats récupérés, Résultats déposés) donnent
  désormais accès au détail des échantillons. Elles n'étaient pas cliquables :
  le biologiste voyait un compteur sans pouvoir l'explorer.
- **Tableau de bord convoyeur** : les cartes « Déposés (à recevoir) » et
  « Reçus (à finaliser) » deviennent également navigables.
- Les trois tableaux de bord (administrateur, convoyeur, laboratoire) exposent
  maintenant le même niveau de détail. Une carte dont le compteur est à zéro
  reste non cliquable.

### Saisie d'un échantillon

- Libellés clarifiés : « Axe / Circuit (collecte) », avec la précision qu'il
  détermine les sites de collecte proposés, et mention « Indépendant du circuit
  de collecte » sous le laboratoire de destination. Les deux champs étaient
  déjà indépendants ; seul l'affichage prêtait à confusion.
- Les listes déroulantes de l'écran de collecte s'ouvrent dès le premier tap
  (le premier tap rechargeait le formulaire et refermait le menu).
- Le convoyeur ne se voit proposer que les laboratoires des districts où il
  intervient (règle appliquée par le serveur).

### Laboratoires

- Les échantillons destinés à un laboratoire hors du périmètre de
  l'utilisateur affichent le nom du laboratoire (au lieu de « Labo #2 »).
  Le mobile connaît désormais tous les laboratoires, mais ne propose à la
  saisie que ceux que l'utilisateur peut choisir (base locale v6).

### Biologiste

- **Consultation seule des tâches du convoyeur** : déposer au labo, modifier
  une collecte ou un dépôt, collecter et déposer les résultats ne sont plus
  proposés au biologiste, qui garde l'accès aux listes de suivi.
- **Résultats prêts en lot** : sélection de plusieurs échantillons acceptés et
  déclaration « résultat prêt » en une fois, avec les mêmes dates.
- Les dates de fin d'analyse et de validation enregistrées sont celles
  affichées à l'écran ; une fin d'analyse postérieure à la validation est
  refusée.

### Contrôle des dates

- Aucune date dans le futur : les calendriers s'arrêtent à aujourd'hui (au lieu
  de 2100) et l'heure est contrôlée à l'enregistrement (tolérance 5 min).
- Chaque étape est contrôlée par rapport aux étapes précédentes (collecte,
  enlèvement, dépôt, validation, récupération), avec un message indiquant la
  date en conflit. En lot, la comparaison se fait avec l'échantillon le plus
  récent.
- Modification d'une collecte : l'ouverture du calendrier ne plante plus
  quand la date enregistrée sort des bornes.

### Connexion

- Les convoyeurs et biologistes dont le rôle est « USER » arrivent sur leur
  tableau de bord métier (avec l'action « Nouvelle collecte » pour le
  convoyeur). Nécessite le serveur à jour, puis une reconnexion.

## 2.2.2 (build 8) — 2026-05-29

### Synchronisation OpenELIS

- **Retrait de la saisie « Début analyse »** sur l'écran « résultat prêt » : la date de début d'analyse n'est plus saisie manuellement (champ, état et payload `analysis_started_date` supprimés). Elle est désormais dérivée d'OpenELIS via l'intégration oedatarepo côté serveur. Le modèle/DAO local conserve le champ pour un usage futur.

## 2.2.1 (build 7) — 2026-05-25

- Alignement de version avec le backend (release 2.2.1). Pas de changement fonctionnel mobile.

## 2.2.0 (build 6) — 2026-05-25

### Sécurité & confidentialité

- **Purge des données locales à la déconnexion** : la BD locale (samples + métadonnées) est désormais vidée à chaque logout. Auparavant seuls les tokens étaient effacés, ce qui exposait les données d'un compte à un autre utilisateur se connectant sur le même appareil.
- **Dialog adaptatif si modifications non synchronisées** : si des samples `dirty=1` sont en attente d'envoi au moment du logout, l'utilisateur a le choix entre « Synchroniser d'abord », « Forcer la déconnexion (perte de données) » ou « Annuler ».
- **Purge au login si changement d'utilisateur** : si le `userId` du nouvel utilisateur diffère du dernier connecté, la BD est purgée avant la nouvelle session. Si c'est le même utilisateur (re-login après expiration de session), la BD et les samples `dirty` sont préservés.

### Validation des dates aberrantes

- **Borne basse** : année en cours - 1. Toute date antérieure est rejetée à la saisie (ex. plus de samples avec « collection_date = 0204 »).
- **Borne haute** : aujourd'hui. Plus de saisies dans le futur.
- **`sample_edit_screen` durci** : les deux champs date qui étaient totalement libres (texte) sont passés en mode picker en lecture seule, avec validateur centralisé.
- Nouvelle classe `CustomDateUtils.validateCollectionDate` réutilisable.

### Dashboards mobile — cohérence

- **Fix double-comptage des échecs d'analyse** : le compteur `resultReady` incluait `ANALYSIS_FAILED`, qui était aussi exposé séparément en `analysisFailed`. Les badges qui agrégaient les deux double-comptaient. Désormais `resultReady = ANALYSIS_DONE` strictement.
- **Labels harmonisés** sur les dashboards convoyeur et utilisateur : « Déposés au labo » → « Déposés (à recevoir) », « Reçus au labo » → « Reçus (à finaliser) ». Aligne le vocabulaire sur les dashboards admin/labo et clarifie qu'il s'agit d'un statut courant, pas d'un événement de période.
- **Nouveau bandeau « Vue temps réel »** affiché en tête de chaque dashboard pour clarifier que les compteurs reflètent l'état actuel des échantillons, et peuvent différer des chiffres du tableau de bord web qui couvrent une période. Dismissible par session (réapparaît à la prochaine connexion).

### Notes techniques

- Le bouton logout du `AccountMenuButton` appelle désormais `AuthService.logout()` au lieu d'un nettoyage partiel improvisé.
- Le service `DashboardInfoNote.resetForNewSession()` est appelé automatiquement par `AuthService.login()` et `logout()`.
