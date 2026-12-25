import 'package:flutter/material.dart';

class HelinkLocaleController {
  HelinkLocaleController._();
  static final ValueNotifier<Locale> current = ValueNotifier(const Locale('fr'));
}

/// Lightweight locale support for new community surfaces. Existing HELINK
/// screens keep their current copy until they are moved onto this catalog.
class HelinkStrings {
  final Locale locale;

  const HelinkStrings(this.locale);

  static const supportedLocales = <Locale>[
    Locale('fr'),
    Locale('ht'),
    Locale('en'),
  ];

  static const LocalizationsDelegate<HelinkStrings> delegate =
      _HelinkStringsDelegate();

  static const _labels = <String, Map<String, String>>{
    'community': {'fr': 'Communauté', 'ht': 'Kominote', 'en': 'Community'},
    'connections': {'fr': 'Connexions', 'ht': 'Koneksyon', 'en': 'Connections'},
    'groups': {'fr': 'Groupes', 'ht': 'Gwoup', 'en': 'Groups'},
    'testimonials': {'fr': 'Témoignages', 'ht': 'Temwayaj', 'en': 'Testimonials'},
    'mentorship': {'fr': 'Mentorat', 'ht': 'Mentora', 'en': 'Mentorship'},
    'opportunities': {'fr': 'Opportunités', 'ht': 'Opòtinite', 'en': 'Opportunities'},
    'events': {'fr': 'Annonces et événements', 'ht': 'Anons ak aktivite', 'en': 'Announcements and events'},
    'notifications': {'fr': 'Notifications communautaires', 'ht': 'Notifikasyon kominotè', 'en': 'Community notifications'},
    'safety': {'fr': 'Sécurité et signalements', 'ht': 'Sekirite ak plent', 'en': 'Safety and reports'},
    'admin': {'fr': 'Administration', 'ht': 'Administrasyon', 'en': 'Administration'},
    'language': {'fr': 'Langue', 'ht': 'Lang', 'en': 'Language'},
    'french': {'fr': 'Français', 'ht': 'Fransè', 'en': 'French'},
    'creole': {'fr': 'Créole haïtien', 'ht': 'Kreyòl ayisyen', 'en': 'Haitian Creole'},
    'english': {'fr': 'Anglais', 'ht': 'Anglè', 'en': 'English'},
    'search_members': {'fr': 'Rechercher un membre', 'ht': 'Chèche yon manm', 'en': 'Search members'},
    'send_request': {'fr': 'Demander une connexion', 'ht': 'Mande koneksyon', 'en': 'Connect'},
    'received': {'fr': 'Reçues', 'ht': 'Resevwa', 'en': 'Received'},
    'sent': {'fr': 'Envoyées', 'ht': 'Voye', 'en': 'Sent'},
    'accept': {'fr': 'Accepter', 'ht': 'Aksepte', 'en': 'Accept'},
    'decline': {'fr': 'Refuser', 'ht': 'Refize', 'en': 'Decline'},
    'cancel': {'fr': 'Annuler', 'ht': 'Anile', 'en': 'Cancel'},
    'create': {'fr': 'Créer', 'ht': 'Kreye', 'en': 'Create'},
    'save': {'fr': 'Enregistrer', 'ht': 'Anrejistre', 'en': 'Save'},
    'join': {'fr': 'Rejoindre', 'ht': 'Antre', 'en': 'Join'},
    'leave': {'fr': 'Quitter', 'ht': 'Kite', 'en': 'Leave'},
    'private': {'fr': 'Privé', 'ht': 'Prive', 'en': 'Private'},
    'public': {'fr': 'Public', 'ht': 'Piblik', 'en': 'Public'},
    'title': {'fr': 'Titre', 'ht': 'Tit', 'en': 'Title'},
    'description': {'fr': 'Description', 'ht': 'Deskripsyon', 'en': 'Description'},
    'empty': {'fr': 'Aucun élément pour le moment.', 'ht': 'Pa gen anyen pou kounye a.', 'en': 'Nothing here yet.'},
    'report': {'fr': 'Signaler', 'ht': 'Rapòte', 'en': 'Report'},
    'block': {'fr': 'Bloquer', 'ht': 'Bloke', 'en': 'Block'},
    'unblock': {'fr': 'Débloquer', 'ht': 'Debloke', 'en': 'Unblock'},
    'submit': {'fr': 'Publier', 'ht': 'Pibliye', 'en': 'Submit'},
    'loading': {'fr': 'Chargement…', 'ht': 'Ap chaje…', 'en': 'Loading…'},
    'pending': {'fr': 'En attente', 'ht': 'An atant', 'en': 'Pending'},
    'connected': {'fr': 'Connecté', 'ht': 'Konekte', 'en': 'Connected'},
    'members': {'fr': 'Membres', 'ht': 'Manm yo', 'en': 'Members'},
    'member': {'fr': 'Membre', 'ht': 'Manm', 'en': 'Member'},
    'group_message': {'fr': 'Message du groupe', 'ht': 'Mesaj gwoup la', 'en': 'Group message'},
    'join_requests': {'fr': 'Demandes d’accès', 'ht': 'Demann aksè', 'en': 'Join requests'},
    'create_group': {'fr': 'Créer un groupe', 'ht': 'Kreye yon gwoup', 'en': 'Create a group'},
    'mentor_offer': {'fr': 'Proposer son accompagnement', 'ht': 'Ofri akonpayman', 'en': 'Offer mentorship'},
    'request_mentor': {'fr': 'Demander un mentor', 'ht': 'Mande yon mentò', 'en': 'Request a mentor'},
    'domains': {'fr': 'Domaines (séparés par des virgules)', 'ht': 'Domèn (separe ak vigil)', 'en': 'Fields (comma separated)'},
    'introduction': {'fr': 'Présentation', 'ht': 'Prezantasyon', 'en': 'Introduction'},
    'goal': {'fr': 'Votre objectif', 'ht': 'Objektif ou', 'en': 'Your goal'},
    'mentor_available': {'fr': 'Mentors disponibles', 'ht': 'Mentò ki disponib', 'en': 'Available mentors'},
    'mentorship_requests': {'fr': 'Demandes de mentorat', 'ht': 'Demann mentora', 'en': 'Mentorship requests'},
    'academic_path': {'fr': 'Parcours académique', 'ht': 'Pakou akademik', 'en': 'Academic path'},
    'professional_experience': {'fr': 'Expérience professionnelle', 'ht': 'Eksperyans pwofesyonèl', 'en': 'Professional experience'},
    'achievements': {'fr': 'Réussites', 'ht': 'Reyalizasyon', 'en': 'Achievements'},
    'challenges': {'fr': 'Difficultés rencontrées', 'ht': 'Difikilte rankontre', 'en': 'Challenges faced'},
    'advice': {'fr': 'Conseils', 'ht': 'Konsèy', 'en': 'Advice'},
    'comments': {'fr': 'Commentaires', 'ht': 'Kòmantè', 'en': 'Comments'},
    'comment': {'fr': 'Commenter', 'ht': 'Kòmante', 'en': 'Comment'},
    'category': {'fr': 'Catégorie', 'ht': 'Kategori', 'en': 'Category'},
    'organization': {'fr': 'Organisation', 'ht': 'Òganizasyon', 'en': 'Organization'},
    'deadline': {'fr': 'Date limite (facultative)', 'ht': 'Dat limit (si genyen)', 'en': 'Deadline (optional)'},
    'link': {'fr': 'Lien https://', 'ht': 'Lyen https://', 'en': 'Link https://'},
    'scholarship': {'fr': 'Bourse', 'ht': 'Bous', 'en': 'Scholarship'},
    'internship': {'fr': 'Stage', 'ht': 'Estaj', 'en': 'Internship'},
    'job': {'fr': 'Emploi', 'ht': 'Travay', 'en': 'Job'},
    'training': {'fr': 'Formation', 'ht': 'Fòmasyon', 'en': 'Training'},
    'program': {'fr': 'Programme', 'ht': 'Pwogram', 'en': 'Program'},
    'other': {'fr': 'Autre', 'ht': 'Lòt', 'en': 'Other'},
    'community_event': {'fr': 'Événement communautaire', 'ht': 'Aktivite kominotè', 'en': 'Community event'},
    'community_announcement': {'fr': 'Annonce communautaire', 'ht': 'Anons kominotè', 'en': 'Community announcement'},
    'location': {'fr': 'Lieu', 'ht': 'Kote', 'en': 'Location'},
    'open_link': {'fr': 'Ouvrir le lien', 'ht': 'Louvri lyen an', 'en': 'Open link'},
    'invalid_link': {'fr': 'Lien invalide.', 'ht': 'Lyen an pa valab.', 'en': 'Invalid link.'},
    'open_link_error': {'fr': 'Impossible d’ouvrir ce lien.', 'ht': 'Pa kapab louvri lyen sa a.', 'en': 'Could not open this link.'},
    'request_sent': {'fr': 'Demande envoyée.', 'ht': 'Demann lan voye.', 'en': 'Request sent.'},
    'access_request_sent': {'fr': 'Demande d’accès envoyée.', 'ht': 'Demann aksè a voye.', 'en': 'Access request sent.'},
    'member_blocked': {'fr': 'Membre bloqué.', 'ht': 'Manm nan bloke.', 'en': 'Member blocked.'},
    'report_sent': {'fr': 'Signalement transmis.', 'ht': 'Plent lan voye.', 'en': 'Report submitted.'},
    'hide': {'fr': 'Masquer', 'ht': 'Kache', 'en': 'Hide'},
    'warn': {'fr': 'Avertir', 'ht': 'Avèti', 'en': 'Warn'},
    'dismiss_report': {'fr': 'Classer', 'ht': 'Klasifye', 'en': 'Dismiss'},
    'reports': {'fr': 'Signalements', 'ht': 'Plent yo', 'en': 'Reports'},
    'visible_members': {'fr': 'Membres visibles selon les politiques RLS', 'ht': 'Manm vizib selon RLS', 'en': 'Members visible under RLS policies'},
    'admin_only': {'fr': 'Accès réservé aux administrateurs autorisés.', 'ht': 'Se administratè ki otorize ki ka antre.', 'en': 'Access is limited to authorized administrators.'},
    'inappropriate': {'fr': 'Contenu inapproprié', 'ht': 'Kontni ki pa apwopriye', 'en': 'Inappropriate content'},
    'spam': {'fr': 'Spam', 'ht': 'Spam', 'en': 'Spam'},
    'fraud': {'fr': 'Fausse information / fraude', 'ht': 'Fo enfòmasyon / fwod', 'en': 'Misinformation / fraud'},
    'open': {'fr': 'Ouvert', 'ht': 'Ouvè', 'en': 'Open'},
    'actioned': {'fr': 'Traité', 'ht': 'Trete', 'en': 'Actioned'},
    'dismissed': {'fr': 'Classé', 'ht': 'Klasifye', 'en': 'Dismissed'},
    'restored': {'fr': 'Restauré', 'ht': 'Retabli', 'en': 'Restored'},
    'messages': {'fr': 'Messages', 'ht': 'Mesaj', 'en': 'Messages'},
    'home': {'fr': 'Accueil', 'ht': 'Akèy', 'en': 'Home'},
    'search': {'fr': 'Recherche', 'ht': 'Rechèch', 'en': 'Search'},
    'publish': {'fr': 'Publier', 'ht': 'Pibliye', 'en': 'Post'},
    'edit_profile': {'fr': 'Modifier le profil', 'ht': 'Modifye pwofil la', 'en': 'Edit profile'},
    'full_name': {'fr': 'Nom complet', 'ht': 'Non konplè', 'en': 'Full name'},
    'email': {'fr': 'Adresse e-mail', 'ht': 'Adrès imèl', 'en': 'Email address'},
    'password': {'fr': 'Mot de passe', 'ht': 'Modpas', 'en': 'Password'},
    'username': {'fr': 'Nom utilisateur', 'ht': 'Non itilizatè', 'en': 'Username'},
    'bio': {'fr': 'Biographie', 'ht': 'Biyografi', 'en': 'Bio'},
    'logout': {'fr': 'Se déconnecter', 'ht': 'Dekonekte', 'en': 'Log out'},
    'new_post': {'fr': 'Nouvelle publication', 'ht': 'Nouvo piblikasyon', 'en': 'New post'},
    'write_caption': {'fr': 'Écrire une légende...', 'ht': 'Ekri yon tèks...', 'en': 'Write a caption...'},
    'choose_photo': {'fr': 'Choisir une photo', 'ht': 'Chwazi yon foto', 'en': 'Choose a photo'},
    'delete_post': {'fr': 'Supprimer la publication ?', 'ht': 'Efase piblikasyon an?', 'en': 'Delete this post?'},
    'irreversible': {'fr': 'Cette action est irréversible.', 'ht': 'Aksyon sa a pa ka anile.', 'en': 'This action cannot be undone.'},
    'image_unavailable': {'fr': 'Image indisponible', 'ht': 'Imaj la pa disponib', 'en': 'Image unavailable'},
    'write_comment': {'fr': 'Ajouter un commentaire...', 'ht': 'Ajoute yon kòmantè...', 'en': 'Add a comment...'},
    'load_more': {'fr': 'Charger plus de membres', 'ht': 'Chaje plis manm', 'en': 'Load more members'},
    'no_posts': {'fr': 'Aucune publication', 'ht': 'Pa gen piblikasyon', 'en': 'No posts'},
    'empty_feed': {'fr': 'Les nouvelles publications apparaîtront ici.', 'ht': 'Nouvo piblikasyon yo ap parèt isit la.', 'en': 'New posts will appear here.'},
    'no_messages': {'fr': 'Aucun message', 'ht': 'Pa gen mesaj', 'en': 'No messages'},
    'start_conversation': {'fr': 'Commence une conversation avec un membre.', 'ht': 'Kòmanse pale ak yon manm.', 'en': 'Start a conversation with a member.'},
    'write_message': {'fr': 'Écrire un message...', 'ht': 'Ekri yon mesaj...', 'en': 'Write a message...'},
    'no_notifications': {'fr': 'Aucune notification', 'ht': 'Pa gen notifikasyon', 'en': 'No notifications'},
    'empty_notifications': {'fr': 'Tes notifications apparaîtront ici.', 'ht': 'Notifikasyon ou yo ap parèt isit la.', 'en': 'Your notifications will appear here.'},
    'edit_name': {'fr': 'Nom', 'ht': 'Non', 'en': 'Name'},
    'study_domain': {'fr': 'Domaine d’études', 'ht': 'Domèn etid', 'en': 'Study domain'},
    'profession': {'fr': 'Profession', 'ht': 'Pwofesyon', 'en': 'Profession'},
    'promotion': {'fr': 'Promotion', 'ht': 'Klas', 'en': 'Cohort'},
    'story_yours': {'fr': 'Votre story', 'ht': 'Istwa ou', 'en': 'Your story'},
    'create_comment': {'fr': 'Commentaires', 'ht': 'Kòmantè', 'en': 'Comments'},
    'profile': {'fr': 'Profil', 'ht': 'Pwofil', 'en': 'Profile'},
    'restore': {'fr': 'Restaurer', 'ht': 'Retabli', 'en': 'Restore'},
    'complete': {'fr': 'Terminer', 'ht': 'Fini', 'en': 'Complete'},
    'request_access': {'fr': 'Demandes d’accès', 'ht': 'Demann aksè', 'en': 'Access requests'},
    'react': {'fr': 'Réagir', 'ht': 'Reyaji', 'en': 'React'},
    'remove_reaction': {'fr': 'Retirer la réaction', 'ht': 'Retire reyaksyon an', 'en': 'Remove reaction'},
    'ask': {'fr': 'Demander', 'ht': 'Mande', 'en': 'Request'},
    'starts_at': {'fr': 'Date et heure de début', 'ht': 'Dat ak lè kòmansman', 'en': 'Start date and time'},
    'add_text_or_photo': {'fr': 'Ajoute un texte ou une photo.', 'ht': 'Ajoute yon tèks oswa yon foto.', 'en': 'Add some text or a photo.'},
    'already_member': {'fr': 'Déjà membre ? Se connecter', 'ht': 'Ou deja manm? Konekte', 'en': 'Already a member? Sign in'},
    'community_short': {'fr': 'Communauté', 'ht': 'Kominote', 'en': 'Community'},
    'delete': {'fr': 'Supprimer', 'ht': 'Efase', 'en': 'Delete'},
    'delete_post_title': {'fr': 'Supprimer la publication ?', 'ht': 'Efase piblikasyon an?', 'en': 'Delete this post?'},
    'edit_post': {'fr': 'Modifier la publication', 'ht': 'Modifye piblikasyon an', 'en': 'Edit post'},
    'image_too_large': {'fr': 'Image trop volumineuse.', 'ht': 'Imaj la twò lou.', 'en': 'Image is too large.'},
    'likes': {'fr': 'j’aime', 'ht': 'renmen', 'en': 'likes'},
    'load_more_members': {'fr': 'Charger plus de membres', 'ht': 'Chaje plis manm', 'en': 'Load more members'},
    'member_search_hint': {'fr': 'Rechercher un membre', 'ht': 'Chèche yon manm', 'en': 'Search members'},
    'name': {'fr': 'Nom', 'ht': 'Non', 'en': 'Name'},
    'no_members_found': {'fr': 'Aucun membre trouvé', 'ht': 'Nou pa jwenn okenn manm', 'en': 'No members found'},
    'notification_comment': {'fr': 'a commenté votre publication', 'ht': 'fè yon kòmantè sou piblikasyon ou', 'en': 'commented on your post'},
    'notification_generic': {'fr': 'a interagi avec vous', 'ht': 'fè yon aksyon ki konsène ou', 'en': 'interacted with you'},
    'notification_like': {'fr': 'a aimé votre publication', 'ht': 'renmen piblikasyon ou', 'en': 'liked your post'},
    'post': {'fr': 'Publier', 'ht': 'Pibliye', 'en': 'Post'},
    'post_deleted': {'fr': 'Publication supprimée.', 'ht': 'Piblikasyon an efase.', 'en': 'Post deleted.'},
    'post_shared': {'fr': 'Publication partagée.', 'ht': 'Piblikasyon an pataje.', 'en': 'Post shared.'},
    'post_updated': {'fr': 'Publication modifiée.', 'ht': 'Piblikasyon an modifye.', 'en': 'Post updated.'},
    'share': {'fr': 'Partager', 'ht': 'Pataje', 'en': 'Share'},
    'sign_in': {'fr': 'Se connecter', 'ht': 'Konekte', 'en': 'Sign in'},
    'sign_up': {'fr': 'Créer un compte', 'ht': 'Kreye yon kont', 'en': 'Create an account'},
    'signup_success': {'fr': 'Compte créé. Vérifiez votre e-mail.', 'ht': 'Kont lan kreye. Tcheke imèl ou.', 'en': 'Account created. Check your email.'},
    'try_other_filters': {'fr': 'Essayez d’autres filtres.', 'ht': 'Eseye lòt filtè.', 'en': 'Try other filters.'},
    'unsupported_image': {'fr': 'Format d’image non accepté.', 'ht': 'Fòma imaj sa a pa aksepte.', 'en': 'Unsupported image format.'},
  };

  String text(String key) {
    final language = locale.languageCode;
    return _labels[key]?[language] ?? _labels[key]?['fr'] ?? key;
  }
}

/// Flutter ne fournit pas les textes système en créole : on utilise le français.
class CreoleFallbackDelegate<T> extends LocalizationsDelegate<T> {
  const CreoleFallbackDelegate(this.base);

  final LocalizationsDelegate<T> base;

  @override
  Type get type => T;

  @override
  bool isSupported(Locale locale) => locale.languageCode == 'ht';

  @override
  Future<T> load(Locale locale) => base.load(const Locale('fr'));

  @override
  bool shouldReload(CreoleFallbackDelegate<T> old) => false;
}

class _HelinkStringsDelegate extends LocalizationsDelegate<HelinkStrings> {
  const _HelinkStringsDelegate();

  @override
  bool isSupported(Locale locale) =>
      HelinkStrings.supportedLocales.any((l) => l.languageCode == locale.languageCode);

  @override
  Future<HelinkStrings> load(Locale locale) async => HelinkStrings(locale);

  @override
  bool shouldReload(_HelinkStringsDelegate old) => false;
}

extension HelinkStringsContext on BuildContext {
  String helinkText(String key) => Localizations.of<HelinkStrings>(this, HelinkStrings)!.text(key);
}
