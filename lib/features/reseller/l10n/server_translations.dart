/// Short texts written by the server (src/ in poma-original): French, then
/// English and Malagasy. `{0}` stands for a variable part.
const serverTranslations = <String, (String, String)>{
  'Non authentifié.': (
    'You are not signed in.',
    'Tsy tafiditra ianao.',
  ),
  'Authentification requise.': (
    'You must sign in.',
    'Tsy maintsy miditra ianao.',
  ),
  'Accès refusé.': (
    'Access denied.',
    'Tsy mahazo miditra.',
  ),
  'Profil revendeur introuvable.': (
    'Reseller profile not found.',
    'Tsy hita ny mombamomba ny mpivarotra.',
  ),
  'Votre compte revendeur est suspendu.': (
    'Your reseller account is suspended.',
    'Naato ny kaontinao mpivarotra.',
  ),
  'Votre compte revendeur est actuellement suspendu.': (
    'Your reseller account is currently suspended.',
    'Naato amin’izao fotoana izao ny kaontinao mpivarotra.',
  ),
  'Cette fonctionnalité est réservée aux revendeurs validés.': (
    'This feature is for approved resellers only.',
    'Ho an’ny mpivarotra nankatoavina ihany ity.',
  ),
  "Vous devez d'abord personnaliser le nom et le thème de votre boutique avant de pouvoir modifier les prix.":
      (
    'You must customise the name and the theme of your shop before you can change prices.',
    'Tsy maintsy amboarinao aloha ny anarana sy ny lokon’ny fivarotanao vao afaka manova ny vidiny.',
  ),
  'La marge indiquée est invalide.': (
    'This markup is not valid.',
    'Tsy marina io tombony io.',
  ),
  'Marge invalide.': (
    'This markup is not valid.',
    'Tsy marina io tombony io.',
  ),
  'Prix invalide.': (
    'This price is not valid.',
    'Tsy marina io vidiny io.',
  ),
  'Votre prix ne peut pas être inférieur au prix officiel : la marge doit être positive ou nulle.':
      (
    'Your price cannot be lower than the official price.',
    'Tsy azo ambany noho ny vidiny ofisialy ny vidinao.',
  ),
  'La marge ne peut pas dépasser {0} Ar.': (
    'The markup cannot be more than {0} Ar.',
    'Tsy azo mihoatra ny {0} Ar ny tombony.',
  ),
  'Indiquez une marge ou un prix boutique.': (
    'Enter a markup or a shop price.',
    'Ampidiro ny tombony na ny vidiny ao amin’ny fivarotana.',
  ),
  'Produit introuvable.': (
    'Product not found.',
    'Tsy hita ny entana.',
  ),
  'Produit retiré du catalogue': (
    'Product removed from the catalogue',
    'Entana nesorina tao amin’ny katalaogy',
  ),
  'Commande introuvable.': (
    'Order not found.',
    'Tsy hita ny kaomandy.',
  ),
  'Client introuvable.': (
    'Customer not found.',
    'Tsy hita ny mpanjifa.',
  ),
  'Document introuvable.': (
    'Document not found.',
    'Tsy hita ny tahirin-kevitra.',
  ),
  'Retrait introuvable.': (
    'Withdrawal not found.',
    'Tsy hita ny fakana vola.',
  ),
  'Export inconnu.': (
    'Unknown export.',
    'Tsy fantatra io rakitra io.',
  ),
  "Trop d'exports d'affilée. Réessayez dans quelques minutes.": (
    'Too many exports in a row. Try again in a few minutes.',
    'Be loatra ny rakitra nalaina. Andramo indray afaka minitra vitsy.',
  ),
  'Corps de requête invalide.': (
    'The request is not valid.',
    'Tsy marina ny fangatahana.',
  ),
  'Corps JSON invalide.': (
    'The request is not valid.',
    'Tsy marina ny fangatahana.',
  ),
  'Données invalides.': (
    'Some information is not valid.',
    'Misy angona tsy marina.',
  ),
  'Formulaire invalide': (
    'The form is not valid.',
    'Tsy marina ny taratasy fenoina.',
  ),
  'Trop de tentatives. Réessayez plus tard.': (
    'Too many attempts. Try again later.',
    'Be loatra ny andrana. Andramo indray any aoriana.',
  ),
  'Trop de tentatives. Réessayez dans un instant.': (
    'Too many attempts. Try again in a moment.',
    'Be loatra ny andrana. Andramo indray afaka kelikely.',
  ),
  'Trop de tentatives. Réessayez dans quelques minutes.': (
    'Too many attempts. Try again in a few minutes.',
    'Be loatra ny andrana. Andramo indray afaka minitra vitsy.',
  ),
  'Trop de vérifications. Patientez un instant.': (
    'Too many checks. Wait a moment.',
    'Be loatra ny fanamarinana. Miandrasa kely.',
  ),
  'Trop de requêtes.': (
    'Too many requests.',
    'Be loatra ny fangatahana.',
  ),
  'Ce compte est suspendu. Contactez le support.': (
    'This account is suspended. Contact support.',
    'Naato ity kaonty ity. Mifandraisa amin’ny mpanampy.',
  ),
  'Identifiant ou mot de passe incorrect.': (
    'Wrong email, phone or password.',
    'Diso ny e-mail, ny telefaonina na ny teny miafina.',
  ),
  'Code incorrect ou déjà utilisé.': (
    'Wrong code, or code already used.',
    'Diso ny kaody, na efa nampiasaina.',
  ),
  'Le nom doit contenir au moins 2 caractères': (
    'The name must be at least 2 characters long.',
    'Tokony hisy litera 2 farafahakeliny ny anarana.',
  ),
  'Le nom est trop long': (
    'The name is too long.',
    'Lava loatra ny anarana.',
  ),
  'Le numéro de téléphone est requis': (
    'The phone number is required.',
    'Ilaina ny laharan-telefaonina.',
  ),
  'Numéro invalide. Pays acceptés : {0}.': (
    'Invalid number. Accepted countries: {0}.',
    'Tsy marina ny laharana. Firenena ekena: {0}.',
  ),
  'Saisissez un email valide. Numéro invalide. Pays acceptés : {0}.': (
    'Enter a valid email or phone number. Accepted countries: {0}.',
    'Ampidiro e-mail na laharana marina. Firenena ekena: {0}.',
  ),
  'Adresse email invalide': (
    'This email address is not valid.',
    'Tsy marina io adiresy e-mail io.',
  ),
  "L'email est trop long": (
    'The email address is too long.',
    'Lava loatra ny adiresy e-mail.',
  ),
  'Email ou téléphone requis': (
    'Enter your email or phone number.',
    'Ampidiro ny e-mail na ny telefaoninao.',
  ),
  'Le mot de passe est requis': (
    'Enter your password.',
    'Ampidiro ny teny miafinao.',
  ),
  'Le mot de passe doit contenir au moins {0} caractères': (
    'The password must be at least {0} characters long.',
    'Tokony hisy litera {0} farafahakeliny ny teny miafina.',
  ),
  'Le mot de passe est trop long': (
    'The password is too long.',
    'Lava loatra ny teny miafina.',
  ),
  'Les mots de passe ne correspondent pas': (
    'The passwords do not match.',
    'Tsy mitovy ny teny miafina.',
  ),
  'Un utilisateur avec ce numéro de téléphone existe déjà': (
    'An account with this phone number already exists.',
    'Efa misy kaonty mampiasa io laharana io.',
  ),
  'Un utilisateur avec cet email existe déjà': (
    'An account with this email already exists.',
    'Efa misy kaonty mampiasa io e-mail io.',
  ),
  "Erreur lors de l'inscription": (
    'The account could not be created.',
    'Tsy voaforona ny kaonty.',
  ),
  'Si un compte existe avec cet identifiant et un email associé, un lien de réinitialisation vient de lui être envoyé.':
      (
    'If an account with an email address matches, a reset link has just been sent to it.',
    'Raha misy kaonty manana e-mail mifanaraka amin’izany, dia vao nandefasana rohy fanovana teny miafina izy.',
  ),
  'Ce lien de réinitialisation est invalide ou a expiré. Refaites une demande.':
      (
    'This reset link is not valid or has expired. Ask for a new one.',
    'Tsy marina na lany daty io rohy io. Mangataha rohy vaovao.',
  ),
  'Vous êtes déjà revendeur.': (
    'You are already a reseller.',
    'Efa mpivarotra ianao.',
  ),
  'Vous avez déjà une candidature en attente de validation.': (
    'You already have an application awaiting approval.',
    'Efa manana fangatahana miandry fankatoavana ianao.',
  ),
  'Votre candidature a déjà été approuvée.': (
    'Your application has already been approved.',
    'Efa nankatoavina ny fangatahanao.',
  ),
  'Le username est requis.': (
    'The username is required.',
    'Ilaina ny solonanarana.',
  ),
  'Ce username est réservé. Veuillez en choisir un autre.': (
    'This username is reserved. Choose another one.',
    'Voatokana io solonanarana io. Misafidiana hafa.',
  ),
  'Ce username est déjà pris. Choisissez-en un autre.': (
    'This username is already taken. Choose another one.',
    'Efa misy mampiasa io solonanarana io. Misafidiana hafa.',
  ),
  'Ce username est déjà pris.': (
    'This username is already taken.',
    'Efa misy mampiasa io solonanarana io.',
  ),
  'Le username doit contenir au moins {0} caractères.': (
    'The username must be at least {0} characters long.',
    'Tokony hisy litera {0} farafahakeliny ny solonanarana.',
  ),
  'Username trop long.': (
    'The username is too long.',
    'Lava loatra ny solonanarana.',
  ),
  'Ce code est déjà utilisé. Choisissez-en un autre.': (
    'This code is already used. Choose another one.',
    'Efa misy mampiasa io kaody io. Misafidiana hafa.',
  ),
  'C’est déjà votre code actuel.': (
    'This is already your code.',
    'Io ihany no kaodinao ankehitriny.',
  ),
  'Vous avez déjà changé de code {0} fois ces {1} derniers jours. Réessayez plus tard.':
      (
    'You have already changed your code {0} times in the last {1} days. Try again later.',
    'Efa novainao in-{0} ny kaodinao tao anatin’ny {1} andro. Andramo indray any aoriana.',
  ),
  'Nombre maximal de changements de code atteint. Contactez le support.': (
    'You have reached the maximum number of code changes. Contact support.',
    'Tratra ny fetran’ny fanovana kaody. Mifandraisa amin’ny mpanampy.',
  ),
  'Le code doit faire entre {0} et {1} caractères.': (
    'The code must be {0} to {1} characters long.',
    'Tokony ho {0} ka hatramin’ny {1} litera ny kaody.',
  ),
  'Ce code est réservé. Choisissez-en un autre.': (
    'This code is reserved. Choose another one.',
    'Voatokana io kaody io. Misafidiana hafa.',
  ),
  'Minimum {0} caractères.': (
    'At least {0} characters.',
    'Litera {0} farafahakeliny.',
  ),
  'Maximum {0} caractères.': (
    'At most {0} characters.',
    'Litera {0} raha be indrindra.',
  ),
  'Ce nom ne peut pas être vide.': (
    'This name cannot be empty.',
    'Tsy azo foana io anarana io.',
  ),
  'Couleur invalide.': (
    'This colour is not valid.',
    'Tsy marina io loko io.',
  ),
  'URL invalide.': (
    'This link is not valid.',
    'Tsy marina io rohy io.',
  ),
  'Identifiant invalide (lettres, chiffres, _).': (
    'This handle is not valid (letters, digits, _).',
    'Tsy marina io anarana io (litera, isa, _).',
  ),
  'Utilisez une image envoyée depuis la page « Ma boutique ».': (
    'Use a picture sent from the “My shop” page.',
    'Ampiasao ny sary nalefa avy ao amin’ny pejy “Ny fivarotako”.',
  ),
  'Quota de téléversement atteint.': (
    'You have sent too many files. Try again later.',
    'Be loatra ny rakitra nalefa. Andramo indray any aoriana.',
  ),
  'Taille de fichier invalide.': (
    'The size of the file is not valid.',
    'Tsy marina ny haben’ny rakitra.',
  ),
  'Le fichier dépasse la taille maximale de {0} Mo.': (
    'The file is larger than {0} MB.',
    'Mihoatra ny {0} Mo ny rakitra.',
  ),
  'Format non supporté.': (
    'This format is not supported.',
    'Tsy raisina io endrika io.',
  ),
  "Le contenu du fichier n'est pas une image valide.": (
    'The file is not a valid picture.',
    'Tsy sary marina io rakitra io.',
  ),
  'Ticket de téléversement invalide ou expiré.': (
    'The file could not be sent. Try again.',
    'Tsy lasa ny rakitra. Andramo indray.',
  ),
  'Échec du téléversement direct.': (
    'The file could not be sent. Try again.',
    'Tsy lasa ny rakitra. Andramo indray.',
  ),
  'Choisissez un opérateur.': (
    'Choose an operator.',
    'Misafidiana mpandraharaha.',
  ),
  'Saisissez le numéro Mobile Money.': (
    'Enter the Mobile Money number.',
    'Ampidiro ny laharana Mobile Money.',
  ),
  'Nom du titulaire trop long.': (
    "The account holder's name is too long.",
    'Lava loatra ny anaran’ny tompon’ny kaonty.',
  ),
  'Saisissez un montant valide.': (
    'Enter a valid amount.',
    'Ampidiro vola marina.',
  ),
  'Montant trop bas. Minimum de retrait : {0}.': (
    'Amount too low. Minimum withdrawal: {0}.',
    'Kely loatra ny vola. Farafahakeliny azo alaina: {0}.',
  ),
  'Informations de paiement invalides.': (
    'The payment information is not valid.',
    'Tsy marina ny momba ny fandoavana.',
  ),
  'Vous avez déjà une demande de retrait en cours.': (
    'You already have a withdrawal request in progress.',
    'Efa manana fangatahana fakana vola mandeha ianao.',
  ),
  'Impossible de créer le retrait.': (
    'The withdrawal could not be created.',
    'Tsy voaforona ny fakana vola.',
  ),
  'Cette demande a déjà été traitée : elle ne peut plus être annulée.': (
    'This request has already been handled: it can no longer be cancelled.',
    'Efa voakarakara io fangatahana io: tsy azo foanana intsony.',
  ),
  'Annulation impossible. Réessayez.': (
    'The request could not be cancelled. Try again.',
    'Tsy voafoana. Andramo indray.',
  ),
  "Le mode Revendeur simple s'active après l'examen d'une candidature revendeur.":
      (
    'Simple reseller mode can be turned on after a reseller application has been reviewed.',
    'Rehefa voadinika ny fangatahana ho mpivarotra vao azo alefa ny fomba Mpivarotra tsotra.',
  ),
  'Activation impossible pour le moment. Réessayez.': (
    'It cannot be turned on for now. Try again.',
    'Tsy azo alefa aloha izao. Andramo indray.',
  ),
  'nouveau': (
    'new',
    'vaovao',
  ),
  'fidèle': (
    'loyal',
    'mahatoky',
  ),
  'inactif': (
    'inactive',
    'tsy mavitrika',
  ),
  'Nouveau': (
    'New',
    'Vaovao',
  ),
  '{0} de la récompense normale': (
    '{0} of the normal reward',
    '{0} amin’ny valisoa mahazatra',
  ),
  'Nom personnalisé': (
    'Name customised',
    'Voaova ny anarana',
  ),
  'Thème personnalisé': (
    'Theme customised',
    'Voaova ny loko',
  ),
  'Prix personnalisés débloqués': (
    'Your own prices are unlocked',
    'Azo ovaina izao ny vidiny',
  ),
  'Votre candidature de revendeur a été acceptée.': (
    'Your reseller application was accepted.',
    'Nekena ny fangatahanao ho mpivarotra.',
  ),
  'Le nom que vos clients verront à la place du nom de la plateforme.': (
    "The name your customers will see instead of the platform's.",
    'Ny anarana ho hitan’ny mpanjifanao hisolo ny anaran’ny sehatra.',
  ),
  'Les couleurs de votre boutique.': (
    'The colours of your shop.',
    'Ny lokon’ny fivarotanao.',
  ),
  'Vous pouvez ajouter votre marge sur chaque produit.': (
    'You can add your markup on each product.',
    'Azonao ampiana tombony ny entana tsirairay.',
  ),
  'Disponible une fois le nom et le thème enregistrés.': (
    'Available once the name and the theme are saved.',
    'Azo atao rehefa voatahiry ny anarana sy ny loko.',
  ),
  'Publiez votre lien sur vos réseaux pour recevoir vos premières commandes.': (
    'Post your link on your networks to get your first orders.',
    'Avoaka amin’ny tambajotranao ny rohinao mba hahazoana ny kaomandy voalohany.',
  ),
  'Coucher de soleil': (
    'Sunset',
    'Filentehan’ny masoandro',
  ),
  'Forêt': (
    'Forest',
    'Ala',
  ),
  'Raisin': (
    'Grape',
    'Voaloboka',
  ),
  'Graphite': (
    'Graphite',
    'Grafita',
  ),
  'Lun – Sam · {0}': (
    'Mon – Sat · {0}',
    'Alats – Sab · {0}',
  ),
  'Paiement réussi': (
    'Payment successful',
    'Vita ny fandoavana',
  ),
  'Demande de retrait envoyée': (
    'Withdrawal request sent',
    'Lasa ny fangatahana fakana vola',
  ),
  'Retrait validé': (
    'Withdrawal approved',
    'Nankatoavina ny fakana vola',
  ),
  'Retrait refusé': (
    'Withdrawal declined',
    'Nolavina ny fakana vola',
  ),
  'Retrait annulé': (
    'Withdrawal cancelled',
    'Nofoanana ny fakana vola',
  ),
  'Retrait payé': (
    'Withdrawal paid',
    'Voaloa ny fakana vola',
  ),
  'Le montant a été envoyé sur votre compte bancaire. Le montant peut mettre quelques minutes à apparaître.':
      (
    'The amount was sent to your bank account. It may take a few minutes to appear.',
    'Nalefa tany amin’ny kaontinao any amin’ny banky ny vola. Mety haharitra minitra vitsy vao hiseho.',
  ),
  'Le montant a été envoyé sur votre compte {0}. Le montant peut mettre quelques minutes à apparaître.':
      (
    'The amount was sent to your {0} account. It may take a few minutes to appear.',
    'Nalefa tany amin’ny kaontinao {0} ny vola. Mety haharitra minitra vitsy vao hiseho.',
  ),
  '{0} ont été envoyés sur votre compte bancaire. Le montant peut mettre quelques minutes à apparaître.':
      (
    '{0} was sent to your bank account. It may take a few minutes to appear.',
    '{0} no nalefa tany amin’ny kaontinao any amin’ny banky. Mety haharitra minitra vitsy vao hiseho.',
  ),
  '{0} ont été envoyés sur votre compte {1}. Le montant peut mettre quelques minutes à apparaître.':
      (
    '{0} was sent to your {1} account. It may take a few minutes to appear.',
    '{0} no nalefa tany amin’ny kaontinao {1}. Mety haharitra minitra vitsy vao hiseho.',
  ),
  'Votre demande sera vérifiée, puis payée par {0}. Revenez sur cette page pour suivre son avancement.':
      (
    'Your request will be checked, then paid by {0}. Come back to this page to follow it.',
    'Hamarinina ny fangatahanao, dia aloa amin’ny {0}. Miverena eto amin’ity pejy ity hanaraka azy.',
  ),
  'Votre demande est acceptée. Le paiement par {0} est en cours.': (
    'Your request is accepted. Payment by {0} is under way.',
    'Nekena ny fangatahanao. Eo am-pandoavana amin’ny {0}.',
  ),
  'Ce retrait n’a pas pu être payé : le montant est revenu dans votre solde.': (
    'This withdrawal could not be paid: the amount is back in your balance.',
    'Tsy voaloa ity fakana vola ity: niverina ao amin’ny volanao ny sandany.',
  ),
  'Vous avez annulé cette demande : le montant est revenu dans votre solde.': (
    'You cancelled this request: the amount is back in your balance.',
    'Nofoananao ity fangatahana ity: niverina ao amin’ny volanao ny sandany.',
  ),
  'Moyen de paiement': (
    'Payment method',
    'Fomba fandoavana',
  ),
  'Titulaire': (
    'Account holder',
    'Tompon’ny kaonty',
  ),
  'Banque': (
    'Bank',
    'Banky',
  ),
  'RIB': (
    'RIB',
    'RIB',
  ),
  'Compte': (
    'Account',
    'Kaonty',
  ),
  'Numéro': (
    'Number',
    'Laharana',
  ),
  'Montant envoyé': (
    'Amount sent',
    'Vola nalefa',
  ),
  'Référence': (
    'Reference',
    'Laharam-panondro',
  ),
  'Demandé le': (
    'Requested on',
    'Nangatahana ny',
  ),
  'Payé le': (
    'Paid on',
    'Voaloa ny',
  ),
  'Traité le': (
    'Handled on',
    'Voakarakara ny',
  ),
  'Annulé le': (
    'Cancelled on',
    'Nofoanana ny',
  ),
  'N° de retrait': (
    'Withdrawal no.',
    'Laharan’ny fakana vola',
  ),
  'votre boutique': (
    'your shop',
    'ny fivarotanao',
  ),
  'votre code promo': (
    'your promo code',
    'ny kaody promo-nao',
  ),
  'Nouvelle commande': (
    'New order',
    'Kaomandy vaovao',
  ),
  'Nouvelle commande #{0}': (
    'New order #{0}',
    'Kaomandy vaovao #{0}',
  ),
  'Achat personnel #{0}': (
    'Personal purchase #{0}',
    'Fividianana manokana #{0}',
  ),
  'Une commande vient de passer par votre boutique.': (
    'An order has just come through your shop.',
    'Vao nisy kaomandy tao amin’ny fivarotanao.',
  ),
  '{0} via {1}. Gain prévu : {2}, crédité au paiement.': (
    '{0} through {1}. Expected earnings: {2}, added when it is paid.',
    '{0} avy amin’ny {1}. Vola antenaina: {2}, hampidirina rehefa voaloa.',
  ),
  'Nouvelle vente': (
    'New sale',
    'Varotra vaovao',
  ),
  'Achat personnel validé': (
    'Personal purchase confirmed',
    'Voamarina ny fividianana manokana',
  ),
  'Votre propre achat a été validé : vos gains habituels sont crédités.': (
    'Your own purchase is confirmed: your usual earnings are added.',
    'Voamarina ny fividiananao: nampidirina ny volanao mahazatra.',
  ),
  'Votre follower {0} a acheté dans votre boutique.': (
    'Your follower {0} bought from your shop.',
    'Nividy tao amin’ny fivarotanao i {0}, mpanaraka anao.',
  ),
  'Commande annulée': (
    'Order cancelled',
    'Kaomandy nofoanana',
  ),
  'La commande #{0} a été annulée.': (
    'Order #{0} was cancelled.',
    'Nofoanana ny kaomandy #{0}.',
  ),
  'Commission annulée': (
    'Commission cancelled',
    'Komisiona nofoanana',
  ),
  'Commission partiellement annulée': (
    'Commission partly cancelled',
    'Komisiona nofoanana ampahany',
  ),
  'La commission de {0} ArCoin liée à cette commande a été annulée.': (
    'The commission of {0} ArCoin for this order was cancelled.',
    'Nofoanana ny komisiona {0} ArCoin momba io kaomandy io.',
  ),
  'La commission de {0} ArCoin liée à la commande #{1} a été annulée (remboursement).':
      (
    'The commission of {0} ArCoin for order #{1} was cancelled (refund).',
    'Nofoanana ny komisiona {0} ArCoin momba ny kaomandy #{1} (famerenam-bola).',
  ),
  'Un remboursement partiel a réduit de {0} ArCoin une commission liée à la commande #{1}.':
      (
    'A partial refund lowered a commission for order #{1} by {0} ArCoin.',
    'Nihena {0} ArCoin ny komisiona momba ny kaomandy #{1} noho ny famerenam-bola ampahany.',
  ),
  'Votre retrait de {0} ArCoin a été validé.': (
    'Your withdrawal of {0} ArCoin was approved.',
    'Nankatoavina ny fakanao vola {0} ArCoin.',
  ),
  'Votre retrait de {0} ArCoin a été refusé. Le montant est revenu dans votre solde.':
      (
    'Your withdrawal of {0} ArCoin was declined. The amount is back in your balance.',
    'Nolavina ny fakanao vola {0} ArCoin. Niverina ao amin’ny volanao ny sandany.',
  ),
  'Votre retrait de {0} ArCoin a été payé — réf. {1}.': (
    'Your withdrawal of {0} ArCoin was paid — ref. {1}.',
    'Voaloa ny fakanao vola {0} ArCoin — ref. {1}.',
  ),
  'Votre retrait de {0} ArCoin a été payé.': (
    'Your withdrawal of {0} ArCoin was paid.',
    'Voaloa ny fakanao vola {0} ArCoin.',
  ),
  'Votre retrait a été payé.': (
    'Your withdrawal was paid.',
    'Voaloa ny fakanao vola.',
  ),
  'Niveau {0} atteint': (
    'Level {0} reached',
    'Tonga amin’ny ambaratonga {0}',
  ),
  'Vous recevez {0} de bonus, ajoutés à votre solde.': (
    'You get a {0} bonus, added to your balance.',
    'Mahazo bonus {0} ianao, nampidirina ao amin’ny volanao.',
  ),
  'Bonus {0} repris': (
    '{0} bonus taken back',
    'Nesorina ny bonus {0}',
  ),
  'Une commande annulée ou remboursée vous fait repasser sous le niveau {0} : {1} ont été retirés de votre solde.':
      (
    'A cancelled or refunded order puts you back below level {0}: {1} was taken from your balance.',
    'Nampidina anao ambanin’ny ambaratonga {0} ny kaomandy nofoanana na naverina vola: nesorina {1} ny volanao.',
  ),
  'ArCoin reçus': (
    'ArCoin received',
    'ArCoin voaray',
  ),
  'ArCoin retirés': (
    'ArCoin taken back',
    'ArCoin nesorina',
  ),
  '{0} ont été ajoutés à votre solde. Motif : {1}': (
    '{0} was added to your balance. Reason: {1}',
    'Nampiana {0} ny volanao. Antony: {1}',
  ),
  '{0} ont été retirés de votre solde. Motif : {1}': (
    '{0} was taken from your balance. Reason: {1}',
    'Nesorina {0} ny volanao. Antony: {1}',
  ),
  'Candidature acceptée': (
    'Application accepted',
    'Fangatahana nekena',
  ),
  'Candidature non retenue': (
    'Application not accepted',
    'Fangatahana tsy nekena',
  ),
  'Votre espace revendeur est ouvert : configurez votre boutique.': (
    'Your reseller space is open: set up your shop.',
    'Misokatra ny toeranao mpivarotra: amboary ny fivarotanao.',
  ),
  'Vous pouvez activer le mode Revendeur simple ou déposer une nouvelle candidature.':
      (
    'You can turn on Simple reseller mode or send a new application.',
    'Azonao alefa ny fomba Mpivarotra tsotra na mametraka fangatahana vaovao.',
  ),
  'Motif : {0}': (
    'Reason: {0}',
    'Antony: {0}',
  ),
  'Le username doit contenir 3 à 30 caractères (lettres minuscules, chiffres, tirets). Il doit commencer et terminer par une lettre ou un chiffre.':
      (
    'The username must be 3 to 30 characters long (lower-case letters, digits, hyphens). It must start and end with a letter or a digit.',
    'Tokony hisy litera 3 ka hatramin’ny 30 ny solonanarana (litera kely, isa, tsipika). Tsy maintsy manomboka sy mifarana amin’ny litera na isa.',
  ),
  'Compte introuvable.': (
    'Account not found.',
    'Tsy hita ny kaonty.',
  ),
  'Un compte administrateur ne peut pas être supprimé depuis cette page.': (
    'An administrator account cannot be deleted from here.',
    'Tsy azo fafana eto ny kaontin’ny mpitantana.',
  ),
  'Une commande est encore en cours. Vous pourrez supprimer votre compte une fois la commande livrée, ou contactez-nous.':
      (
    'An order is still in progress. You can delete your account once it is delivered, or contact us.',
    'Mbola misy kaomandy an-dalana. Afaka mamafa ny kaontinao ianao rehefa tonga izany, na mifandraisa aminay.',
  ),
  'Des échéances de facilité de paiement restent à régler. Contactez-nous pour clôturer votre plan avant de supprimer votre compte.':
      (
    'Some instalments are still unpaid. Contact us to close your plan before you delete your account.',
    'Mbola misy vola tsy voaloa amin’ny fandoavana tsikelikely. Mifandraisa aminay hamaranana izany alohan’ny hamafana ny kaontinao.',
  ),
  'Votre solde revendeur n’est pas nul ou un retrait est en cours. Retirez votre solde ou contactez-nous avant de supprimer votre compte.':
      (
    'Your reseller balance is not zero or a withdrawal is in progress. Withdraw your balance or contact us before you delete your account.',
    'Mbola misy vola ao amin’ny kaontinao mpivarotra na misy fisintomam-bola an-dalana. Alao ny volanao na mifandraisa aminay alohan’ny hamafana ny kaontinao.',
  ),
  "L'application est réservée aux revendeurs validés. Pour devenir revendeur, envoyez votre candidature sur le site Pôma Original.":
      (
    'The app is for approved resellers only. To become a reseller, send your application on the Pôma Original website.',
    'Natokana ho an’ny mpivarotra nankatoavina ihany ity fampiharana ity. Raha te ho mpivarotra ianao, alefaso amin’ny tranokala Pôma Original ny fangatahanao.',
  ),
};
