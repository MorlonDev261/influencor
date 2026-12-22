# Prompt : espace revendeur natif dans l'app Influencor

> À donner tel quel à un agent de code qui a accès aux deux dépôts.

## 1. Contexte

- `C:\Users\PC\Desktop\Mi Kandra\influencor` : app Flutter (`com.influencor.app`), Riverpod 3 sans génération de code, go_router, `http`, `flutter_secure_storage`.
- `C:\Users\PC\Desktop\Mi Kandra\poma-original` : site Next.js 16 (Auth.js v5, Prisma/Postgres, zod, bun). L'espace revendeur vit dans `src/app/(influencor)/` et `src/app/components/reseller/`.

Aujourd'hui, l'app ouvre `https://reseller.poma-original.com` dans une WebView.

**Objectif** : refaire tous ces écrans en widgets Flutter, alimentés par l'API JSON de poma-original. Plus aucune WebView dans le parcours revendeur. poma-original peut être modifié, mais le site et les anciennes versions de l'app doivent continuer à marcher sans changement.

## 2. Règles impératives

1. Ne commite rien, ne pousse rien, ne crée pas de branche.
2. Influencor contient du travail non commité (`reseller_config.dart`, `reseller_web_controller.dart`, `reseller_file_share.dart`, `reseller_mode.md`, `test/reseller_file_share_test.dart`). Ne l'écrase pas, ne le supprime pas.
3. Ne vide, ne réinitialise et ne migre jamais la base `poma` ni une base distante. Pour les essais, crée une base séparée et jetable. Le schéma se déploie par `db push` ; tout ajout doit être purement additif.
4. Ne touche à aucun secret ni à aucune URL de production dans un `.env`.
5. La version Google Play est construite avec `--dart-define=INFLUENCOR_RESELLER=false`. Elle ne doit contenir aucun accès à l'espace revendeur : ni route, ni bouton, ni lien.
6. Avant d'écrire du code Next.js, lis le guide concerné dans `node_modules/next/dist/docs/`.
7. Le serveur décide de tout : montants, droits, taux, disponibilité. Dart n'écrit en dur ni taux (20 %), ni durée (30 jours), ni parité ArCoin.
8. Les réactions aux erreurs se font sur `code` et le statut HTTP, jamais sur le texte du message.
9. Le jeton de session ne va que dans `flutter_secure_storage` : jamais dans les réglages JSON, les journaux ou une URL.

## 3. Lecture préalable

- poma : `docs/04-features/reseller-program.md`, `src/lib/auth.ts`, `src/lib/reseller-guard.ts`, `src/lib/reseller-rules.ts`, `src/hooks/queries/useReseller.ts` et `useResellerSpace.ts` (source de vérité des modèles Dart), `src/app/influencor-theme.css`, `src/app/components/reseller/**`.
- influencor : `docs/developer/architecture/{reseller-mode,routing,overview,data-and-state}.md`, `lib/features/reseller/**`, `lib/app/{router,app}.dart`, `lib/core/services/settings_service.dart`.

## 4. Partie A — poma-original

### A1. Session mobile

L'API ne reconnaît qu'un cookie de navigateur. Ajoute une session par jeton, sans toucher aux cookies du web.

- Modèle Prisma `MobileSession` : `id`, `tokenHash` (SHA-256, unique), `userId` (suppression en cascade), `deviceName?`, `platform?`, `createdAt`, `lastUsedAt`, `expiresAt`. Le jeton en clair n'est jamais stocké.
- Jeton opaque : préfixe `pma_` + 32 octets aléatoires. Durée 30 jours, prolongée à l'usage (une écriture par jour au plus).
- Dans `auth()` sans argument : si l'en-tête est `Authorization: Bearer pma_…`, la session vient **uniquement** du jeton (aucun repli sur le cookie). Les autres jetons Bearer (tâches planifiées, webhooks) ne changent pas de comportement.
- Une session mobile a toujours le rôle `CLIENT`, même pour un compte administrateur. Compte désactivé ou supprimé : session refusée.
- Connexion et vérification du mot de passe : une seule fonction, partagée par Auth.js et la route mobile (même limite de 8 échecs en 15 minutes, mêmes formes de numéro).

| Route | Rôle |
|---|---|
| `POST /api/mobile/auth/login` | `{identifier, password, twoFactorCode?, deviceName?, platform?}` → `{token, expiresAt, user}`. Codes : `INVALID_CREDENTIALS` 401, `TWO_FACTOR_REQUIRED` 401, `TWO_FACTOR_INVALID` 401, `ACCOUNT_DISABLED` 403, `RATE_LIMITED` 429 |
| `GET /api/mobile/auth/session` | utilisateur courant, ou 401 `UNAUTHENTICATED` |
| `POST /api/mobile/auth/logout` | supprime la session courante |

Inscription et mot de passe oublié : réutiliser `POST /api/auth/register` et `POST /api/auth/forgot-password`. Une réinitialisation ou un changement de mot de passe supprime les sessions mobiles du compte.

Google n'est pas proposé dans l'app Influencor aujourd'hui ; cela reste ainsi. Un compte créé avec Google obtient un mot de passe par « Mot de passe oublié ».

### A2. Données que seules les pages web possédaient

- `GET /api/reseller/withdrawals/:id` → `{receipt}` avec `withdrawalReceipt()`. Garde `requireResellerAccount` ; retrait d'un autre revendeur = 404.
- `GET /api/reseller/program/{about|terms}` → contenu structuré (sections et blocs). Extrais le texte des deux composants TSX dans un module partagé : la page web et l'app lisent la même source, taux et parité calculés. Le texte visible sur le site ne change pas.
- `GET /api/reseller/support` → téléphone, WhatsApp, horaires depuis `siteInfo`.
- Pastille de notifications : le moment « vu » est dans un cookie. Accepte en plus `?seenAt=<ms>` pour un client sans cookie.

### A3. Tests et documentation

Tests Bun : jeton valide, expiré, révoqué, compte désactivé, rôle abaissé, Bearer étranger ignoré, double authentification, limite d'essais, reçu d'autrui en 404. Mets à jour la documentation de l'API et du programme revendeur.

## 5. Partie B — socle Flutter

- `data/api/` : client HTTP unique (URL de base `https://poma-original.com`, remplaçable par `--dart-define=INFLUENCOR_API_URL=…`, HTTPS obligatoire hors debug), délai de 20 s, `ApiException(status, code, message, retryAfter)`, en-tête Bearer, 401 → fin de session.
- `data/models/` : modèles immuables avec `fromJson` tolérant (nombre entier ou décimal, champ absent).
- `data/session_store.dart` : jeton en stockage sécurisé.
- `application/` : fournisseur de session, puis un fournisseur par ressource, `autoDispose`, sans relance automatique sur erreur 4xx.
- `presentation/space/theme/` : couleurs `rs-*` claires et sombres de `influencor-theme.css`, en `ThemeExtension`.
- Formats : `1 234 Ar`, `1 234 ArCoin`, dates en français, heure de Madagascar pour les reçus et les périodes.
- Images : via `/_next/image` du site (redimensionnées, donc légères et toujours décodables), avec emplacement vide en cas d'échec.
- États communs : squelette, vide, erreur avec « Réessayer », hors ligne, suspendu, boutique à configurer, pagination.

### Navigation

Routes `/space/**` sous une coque propre. `/` en mode revendeur redirige vers `/space`.

| Compte | Barre du bas (< 840 px) | En plus sur grand écran |
|---|---|---|
| FULL | Accueil, Commandes, Ma boutique, Revenus | Clients, Statistiques |
| LITE | Accueil, Produits à partager, Mes partages, Mon portefeuille | — |

En-tête : marque, niveau, solde, cloche (FULL), thème, retour au presse-papiers, menu (aide, CGU, déconnexion). Retour système : page précédente, puis accueil, puis sortie.

Garde : sans session → connexion ; sans compte → candidature ; LITE → jamais d'écran FULL ; suspendu → écran de suspension avec le support.

## 6. Partie C — écrans à livrer

| Écran | Route | API | Points à ne pas oublier |
|---|---|---|---|
| Présentation | `/pro` | — | Devenir revendeur, Comment ça marche, Se connecter |
| Connexion, inscription, mot de passe oublié | `/pro/login`, `/pro/register`, `/pro/forgot`, `/pro/reset` | A1, register, forgot-password | code de double authentification, remplissage automatique, limite d'essais |
| Candidature | `/space/apply` | application, username-availability | vérification 400 ms après la frappe, suggestions, 10 à 2 000 caractères |
| En attente, refusé, suspendu | `/space` | `GET /api/reseller` | refus : « Récolter ma petite commission » et nouvelle demande |
| Accueil FULL | `/space` | dashboard, level, activity, orders | solde, étapes de mise en route, code promo, courbe d'activité |
| Accueil LITE | `/space` | referral, level, alerts | taux venu du serveur |
| Commandes | `/space/orders`, `/:ref` | orders | filtres statut et période, recherche, bilan du mois, appel du client |
| Clients | `/space/customers`, `/:id` | customers | identifiant encodé, note de confidentialité |
| Ma boutique | `/space/storefront` | storefront, upload/direct | aperçu en direct, images envoyées à l'enregistrement seulement, thèmes, partage social |
| Produits | `/space/products` | products | prix ≥ prix officiel, visibilité annulée en cas d'échec, verrou de configuration |
| Revenus | `/space/earnings` | earnings, trend | récompense et marge toujours séparées, mouvements récents |
| Retrait | feuille | withdrawals, payout | Mobile Money ou banque, un seul retrait en attente, mémoriser le compte |
| Reçu | `/space/withdrawals/:id` | A2 | partage en image PNG |
| Statistiques | `/space/stats` | stats | six périodes, meilleurs produits |
| Export | menu | exports | partage du fichier CSV |
| Notifications | `/space/notifications` | notifications, alerts | pagination par curseur, tout lire, réglages push et e-mail |
| Produits à partager, partages, portefeuille | `/space/share-products`, `/space/shares`, `/space/wallet` | referral/*, commissions, withdrawals | récompense réelle du porteur |
| Feuille de partage | feuille | — | WhatsApp, Facebook, Messenger, Telegram, X, SMS, e-mail, copie, QR code |
| Aide et CGU | `/pro/help`, `/pro/terms` | A2 | lisibles sans session |

Accessibilité : cibles de 48 px, libellés pour les icônes, texte agrandi à 200 % sans débordement, largeur 320 px, thèmes clair et sombre, animations réduites respectées.

## 7. Partie D — liens, notifications, WebView

- `https://reseller.poma-original.com/...` (App Links) et les notifications ouvrent la route native correspondante. Chemin inconnu → accueil de l'espace. Sans session, la page demandée s'ouvre après la connexion.
- Push : inscription du jeton FCM par le client HTTP après connexion ; suppression **avant** la déconnexion.
- Retire la WebView de tout le parcours. Les fichiers qui portent du travail non commité restent en place tant que leur propriétaire n'a pas donné son accord pour les supprimer.
- Build web de l'app : pas d'espace natif (CORS) ; bouton « Ouvrir dans le navigateur ».

## 8. Vérification

1. poma : type-check, lint, tests Bun.
2. influencor : `flutter analyze` sans alerte, `flutter test`, tests de formats, modèles, client, session, navigation, liens et écrans principaux (320 px, texte 200 %, sombre).
3. Essai réel : serveur poma local sur une base jetable, app lancée contre lui, parcours connexion → commandes → retrait → reçu → déconnexion.
4. Build avec `INFLUENCOR_RESELLER=false` : aucune route revendeur.

## 9. Bilan attendu

Tableau court : fait, vérifié (avec la preuve), non vérifié, à décider par le propriétaire. Aucune réussite annoncée sans l'avoir constatée.
