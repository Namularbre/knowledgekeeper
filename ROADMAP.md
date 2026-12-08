# Roadmap — KnowledgeKeeper (client Flutter)

Objectif : une app Android (desktop plus tard) qui couvre l'API Go `knowledgeKeeperApi`, en remplaçant le client Tauri + Solid.

Point de départ (08/12/2026) : le projet est le template Flutter par défaut (compteur dans `lib/main.dart`, dépendance `material_ui`), package Android `com.example.knowledge_keeper_client`, pas encore de dépôt git.

Légende taille : **S** ≈ une soirée, **M** ≈ 2-3 sessions, **L** ≈ une semaine de soirées.

---

## Ce que l'API expose aujourd'hui

| Domaine | Routes | Remarques |
|---|---|---|
| Auth | `POST /auth/register`, `POST /auth/login`, `POST /auth/refresh`, `GET /auth/me` | JSON en snake_case (`access_token`, `refresh_token`, `expires_in` = 900 s, `refresh_expires_in` = 7 j). `/auth/me` → `{id, email}`. **Pas de `/auth/logout`** dans `main.go` (le client Tauri l'appelait pourtant). |
| Rôles | `GET /roles/findbyid?id=`, `GET /roles/finduserroles?id=`, `GET /roles/searchbylabel?label=` ; admin seulement : `/roles/create`, `/roles/adduserrole`, `/roles/removeuserrole` | JSON des rôles en PascalCase (`ID`, `Label`). Seules ces 3 routes d'écriture sont protégées par rôle. |
| Classes (cohorts) | `POST /cohorts/create`, `GET /cohorts/findbyid?id=`, `GET /cohorts/findusercohorts?id=`, `POST /cohorts/addusercohort`, `DELETE /cohorts/removeusercohort`, `GET /cohorts/searchbyname?name=` | PascalCase (`ID`, `Name`, `Subjects`, `CreatedAt`). Une classe embarque ses matières. Listes potentiellement `null`. |
| Matières (subjects) | Symétrique des classes : `create`, `findbyid`, `findusersubjects`, `addusersubject`, `removeusersubject`, `searchbyname` | PascalCase. |
| **Documents** | `POST /documents` (multipart : `file`, `name`, `description`), `GET /documents`, `GET /documents/{id}/download`, `DELETE /documents/{id}` | snake_case. Uniquement **les documents de l'utilisateur connecté**. Formats acceptés : PDF, TXT, DOCX. Taille max 10 Mo (configurable), nom ≤ 200 caractères. |

Le domaine Documents (stockage S3) est arrivé avec la PR #9 : c'est lui le cœur « knowledge » de l'app aujourd'hui.

---

## Phase 0 — Fondations (M) · priorité 1

But : un squelette propre sur lequel toutes les features se branchent.

- [ ] `git init` + `.gitignore` déjà présent ; premier commit du template nettoyé.
- [ ] Changer l'`applicationId` Android (`com.example…` → ex. `fr.namularbre.knowledgekeeper`) maintenant, avant toute publication.
- [ ] Dépendances :
  - `go_router` (navigation + redirections d'auth)
  - `dio` (intercepteurs pour le token et le refresh, multipart pour l'upload)
  - `flutter_secure_storage` (tokens dans le Keystore Android / Credential Manager Windows)
  - `flutter_riverpod` pour l'état et l'injection de dépendances. C'est l'équivalent le plus proche du DI de C# : on déclare des « providers » (`ApiClient`, `AuthRepository`…) et les écrans les consomment.
  - `flutter_svg` (logo), `flutter_launcher_icons` (icônes à partir de `tauri-icons/`)
- [ ] Arborescence par feature, à la manière du client Tauri :
  ```
  lib/
    core/      api/ (dio + intercepteurs), storage/, router/, theme/, config/
    features/  auth/  profile/  academic/  documents/  errors/
               └─ data/ (DTO + repository)  └─ presentation/ (écrans, widgets)
  ```
- [ ] Config : URL de l'API via `--dart-define=API_BASE_URL=…`. En émulateur Android, `localhost` = `http://10.0.2.2:<port>`.
- [ ] Android : permission `INTERNET` dans le manifest **principal** (sinon la release ne fait aucun appel) et HTTP en clair autorisé **uniquement en debug** (`network_security_config` ou `usesCleartextTraffic` dans `src/debug/AndroidManifest.xml`).
- [ ] Thème « Bootstrap-like » : reprendre la palette de `variables.scss` dans un `ThemeData` (`ColorScheme` primary `#26619C` baltic blue, secondary `#BF734A` cinnamon wood, success `#228872`, danger `#9B3431`, dark `#0D1B32`, light `#DBE3E7`). Boutons arrondis, champs `OutlineInputBorder`.
- [ ] Modèles : `fromJson` écrits à la main (comme un record C#), avec les clés exactes de l'API (PascalCase ou snake_case selon le domaine) et `?? []` sur toutes les listes. Passer à `json_serializable` seulement si ça devient répétitif.
- [ ] Erreurs : un type `ApiException(code, status)` qui lit `{ "error": "..." }`, et une table de traduction code → message français (`invalid_credentials`, `upload_too_large`, `unsupported_or_malformed_file`…).

**Fini quand** : l'app démarre sur un écran d'accueil vide avec le logo et le thème, et un appel `GET /health` passe depuis l'émulateur.

---

## Phase 1 — Authentification, parité avec Tauri (M) · priorité 1

- [ ] Écran **Login** (email, mot de passe, état de chargement, erreurs traduites).
- [ ] Écran **Register** (+ confirmation du mot de passe côté client), puis connexion automatique.
- [ ] Stockage : `access_token` + `refresh_token` + dates d'expiration dans `flutter_secure_storage`.
- [ ] **Restauration de session** au démarrage (écran splash) : tokens présents → `GET /auth/me` → accueil, sinon → login.
- [ ] **Intercepteur dio** : ajoute `Authorization: Bearer …` ; sur 401, un seul appel `/auth/refresh` (même si plusieurs requêtes échouent en même temps, utiliser `QueuedInterceptor`), puis rejoue la requête. Si le refresh échoue → déconnexion et retour au login.
- [ ] **Garde go_router** : `redirect` qui envoie vers `/login` tant que la session n'est pas valide, et empêche de revenir sur `/login` une fois connecté.
- [ ] **Déconnexion** : effacer le stockage local. Appeler `/auth/logout` dès que la route existe côté API (voir « Manques côté API »).
- [ ] Écrans **Me** (id, email) et **Not found** (route inconnue).

**Fini quand** : on peut créer un compte, fermer l'app, la rouvrir connecté, attendre plus de 15 min (expiration de l'access token) sans être éjecté, puis se déconnecter.

---

## Phase 2 — Profil scolaire : classe et matières (S/M) · priorité 1

Décisions déjà prises : pas de liste des membres d'une classe ; la classe s'affiche sur le profil et sous forme de rappel ailleurs ; on liste les matières.

- [ ] Repository `academic` : `findusercohorts?id=<me.id>` et `findusersubjects?id=<me.id>`.
- [ ] **Profil** : email, classe(s), liste des matières (et rôle, voir phase 4).
- [ ] **Badge de classe** dans l'AppBar ou l'en-tête de l'accueil (équivalent du `CohortBadge` Tauri). S'il y a plusieurs classes, afficher la première et « +N ».
- [ ] **Accueil** : résumé (classe, nombre de matières, derniers documents une fois la phase 3 faite).
- [ ] États vides (« Aucune classe assignée ») et pull-to-refresh.

**Fini quand** : un utilisateur assigné à une classe la voit sur l'accueil et sur son profil, avec ses matières.

---

## Phase 3 — Documents, le cœur de l'app (L) · priorité 1

- [ ] **Liste** `GET /documents` : nom, description, type (icône PDF/TXT/DOCX), date ; tri par date ; pull-to-refresh.
- [ ] **Upload** `POST /documents` en multipart (`FormData` dio) avec `file_picker` limité à `.pdf`, `.txt`, `.docx`.
  - Vérifier côté client la taille (≤ 10 Mo) et le nom (1 à 200 caractères), pour éviter un aller-retour inutile.
  - Barre de progression (`onSendProgress` de dio).
- [ ] **Téléchargement / ouverture** `GET /documents/{id}/download` : enregistrer avec `path_provider` puis ouvrir avec `open_filex` (ou partager avec `share_plus`).
- [ ] **Suppression** `DELETE /documents/{id}` avec confirmation, puis retrait de la liste.
- [ ] Gestion des erreurs propres au domaine : `upload_too_large`, `unsupported_or_malformed_file`, `invalid_metadata`, `storage_failure` (502), `document_not_found`.

**Fini quand** : on peut déposer un PDF depuis le téléphone, le retrouver après redémarrage, l'ouvrir, puis le supprimer.

➡️ **Fin des phases 0 à 3 = MVP Android utilisable.**

---

## Phase 4 — Rôles et administration (M) · priorité 2, à arbitrer

- [ ] `GET /roles/finduserroles?id=<me.id>` après login, gardé dans l'état de session.
- [ ] Affichage du rôle sur le profil ; masquer ce qui n'est pas autorisé (sans remplacer la vérification côté API).
- [ ] Écrans admin, si on les veut sur mobile :
  - créer une classe et une matière ; rechercher par nom (`searchbyname`) ;
  - assigner un utilisateur à une classe, une matière ou un rôle.
- ⚠️ Bloquant : l'API n'a **aucune route pour lister ou chercher des utilisateurs**, donc l'admin devrait saisir un ID à la main. À ajouter côté API avant de faire ces écrans.

---

## Phase 5 — Qualité et release Android (M) · priorité 2

- [ ] Tests unitaires des modèles (`fromJson` avec listes `null`, PascalCase) et des repositories (dio mocké avec `http_mock_adapter` ou `mocktail`).
- [ ] Tests widget : login (erreur affichée), redirection du router.
- [ ] `flutter analyze` + tests dans une CI GitHub Actions.
- [ ] Signature release (keystore hors du dépôt), icône et nom de l'app, splash natif (`flutter_native_splash`).
- [ ] API de prod en HTTPS uniquement ; HTTP en clair seulement en debug.

---

## Phase 6 — Desktop (S/M) · priorité 3, plus tard

- [ ] Activer la cible Windows (`flutter create --platforms=windows .`). `flutter_secure_storage`, `file_picker` et `open_filex` la supportent.
- [ ] Mise en page adaptative : `NavigationRail` au-delà de ~800 px, `NavigationBar` en bas sur mobile.
- [ ] Glisser-déposer pour l'upload (`desktop_drop`).

---

## Manques côté API repérés (à traiter dans `knowledgeKeeperApi`)

1. **`/auth/logout` absent** de `cmd/api/main.go` : le refresh token n'est jamais révoqué. À ajouter (le client Tauri l'appelait déjà).
2. **Écritures classes et matières non protégées** : `create`, `addusercohort`, `addusersubject` et les `remove…` n'ont que `RequireBearer`. N'importe quel utilisateur connecté peut créer une classe ou s'y ajouter. Ajouter `RequireAnyRole(…, "admin", "teacher")`.
3. **Casse JSON incohérente** : PascalCase pour rôles, classes et matières (pas de tags `json`), snake_case pour auth et documents. Ajouter des tags `json:"id"`, `json:"name"`… sur les structs du domaine (ou des DTO) pour harmoniser, et renvoyer `[]` plutôt que `null`.
4. **Pas de liste ni de recherche d'utilisateurs** : nécessaire pour l'administration (phase 4).
5. **Documents non rattachés à une matière ni à une classe** : aujourd'hui chacun ne voit que ses propres fichiers. Si l'idée est de partager le savoir dans une classe, il faudra un lien document ↔ matière/classe et une route « documents de ma classe ». C'est la prochaine grosse évolution produit.
6. `fetch_by_page` existe dans `app/` pour rôles, classes et matières mais n'est exposé par aucune route.

---

## Ordre conseillé

1. Phase 0, puis phase 1 : on a la parité avec Tauri.
2. Phase 2 (rapide), puis phase 3 : MVP.
3. En parallèle côté API : points 1, 2 et 3 des manques (petits et sans risque).
4. Phase 5 avant de distribuer l'APK à d'autres personnes.
5. Phases 4 et 6 selon les besoins réels.
