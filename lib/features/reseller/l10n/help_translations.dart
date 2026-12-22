/// « Comment ça marche », sentence by sentence: French, then English and
/// Malagasy. The terms are not here: the server sends them translated.
const helpTranslations = <String, (String, String)>{
  'Le programme': (
    'The programme',
    'Ny fandaharana',
  ),
  'Revendeur': (
    'Reseller',
    'Mpivarotra',
  ),
  'Votre boutique, votre nom, vos prix — et une récompense sur chaque vente. Voici exactement comment cela fonctionne.':
      (
    'Your shop, your name, your prices — and a reward on every sale. Here is exactly how it works.',
    'Ny fivarotanao, ny anaranao, ny vidinao — ary valisoa isaky ny varotra. Ity ny fomba fiasany marina.',
  ),
  '1. Le parcours, du début à la fin': (
    '1. The path, from start to finish',
    '1. Ny dingana, hatramin’ny voalohany ka hatramin’ny farany',
  ),
  "Tout commence par une candidature au programme revendeur. Notre équipe l'examine, puis rend une décision : la demande est **acceptée** ou **refusée**. Les deux issues mènent quelque part, mais pas au même endroit.":
      (
    'It all starts with an application to the reseller programme. Our team reviews it, then decides: the application is **accepted** or **declined**. Both lead somewhere, but not to the same place.',
    'Fangatahana hiditra amin’ny fandaharana mpivarotra no fiandohana. Dinihin’ny ekipanay izany, dia **ekena** na **lavina**. Samy misy tohiny izy roa, saingy tsy mitovy.',
  ),
  'Demande acceptée': (
    'Application accepted',
    'Fangatahana nekena',
  ),
  "Un nom d'utilisateur vous est attribué": (
    'You are given a username',
    'Omena solonanarana ianao',
  ),
  'Votre boutique vit sur username.poma-original.com': (
    'Your shop lives at username.poma-original.com',
    'Ao amin’ny username.poma-original.com ny fivarotanao',
  ),
  'Vous choisissez son nom et son thème': (
    'You choose its name and its theme',
    'Ianao no misafidy ny anarany sy ny lokony',
  ),
  'Vous définissez ensuite vos propres prix': (
    'You then set your own prices',
    'Avy eo ianao mametraka ny vidinao manokana',
  ),
  'Vous recevez la récompense complète, plus votre marge': (
    'You get the full reward, plus your markup',
    'Mahazo ny valisoa feno ianao, miampy ny tombonao',
  ),
  'Vous suivez vos commandes et vos clients': (
    'You follow your orders and your customers',
    'Manaraka ny kaomandinao sy ny mpanjifanao ianao',
  ),
  'Demande refusée': (
    'Application declined',
    'Fangatahana nolavina',
  ),
  "Aucun nom d'utilisateur revendeur": (
    'No reseller username',
    'Tsy misy solonanarana mpivarotra',
  ),
  'Aucun sous-domaine, aucune boutique': (
    'No subdomain, no shop',
    'Tsy misy zana-tsehatra, tsy misy fivarotana',
  ),
  'Aucun prix personnalisé, aucune marge': (
    'No price of your own, no markup',
    'Tsy misy vidiny manokana, tsy misy tombony',
  ),
  "Aucun accès aux clients d'une boutique": (
    'No access to the customers of a shop',
    'Tsy mahita ny mpanjifan’ny fivarotana',
  ),
  'Mais un lien personnel « ?ref= » et 20 % de la récompense normale': (
    'But a personal “?ref=” link and 20% of the normal reward',
    'Fa misy rohy manokana “?ref=” sy 20 % amin’ny valisoa mahazatra',
  ),
  '2. Vos prix se débloquent après la configuration': (
    '2. Your prices unlock after the setup',
    '2. Mivoha ny vidinao rehefa vita ny fanamboarana',
  ),
  "Pour définir vos propres prix, vous devez d'abord personnaliser le nom et le thème de votre boutique.":
      (
    'To set your own prices, you must first customise the name and the theme of your shop.',
    'Mba hametrahana ny vidinao manokana, dia tsy maintsy amboarinao aloha ny anarana sy ny lokon’ny fivarotanao.',
  ),
  'Être accepté ne suffit pas. Tant que votre boutique porte encore le nom de la plateforme et son thème par défaut, les contrôles de prix restent verrouillés. La raison est simple : un client qui achète chez vous doit reconnaître _votre_ boutique, pas une copie de la nôtre à un prix différent.':
      (
    "Being accepted is not enough. As long as your shop still has the platform's name and default theme, the price controls stay locked. The reason is simple: a customer who buys from you must recognise _your_ shop, not a copy of ours at a different price.",
    'Tsy ampy ny hoe nekena. Raha mbola ny anaran’ny sehatra sy ny loko tany am-boalohany no ao amin’ny fivarotanao, dia mijanona mihidy ny vidiny. Tsotra ny antony: ny mpanjifa mividy aminao dia tokony hahafantatra ny fivarotanao _manokana_, fa tsy kopian’ny anay amin’ny vidiny hafa.',
  ),
  'Demande validée': (
    'Application approved',
    'Fangatahana nankatoavina',
  ),
  'Choisir le nom de votre boutique': (
    'Choose the name of your shop',
    'Safidio ny anaran’ny fivarotanao',
  ),
  'Personnaliser votre thème': (
    'Customise your theme',
    'Amboary ny lokonao',
  ),
  'Définir vos prix': (
    'Set your prices',
    'Apetraho ny vidinao',
  ),
  'Partager votre boutique': (
    'Share your shop',
    'Zarao ny fivarotanao',
  ),
  "Le déblocage est immédiat : dès l'enregistrement du nom et du thème, les prix deviennent modifiables. Cette règle est appliquée côté serveur — elle ne peut pas être contournée depuis le navigateur.":
      (
    'Unlocking is immediate: as soon as the name and the theme are saved, prices can be changed. This rule is enforced by the server — it cannot be bypassed from the browser.',
    'Avy hatrany ny fivohana: raha vao voatahiry ny anarana sy ny loko, dia azo ovaina ny vidiny. Ny mpizara no mampihatra io fitsipika io — tsy azo dingana avy amin’ny navigateur.',
  ),
  '3. Prix officiel, votre prix, votre marge': (
    '3. Official price, your price, your markup',
    '3. Vidiny ofisialy, ny vidinao, ny tombonao',
  ),
  "Vous ne modifiez jamais le prix officiel de la plateforme. Vous ajoutez une marge par-dessus, qui ne s'applique qu'à votre boutique.":
      (
    "You never change the platform's official price. You add a markup on top, which applies to your shop only.",
    'Tsy manova ny vidiny ofisialin’ny sehatra mihitsy ianao. Manampy tombony eo amboniny ianao, izay mihatra amin’ny fivarotanao ihany.',
  ),
  'Prix officiel': (
    'Official price',
    'Vidiny ofisialy',
  ),
  '1 150 000 Ar': (
    '1 150 000 Ar',
    '1 150 000 Ar',
  ),
  'Prix de votre boutique': (
    'Price in your shop',
    'Vidiny ao amin’ny fivarotanao',
  ),
  '1 250 000 Ar': (
    '1 250 000 Ar',
    '1 250 000 Ar',
  ),
  'Votre marge': (
    'Your markup',
    'Ny tombonao',
  ),
  '+ 100 000 Ar': (
    '+ 100 000 Ar',
    '+ 100 000 Ar',
  ),
  'Votre marge en ArCoin': (
    'Your markup in ArCoin',
    'Ny tombonao amin’ny ArCoin',
  ),
  '+ 100 000 ArCoin': (
    '+ 100 000 ArCoin',
    '+ 100 000 ArCoin',
  ),
  'Récompense normale': (
    'Normal reward',
    'Valisoa mahazatra',
  ),
  '+ 50 000 ArCoin': (
    '+ 50 000 ArCoin',
    '+ 50 000 ArCoin',
  ),
  'Gain total pour vous': (
    'Total earned for you',
    'Totaly azonao',
  ),
  '150 000 ArCoin': (
    '150 000 ArCoin',
    '150 000 ArCoin',
  ),
  "Le point important : **modifier votre prix ne remplace pas la récompense normale, elle s'y ajoute**. Vous touchez la récompense plateforme _et_ la différence entre le prix officiel et votre prix de vente. Cette marge est facturée en Ariary puis convertie en ArCoin avant d'être ajoutée à la récompense.":
      (
    'The important point: **changing your price does not replace the normal reward, it comes on top of it**. You get the platform reward _and_ the difference between the official price and your selling price. This markup is charged in Ariary, then converted to ArCoin before being added to the reward.',
    'Ny zava-dehibe: **tsy manolo ny valisoa mahazatra ny fanovana ny vidinao, fa miampy eo amboniny**. Mahazo ny valisoan’ny sehatra _sy_ ny elanelana misy eo amin’ny vidiny ofisialy sy ny vidy amidinao ianao. Ariary no andoavana io tombony io, dia avadika ho ArCoin vao ampiana amin’ny valisoa.',
  ),
  "Votre prix ne peut pas être inférieur au prix officiel. Les montants sont calculés côté serveur à partir du catalogue, jamais à partir de ce qu'envoie le navigateur. {0}.":
      (
    'Your price cannot be lower than the official price. Amounts are computed by the server from the catalogue, never from what the browser sends. {0}.',
    'Tsy azo ambany noho ny vidiny ofisialy ny vidinao. Ny mpizara no mikajy ny vola avy amin’ny katalaogy, fa tsy avy amin’izay alefan’ny navigateur mihitsy. {0}.',
  ),
  '4. Comment une vente vous est attribuée': (
    '4. How a sale is credited to you',
    '4. Ahoana no isaina ho anao ny varotra',
  ),
  "**Depuis votre sous-domaine.** Une commande passée sur `votrenom.poma-original.com` vous est attribuée, et l'attribution est conservée 30 jours.":
      (
    '**From your subdomain.** An order placed on `votrenom.poma-original.com` is credited to you, and this lasts 30 days.',
    '**Avy amin’ny zana-tsehatrao.** Isaina ho anao ny kaomandy natao tao amin’ny `votrenom.poma-original.com`, ary maharitra 30 andro izany.',
  ),
  '**Depuis votre lien de partage.** Un lien `?ref=VOTRECODE` mémorise la même attribution, pour la même durée.':
      (
    '**From your share link.** A `?ref=VOTRECODE` link remembers the same thing, for the same time.',
    '**Avy amin’ny rohy zarainao.** Mitadidy izany koa ny rohy `?ref=VOTRECODE`, mandritra ny fotoana mitovy.',
  ),
  '**Avec votre code saisi au paiement.** Le client entre votre code : la vente vous revient, et il bénéficie de la réduction éventuellement configurée sur le produit.':
      (
    '**With your code entered at checkout.** The customer enters your code: the sale is yours, and they get the discount set on the product, if any.',
    '**Amin’ny kaodinao ampidirina rehefa mandoa.** Mampiditra ny kaodinao ny mpanjifa: anao ny varotra, ary mahazo ny fihenam-bidy napetraka amin’ilay entana izy, raha misy.',
  ),
  "**En cas de conflit, le sous-domaine est prioritaire.** Si un visiteur est sur votre boutique et qu'un lien `?ref=` d'un autre revendeur traîne dans l'URL, ce lien est ignoré : la vente reste entièrement à vous. Seul un code _saisi volontairement au paiement_ par l'acheteur partage la récompense à parts égales (50 / 50) entre le propriétaire de la boutique et le porteur du code. Votre marge, elle, n'est jamais partagée : c'est votre boutique qui l'a facturée.":
      (
    "**In case of conflict, the subdomain comes first.** If a visitor is in your shop and another reseller's `?ref=` link is still in the URL, that link is ignored: the sale stays entirely yours. Only a code _entered on purpose at checkout_ by the buyer splits the reward equally (50 / 50) between the owner of the shop and the holder of the code. Your markup is never shared: your shop is the one that charged it.",
    '**Raha misy fifandirana, ny zana-tsehatra no laharam-pahamehana.** Raha ao amin’ny fivarotanao ny mpitsidika ary misy rohy `?ref=` an’ny mpivarotra hafa mbola ao amin’ny URL, dia tsy raharahaina io rohy io: anao manontolo ny varotra. Ny kaody _ampidirin’ny mpividy an-tsitrapo rehefa mandoa_ ihany no mizara mitovy ny valisoa (50 / 50) eo amin’ny tompon’ny fivarotana sy ny tompon’ny kaody. Tsy zaraina mihitsy kosa ny tombonao: ny fivarotanao no nampandoa azy.',
  ),
  '5. Demande refusée : le Revendeur simple (20 %)': (
    '5. Application declined: the Simple reseller (20%)',
    '5. Fangatahana nolavina: ny Mpivarotra tsotra (20 %)',
  ),
  "Si votre demande de revendeur n'est pas acceptée, vous pouvez toujours recommander nos produits avec votre lien personnel. Publiez-les sur Facebook, TikTok, Instagram, WhatsApp ou vos autres réseaux, puis partagez le lien fourni par l'application.":
      (
    'If your reseller application is not accepted, you can still recommend our products with your personal link. Post them on Facebook, TikTok, Instagram, WhatsApp or your other networks, then share the link given by the app.',
    'Na tsy ekena aza ny fangatahanao ho mpivarotra, dia mbola afaka mampahafantatra ny entanay amin’ny rohinao manokana ianao. Avoaka amin’ny Facebook, TikTok, Instagram, WhatsApp na ny tambajotranao hafa izy ireo, dia zarao ny rohy omen’ny app.',
  ),
  "Ce mode n'est pas activé d'office : depuis votre espace revendeur, un bouton **« Récolter ma petite commission »** vous le propose. Tant que vous ne l'avez pas activé, aucun compte de partage n'est créé.":
      (
    'This mode is not turned on by itself: in your reseller space, a button **“Collect my small commission”** offers it to you. Until you turn it on, no sharing account is created.',
    'Tsy mandeha ho azy io fomba io: ao amin’ny toeranao mpivarotra, misy bokotra **“Haka ny komisiona keliko”** manolotra azy. Raha mbola tsy alefanao dia tsy misy kaonty fizarana foronina.',
  ),
  'partage → ?ref=X7K9P2 → commande → récompense': (
    'share → ?ref=X7K9P2 → order → reward',
    'fizarana → ?ref=X7K9P2 → kaomandy → valisoa',
  ),
  '20 % de la récompense normale — pas 20 % du prix du produit.': (
    '20% of the normal reward — not 20% of the product price.',
    '20 % amin’ny valisoa mahazatra — fa tsy 20 % amin’ny vidin’ny entana.',
  ),
  'Prix du produit': (
    'Product price',
    'Vidin’ny entana',
  ),
  '50 000 ArCoin': (
    '50 000 ArCoin',
    '50 000 ArCoin',
  ),
  'Votre récompense Revendeur simple': (
    'Your Simple reseller reward',
    'Ny valisoanao Mpivarotra tsotra',
  ),
  '10 000 ArCoin': (
    '10 000 ArCoin',
    '10 000 ArCoin',
  ),
  'Soit {0} × {1} = {2}.': (
    'That is {0} × {1} = {2}.',
    'Izany hoe {0} × {1} = {2}.',
  ),
  '6. Revendeur simple ou revendeur validé': (
    '6. Simple reseller or approved reseller',
    '6. Mpivarotra tsotra sa mpivarotra nankatoavina',
  ),
  'Fonction': (
    'Feature',
    'Asa',
  ),
  'Revendeur simple': (
    'Simple reseller',
    'Mpivarotra tsotra',
  ),
  'Revendeur validé': (
    'Approved reseller',
    'Mpivarotra nankatoavina',
  ),
  'Partager les produits': (
    'Share the products',
    'Mizara ny entana',
  ),
  'Oui': (
    'Yes',
    'Eny',
  ),
  'Lien personnel': (
    'Personal link',
    'Rohy manokana',
  ),
  'Récompense': (
    'Reward',
    'Valisoa',
  ),
  '20 % de la récompense normale': (
    '20% of the normal reward',
    '20 % amin’ny valisoa mahazatra',
  ),
  '100 %': (
    '100%',
    '100 %',
  ),
  "Nom d'utilisateur": (
    'Username',
    'Solonanarana',
  ),
  'Non': (
    'No',
    'Tsia',
  ),
  'Sous-domaine': (
    'Subdomain',
    'Zana-tsehatra',
  ),
  'Boutique personnalisée': (
    'Shop of your own',
    'Fivarotana manokana',
  ),
  'Modifier le thème': (
    'Change the theme',
    'Manova ny loko',
  ),
  'Modifier les prix': (
    'Change the prices',
    'Manova ny vidiny',
  ),
  'Oui, après configuration': (
    'Yes, after the setup',
    'Eny, rehefa vita ny fanamboarana',
  ),
  'Gagner une marge': (
    'Earn a markup',
    'Mahazo tombony',
  ),
  'Voir ses commandes': (
    'See your orders',
    'Mijery ny kaomandy',
  ),
  'Récompenses uniquement': (
    'Rewards only',
    'Valisoa ihany',
  ),
  'Voir ses clients (anonymisés)': (
    'See your customers (anonymised)',
    'Mijery ny mpanjifa (tsy misy anarana feno)',
  ),
  'Tableau de bord complet': (
    'Full dashboard',
    'Solaitra feno',
  ),
  'Redevenir candidat': (
    'Apply again',
    'Mametraka fangatahana indray',
  ),
  'Oui — même compte conservé': (
    'Yes — same account kept',
    'Eny — voatahiry ny kaonty',
  ),
  '—': (
    '—',
    '—',
  ),
  '7. Vos clients et leur vie privée': (
    '7. Your customers and their privacy',
    '7. Ny mpanjifanao sy ny tsiambaratelony',
  ),
  "Le revendeur peut suivre ses commandes et ses clients, mais seules les informations nécessaires à la coordination de livraison lui sont transmises. Les données d'identification civile restent protégées.":
      (
    'The reseller can follow their orders and customers, but only gets the information needed to coordinate delivery. Civil identity data stays protected.',
    'Afaka manaraka ny kaomandiny sy ny mpanjifany ny mpivarotra, saingy izay ilaina amin’ny fandrindrana ny fanaterana ihany no ampitaina aminy. Voaaro foana ny momba ny tena maha-izy ny olona.',
  ),
  'Ce que le revendeur voit': (
    'What the reseller sees',
    'Izay hitan’ny mpivarotra',
  ),
  "Un prénom d'usage (premier prénom uniquement)": (
    'A first name (the first one only)',
    'Fanampin’anarana iray (ny voalohany ihany)',
  ),
  'Un avatar de profil (comptes inscrits uniquement)': (
    'A profile picture (registered accounts only)',
    'Sary mombamomba (kaonty voasoratra ihany)',
  ),
  'Le numéro de téléphone — pour coordination de livraison': (
    'The phone number — to coordinate delivery',
    'Ny laharan-telefaonina — handrindrana ny fanaterana',
  ),
  'Le statut du compte : inscrit ou achat invité': (
    'The type of account: registered or guest purchase',
    'Ny karazana kaonty: voasoratra na tsy misy kaonty',
  ),
  'Le nombre de commandes': (
    'The number of orders',
    'Ny isan’ny kaomandy',
  ),
  'Le montant généré': (
    'The amount spent',
    'Ny vola nividianany',
  ),
  'La première et la dernière commande': (
    'The first and the last order',
    'Ny kaomandy voalohany sy farany',
  ),
  'Les produits achetés': (
    'The products bought',
    'Ny entana novidina',
  ),
  'Ce qui ne lui est jamais transmis': (
    'What they are never given',
    'Izay tsy ampitaina aminy mihitsy',
  ),
  "L'adresse e-mail": (
    'The email address',
    'Ny adiresy e-mail',
  ),
  "L'adresse postale exacte (rue, numéro, code postal)": (
    'The exact postal address (street, number, postcode)',
    'Ny adiresy marina (arabe, laharana, kaody paositra)',
  ),
  'La localisation ou les coordonnées GPS': (
    'The location or GPS coordinates',
    'Ny toerana misy azy na ny GPS',
  ),
  "Toute autre donnée d'identification civile": (
    'Any other civil identity data',
    'Izay momba ny tena maha-izy azy hafa rehetra',
  ),
  "Ces données ne sont pas masquées à l'affichage : elles ne sont tout simplement pas lues ni transmises par nos serveurs à l'espace revendeur. Le téléphone et la ville sont fournis uniquement pour permettre la coordination de livraison (CGU § 6). La livraison est assurée par Pôma Original.":
      (
    'This data is not just hidden on screen: our servers simply neither read it nor send it to the reseller space. The phone and the city are given only to coordinate delivery (Terms § 6). Delivery is handled by Pôma Original.',
    'Tsy hoe afenina amin’ny efijery fotsiny ireo: tsy vakin’ny mpizaranay mihitsy izy ireo ary tsy alefany any amin’ny toeran’ny mpivarotra. Ny telefaonina sy ny tanàna dia omena handrindrana ny fanaterana ihany (Fepetra § 6). Pôma Original no manao ny fanaterana.',
  ),
  '8. Le cycle de vie de vos gains': (
    '8. The life of your earnings',
    '8. Ny dingan’ny volanao azo',
  ),
  '**En attente** — la commande est passée, la récompense est réservée mais pas encore acquise.':
      (
    '**Pending** — the order is placed, the reward is set aside but not yet yours.',
    '**Miandry** — natao ny kaomandy, voatokana ny valisoa saingy mbola tsy anao.',
  ),
  '**Disponible** — la commande est payée : le montant rejoint votre solde et devient retirable.':
      (
    '**Available** — the order is paid: the amount joins your balance and can be withdrawn.',
    '**Azo alaina** — voaloa ny kaomandy: miditra ao amin’ny volanao izy ary azo alaina.',
  ),
  '**Payée** — le montant vous a été versé.': (
    '**Paid** — the amount has been sent to you.',
    '**Voaloa** — nalefa taminao ny vola.',
  ),
  '**Annulée** — la commande a été annulée ou remboursée : la récompense correspondante est annulée, et reprise sur votre solde si elle y avait déjà été créditée.':
      (
    '**Cancelled** — the order was cancelled or refunded: its reward is cancelled, and taken back from your balance if it had already been added.',
    '**Nofoanana** — nofoanana na naverina vola ny kaomandy: foanana ny valisoa momba azy, ary esorina amin’ny volanao raha efa niditra tao.',
  ),
  "Une vente non validée ne produit jamais un gain définitif. Les montants d'une commande passée sont figés au moment de la commande : un changement de prix ou de récompense ne réécrit pas rétroactivement ce qui vous était dû.":
      (
    'A sale that is not confirmed never gives a final gain. The amounts of an order are fixed when it is placed: a later change of price or reward does not rewrite what was owed to you.',
    'Ny varotra tsy voamarina dia tsy manome vola raikitra mihitsy. Raikitra amin’ny fotoana anaovana azy ny volan’ny kaomandy: tsy manova izay tokony ho azonao ny fiovan’ny vidiny na ny valisoa any aoriana.',
  ),
  "9. Ce qui n'est pas permis": (
    '9. What is not allowed',
    '9. Izay tsy azo atao',
  ),
  "Modifier un paramètre `ref` dans une URL pour vous attribuer la vente d'un autre : les codes sont vérifiés côté serveur et le sous-domaine reste prioritaire.":
      (
    "Changing a `ref` parameter in a URL to take someone else's sale: codes are checked by the server and the subdomain still comes first.",
    'Ny fanovana ny `ref` ao amin’ny URL mba haka ny varotry ny hafa: hamarinin’ny mpizara ny kaody ary mbola laharam-pahamehana ny zana-tsehatra.',
  ),
  'Multiplier les comptes pour cumuler des récompenses sur les mêmes achats.': (
    'Using several accounts to add up rewards on the same purchases.',
    'Ny fampiasana kaonty maro mba hanangonana valisoa amin’ny fividianana mitovy.',
  ),
  "**Acheter pour vous-même est permis.** Vous pouvez commander dans votre propre boutique, passer par votre propre lien, ou saisir votre propre code au paiement — y compris sur Pôma Original. Vous touchez alors vos gains habituels : la récompense normale, plus votre marge si la commande passe par votre boutique. Si vous saisissez votre code au paiement, vous bénéficiez _en plus_ de la réduction éventuellement configurée sur le produit, comme n'importe quel client.":
      (
    '**Buying for yourself is allowed.** You can order in your own shop, go through your own link, or enter your own code at checkout — including on Pôma Original. You then get your usual earnings: the normal reward, plus your markup if the order goes through your shop. If you enter your code at checkout, you _also_ get the discount set on the product, if any, like any customer.',
    '**Azo atao ny mividy ho an’ny tena.** Afaka manafatra ao amin’ny fivarotanao ianao, mandalo amin’ny rohinao, na mampiditra ny kaodinao rehefa mandoa — na ao amin’ny Pôma Original aza. Mahazo ny volanao mahazatra ianao amin’izay: ny valisoa mahazatra, miampy ny tombonao raha ao amin’ny fivarotanao ny kaomandy. Raha ampidirinao ny kaodinao rehefa mandoa, dia mahazo _koa_ ny fihenam-bidy napetraka amin’ilay entana ianao, raha misy, toy ny mpanjifa rehetra.',
  ),
  'Une même commande ne peut jamais produire deux fois la même récompense, y compris en cas de nouvelle tentative de paiement ou de notification répétée de la banque.':
      (
    'One order can never give the same reward twice, even if the payment is tried again or the bank sends its notification several times.',
    'Tsy afaka manome valisoa indroa mihitsy ny kaomandy iray, na averina aza ny fandoavana na maro aza ny fampilazan’ny banky.',
  ),
};
