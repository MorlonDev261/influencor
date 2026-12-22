# Mode `reseller` (espace professionnel)

Code : `lib/features/reseller/`, page `/about` (`lib/features/about/`), état dans
`AppSettings` (`reseller`, `appMode`). Les écrans, l'API et la session sont
décrits dans [reseller-native.md](./reseller-native.md).

## Parcours

1. **Réglages → icône « ? »** (à droite de la ligne Influencor) ouvre `/about`.
2. **`/about` → « Accès professionnel »** ouvre `/pro` : présentation du
   programme, connexion et création de compte.
3. Une fois connecté : variable cachée `reseller = true`, mode `reseller`,
   ouverture de `/space`.
4. **Badge repliable** sous « Influencor » : `clipboard` / `reseller` (mots
   volontairement non traduits). Visible si `reseller = true` ou si l'on est dans
   l'espace reseller (pour toujours pouvoir revenir).
5. En mode `reseller`, l'espace occupe tout l'écran, avec sa propre navigation.
   Revenir à `clipboard` garde la session.
6. **Se déconnecter** révoque la session, efface le jeton, remet
   `reseller = false` et le mode `clipboard` en **une seule** écriture.

## Deeplinks

`https://reseller.poma-original.com/*` ouvre l'espace reseller d'Influencor
(Android App Links, `app_links`). Voir le projet `poma-original`,
`docs/03-mobile/deep-links.md` (assetlinks.json : Influencor en premier, puis
Pôma Original).

## Ce que `reseller = true` veut dire — et ne veut pas dire

- Il veut dire : **« une session a été créée »** (règle produit). Seul un compte
  qui a un espace revendeur (validé FULL ou « Revendeur simple » LITE, même
  suspendu) obtient une session : `POST /api/mobile/auth/login` refuse les
  autres (`NOT_RESELLER`). Pas d'inscription ni de candidature dans l'app : elles
  se font sur le site (`/devenir-revendeur`).
- Il **n'est jamais un contrôle d'accès**. Il vit côté client (modifiable sur un
  appareil débloqué) et ne fait que révéler le badge. Toute donnée ou action
  revendeur est protégée **côté serveur** (`auth()` sur chaque route
  `/api/reseller/*`). Ne jamais s'appuyer sur ce drapeau pour autoriser quoi que
  ce soit.
- Il retombe à `false` quand le serveur ferme la session (expiration, mot de
  passe changé) et lors de « Se déconnecter ».
