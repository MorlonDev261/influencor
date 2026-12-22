# Espace revendeur natif

Code : `lib/features/reseller/`. Les écrans sont en Flutter et lisent l'API de
`poma-original` ; l'app ne contient pas de WebView.

Le passage entre `clipboard` et `reseller`, et le sens du drapeau `reseller`,
sont décrits dans [reseller-mode.md](./reseller-mode.md).

## Organisation

| Dossier | Contenu |
| --- | --- |
| `data/api/` | client HTTP, lecture JSON tolérante, un appel par méthode |
| `data/models/` | comptes, ventes, boutique, programme |
| `data/session_store.dart` | jeton, dans le stockage sécurisé uniquement |
| `l10n/` | `tr`, `trServer` et les traductions anglaises et malgaches |
| `domain/` | montants, dates, contrôles de saisie, liens, textes de partage |
| `application/` | session, données par écran, mise à jour en direct |
| `presentation/auth/` | `/pro/*` : connexion, mot de passe, aide |
| `presentation/space/` | `/space/*` : l'espace lui-même |

## Routes

`reseller_routes.dart` les déclare toutes, hors `AppShell`.

- Le routeur suit `appModeProvider` : en mode `reseller`, `/` mène à `/space` ;
  en mode `clipboard`, `/space/*` mène à `/`.
- `SpacePage` affiche la connexion sur place si la session manque, puis la page
  demandée.
- Chaque page demande un niveau d'accès (`SpaceNeed`) : `any`, `member` (tout
  revendeur) ou `full` (revendeur validé). Un « Revendeur simple » est ramené à
  `/space`.
- Avec `--dart-define=INFLUENCOR_RESELLER=false` (build sans l'espace), aucune de ces
  routes n'existe.

## Session

`POST /api/mobile/auth/login` renvoie un jeton `pma_…`, envoyé ensuite dans
l'en-tête `Authorization`. Il n'apparaît jamais dans une adresse, un journal, une
erreur ou `settings.json`.

- Un **401** sur un jeton envoyé ferme la session et affiche la connexion. Une
  panne réseau ou une erreur 5xx ne la ferme jamais.
- La déconnexion retire le jeton de notification, révoque la session côté serveur
  puis efface le jeton local, même hors ligne.
- Changer ou réinitialiser le mot de passe révoque toutes les sessions mobiles.
- Pas d'inscription dans l'app : un compte se crée sur le site. Un lien
  `/register` ouvre la connexion.
- « Supprimer mon compte » (menu de l'espace) appelle `DELETE /api/profile` :
  tout le compte Pôma Original est supprimé. Le serveur refuse (409) tant qu'une
  commande, une échéance, un solde ou un retrait est ouvert. Google Play et
  l'App Store exigent cette entrée ; ne pas la retirer.

Côté serveur : `docs/02-architecture/security-auth.md` dans `poma-original`.

## Règles à garder

- Décider sur `ApiException.code` ou `status`, jamais sur le message.
- Les montants, taux et droits viennent du serveur. L'app ne fait que des
  contrôles de confort avant l'envoi.
- Les pages Aide et Conditions viennent de `/api/reseller/program/*` : modifier le
  texte dans `poma-original` suffit.
- Les heures sont affichées à l'heure de Madagascar.
- Aucun texte visible sans `tr('…')` (voir « Langues »).

## Langues

L'espace suit la langue de l'app (français, anglais, malgache). Elle se change
dans les réglages, dans le menu de l'espace ou en haut des pages de connexion,
et s'applique aussitôt sans effacer une saisie en cours.

- La phrase française est la clé : `tr('Bonjour {0}', [nom])`, et
  `trn(n, '{0} vente', '{0} ventes')` pour un nombre. La traduction s'ajoute dans
  `l10n/space_translations.dart`. Une phrase sans traduction s'affiche en
  français, mais un test échoue.
- Traduire à l'affichage, jamais dans une constante, un modèle ou une route : la
  langue peut changer pendant que la page est ouverte.
- Écrire des phrases entières. L'ordre des mots change d'une langue à l'autre.
- Le serveur écrit en français. `trServer(texte)` traduit ce que
  `l10n/server_translations.dart` connaît (erreurs, notifications, reçus,
  étapes) et laisse le reste tel quel. Après un changement de message dans
  `poma-original`, mettre ce fichier à jour : sinon la phrase reste en français.
- « Comment ça marche » est traduit phrase par phrase dans
  `l10n/help_translations.dart`. Même règle si le texte du site change.
- Les conditions sont traduites par `poma-original`
  (`/api/reseller/program/terms/fr|en|mg`), pas ici. Seul le français engage :
  le serveur envoie une note qui le dit. Un lien `/terms/en` ouvre la page dans
  cette langue, tant que le lecteur n'en choisit pas une autre.
- Restent aussi en français : noms des produits, motifs écrits par l'équipe,
  fichiers exportés, e-mails et notifications push envoyés par le serveur.

## Liens et notifications

`spaceRouteFor` traduit une adresse `https://reseller.poma-original.com/*` en
route native ; une adresse inconnue de cet hôte ouvre `/space`, un autre hôte est
ignoré. Les notifications touchées passent par la même fonction.

Chaque événement a son canal Android, donc son son (`NotificationChannels.kt`) ;
le serveur nomme le canal (`InfluencorChannel` dans `push-provider.ts`). Les sons
« Cristal » viennent de `tools/make_notification_sounds.py`. Un canal garde le son
de sa création : changer un son demande un nouvel identifiant, des deux côtés.
App ouverte, c'est l'app qui affiche la notification (`ResellerPush`).

| Canal | Événements |
|---|---|
| `influencor_commande` | Nouvelle commande |
| `influencor_validee` | Commande validée |
| `influencor_retrait` | Retrait validé, retrait payé |
| `influencor_attention` | Commande annulée, retrait refusé |
| `influencor_info` | Bonus, solde ajusté, candidature |

Sans `android/app/google-services.json` (projet Firebase `poma-original`, app
`com.influencor.app`), l'app fonctionne mais ne reçoit aucune notification.

Un lien n'est confié au système que si son schéma est dans
`ResellerConfig.externalSchemes` (`openOutside`).

## Mise à jour en direct

`application/live_updates.dart` garde un flux ouvert vers `/api/realtime` tant
qu'une page de l'espace est visible. Le serveur y dit ce qui a changé, sans le
contenu ; l'app relit alors les données affichées (`spaceRevisionProvider`).

- App en arrière-plan : le flux est fermé. Au retour, le serveur donne ce qui a été
  manqué.
- Sans flux (réseau, serveur plus ancien) : tout est relu chaque minute.
- Les listes relisent les pages déjà chargées et gardent leur position ; une saisie
  en cours n'est jamais remplacée.
- Une nouvelle donnée n'a rien à déclarer ici, sauf si elle dépend d'un sujet absent
  de `_shown`.

Côté serveur : `docs/02-architecture/realtime.md` dans `poma-original`.

## Version web

L'API n'accepte pas les appels d'un autre site (CORS) : dans un navigateur,
l'espace propose d'ouvrir `reseller.poma-original.com`.

## Essayer contre un serveur local

```powershell
flutter run -d windows --dart-define=INFLUENCOR_API_URL=http://localhost:3000
```

L'adresse `http` n'est acceptée qu'en mode debug.

## Tests

- `test/reseller_domain_test.dart` : client, modèles, formats, liens.
- `test/reseller_space_test.dart` : toutes les pages à 320 px, à 200 % de taille
  de texte et sur ordinateur, connexion, accès, retrait, boutique.
- `test/reseller_live_test.dart` : mise à jour en direct, coupure, arrière-plan.
- `test/reseller_language_test.dart` : aucune clé sans traduction, aucun texte
  français oublié en anglais et en malgache, changement de langue en direct.
- `test/fixtures/reseller_api.json` : réponses enregistrées d'un vrai serveur
  rempli de données de démonstration.
