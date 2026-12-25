import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/cupertino.dart' show CupertinoLocalizations;
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/hel_link_strings.dart';
import 'features/community/community_pages.dart';
import 'supabase_config.dart';

// ============================================================
// HELINK — CONFIGURATION
// ============================================================

const Color black = Color(0xFF262626);
const Color grey = Color(0xFF8E8E8E);
const Color border = Color(0xFFDBDBDB);
const Color blue = Color(0xFF0095F6);
const Color red = Color(0xFFFF3040);
const Color background = Color(0xFFFFFFFF);

final supabase = Supabase.instance.client;
final picker = ImagePicker();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: supabaseUrl,
    publishableKey: supabasePublishableKey,
  );

  runApp(const HelinkApp());
}

class HelinkApp extends StatelessWidget {
  const HelinkApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Locale>(
      valueListenable: HelinkLocaleController.current,
      builder: (context, currentLocale, _) => MaterialApp(
        locale: currentLocale,
        supportedLocales: HelinkStrings.supportedLocales,
        localizationsDelegates: const [
          HelinkStrings.delegate,
          CreoleFallbackDelegate<MaterialLocalizations>(
            GlobalMaterialLocalizations.delegate,
          ),
          CreoleFallbackDelegate<WidgetsLocalizations>(
            GlobalWidgetsLocalizations.delegate,
          ),
          CreoleFallbackDelegate<CupertinoLocalizations>(
            GlobalCupertinoLocalizations.delegate,
          ),
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        title: 'HELINK',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          scaffoldBackgroundColor: background,
          colorScheme: ColorScheme.fromSeed(
            seedColor: blue,
            primary: blue,
          ),
          appBarTheme: const AppBarTheme(
            backgroundColor: background,
            foregroundColor: black,
            elevation: 0,
            centerTitle: false,
          ),
        ),
        home: const SplashScreen(),
      ),
    );
  }
}

// ============================================================
// OUTILS
// ============================================================

String displayName(Map<String, dynamic>? profile) {
  final name = profile?['display_name']?.toString().trim();

  if (name != null && name.isNotEmpty) return name;

  final username = profile?['username']?.toString();

  if (username != null && username.isNotEmpty) return username;

  return 'Membre HELINK';
}

String avatarUrl(Map<String, dynamic>? profile) {
  return profile?['avatar_url']?.toString() ?? '';
}

String username(Map<String, dynamic>? profile) {
  return profile?['username']?.toString() ?? '';
}

String errorText(Object error) {
  if (error is PostgrestException) {
    return error.message;
  }

  if (error is StorageException) {
    return error.message;
  }

  return error.toString();
}

Future<Set<String>> moderatedContentIds(String type) async {
  try {
    final result = await supabase.rpc(
      'helink_hidden_content_ids',
      params: {'p_type': type},
    );
    return List<dynamic>.from(result).map((id) => id.toString()).toSet();
  } catch (_) {
    // Keep existing public screens usable until the additive migration is
    // applied; server-side RLS remains authoritative for row access.
    return {};
  }
}

Future<Set<String>> myBlockedMemberIds() async {
  try {
    final result = await supabase.rpc('helink_my_blocked_member_ids');
    return List<dynamic>.from(result).map((id) => id.toString()).toSet();
  } catch (_) {
    return {};
  }
}

void showNotice(BuildContext context, String message) {
  if (!context.mounted) return;

  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(message)),
  );
}

Future<Map<String, dynamic>?> getProfile(String id, {bool force = false}) {
  return ProfileStore.instance.get(id, force: force);
}

// ============================================================
// SYNCHRONISATION CENTRALISÉE DES PROFILS (cache + Realtime)
// ============================================================

/// Source unique des profils de l'application.
///
/// - Un seul cache : chaque profil n'est demandé qu'une fois à Supabase.
/// - Les requêtes en double sont fusionnées (une seule requête en vol par id).
/// - Un abonnement Realtime unique met le cache à jour quand un profil change.
/// - Toute page qui affiche un profil écoute ce store (voir ProfileBuilder),
///   donc une modification est visible partout immédiatement.
class ProfileStore extends ChangeNotifier {
  ProfileStore._();

  static final ProfileStore instance = ProfileStore._();

  final Map<String, Map<String, dynamic>> _cache = {};
  final Map<String, Future<Map<String, dynamic>?>> _pending = {};
  final Set<String> _absent = {};

  RealtimeChannel? _channel;

  // Incrémenté à l'arrêt : ignore les réponses réseau arrivées trop tard
  // (par exemple après une déconnexion).
  int _generation = 0;

  /// Lecture instantanée dans le cache (sans réseau).
  Map<String, dynamic>? peek(String id) => _cache[id];

  /// Retourne le profil (cache d'abord). `force` impose un rechargement.
  Future<Map<String, dynamic>?> get(String id, {bool force = false}) {
    if (id.isEmpty) return Future.value(null);

    if (!force) {
      final cached = _cache[id];
      if (cached != null) return Future.value(cached);

      if (_absent.contains(id)) return Future.value(null);

      final pending = _pending[id];
      if (pending != null) return pending;
    }

    final future = _fetchOne(id, _generation);
    _pending[id] = future;

    return future.whenComplete(() {
      if (identical(_pending[id], future)) _pending.remove(id);
    });
  }

  Future<Map<String, dynamic>?> _fetchOne(String id, int generation) async {
    final row = await supabase
        .from('profiles')
        .select()
        .eq('id', id)
        .maybeSingle();

    if (generation != _generation) return row;

    if (row == null) {
      _absent.add(id);
      return null;
    }

    if (_merge(row)) notifyListeners();

    return _cache[id];
  }

  /// Déclenche le chargement d'un profil absent du cache (sans attendre).
  void ensure(String id) {
    if (id.isEmpty ||
        _cache.containsKey(id) ||
        _absent.contains(id) ||
        _pending.containsKey(id)) {
      return;
    }

    unawaited(get(id).then<void>((_) {}, onError: (Object _) {}));
  }

  /// Charge plusieurs profils en une seule requête (évite le N+1).
  Future<void> prefetch(Iterable<Object?> ids) async {
    final missing = ids
        .where((id) => id != null)
        .map((id) => id.toString())
        .where((id) =>
            id.isNotEmpty && !_cache.containsKey(id) && !_absent.contains(id))
        .toSet()
        .toList();

    if (missing.isEmpty) return;

    final generation = _generation;
    final rows = await _fetchMany(missing);

    if (generation != _generation) return;

    final found = <String>{};
    var changed = false;

    for (final row in rows) {
      found.add(row['id'].toString());
      if (_merge(row)) changed = true;
    }

    for (final id in missing) {
      if (!found.contains(id)) _absent.add(id);
    }

    if (changed) notifyListeners();
  }

  Future<List<Map<String, dynamic>>> _fetchMany(List<String> ids) async {
    final rows = <Map<String, dynamic>>[];

    // Paquets de 100 pour garder des URL de requête raisonnables.
    for (var i = 0; i < ids.length; i += 100) {
      final end = i + 100 > ids.length ? ids.length : i + 100;

      final result = await supabase
          .from('profiles')
          .select()
          .inFilter('id', ids.sublist(i, end));

      rows.addAll(List<Map<String, dynamic>>.from(result));
    }

    return rows;
  }

  /// Enregistre un profil connu (après une modification réussie, ou venant
  /// d'une recherche) et prévient toutes les pages concernées.
  void put(Map<String, dynamic> row) {
    if (_merge(row)) notifyListeners();
  }

  bool _merge(Map<String, dynamic> row) {
    final id = row['id']?.toString();

    if (id == null || id.isEmpty) return false;

    _absent.remove(id);

    final old = _cache[id];
    final next = <String, dynamic>{...?old, ...row};

    if (old != null && _sameRow(old, next)) return false;

    _cache[id] = next;
    return true;
  }

  bool _sameRow(Map<String, dynamic> a, Map<String, dynamic> b) {
    if (a.length != b.length) return false;

    for (final key in a.keys) {
      if (!b.containsKey(key) || a[key] != b[key]) return false;
    }

    return true;
  }

  /// Recharge les profils déjà connus (après une reconnexion Realtime, pour
  /// rattraper d'éventuels changements manqués).
  Future<void> refreshAll() async {
    final ids = _cache.keys.toList();

    if (ids.isEmpty) return;

    final generation = _generation;

    try {
      final rows = await _fetchMany(ids);

      if (generation != _generation) return;

      var changed = false;

      for (final row in rows) {
        if (_merge(row)) changed = true;
      }

      if (changed) notifyListeners();
    } catch (_) {}
  }

  /// Démarre l'abonnement Realtime (un seul, quel que soit le nombre d'appels).
  void start() {
    if (_channel != null) return;

    final channel = supabase.channel(
      'helink-profiles-${DateTime.now().microsecondsSinceEpoch}',
    );

    _channel = channel;

    channel
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'profiles',
          callback: _onRealtimeChange,
        )
        .subscribe((status, error) {
      if (!identical(_channel, channel)) return;

      if (status == RealtimeSubscribeStatus.subscribed) {
        unawaited(refreshAll());
      }
    });
  }

  void _onRealtimeChange(PostgresChangePayload payload) {
    if (payload.eventType == PostgresChangeEvent.delete) {
      final id = payload.oldRecord['id']?.toString();

      if (id != null && _cache.remove(id) != null) {
        _absent.add(id);
        notifyListeners();
      }

      return;
    }

    final id = payload.newRecord['id']?.toString();

    if (id == null) return;

    // On ne garde que les profils réellement affichés dans l'application.
    if (!_cache.containsKey(id)) {
      _absent.remove(id);
      return;
    }

    if (_merge(payload.newRecord)) notifyListeners();
  }

  /// Arrête Realtime et vide le cache (déconnexion / fermeture de l'écran
  /// principal) : aucun abonnement ne reste actif.
  Future<void> stop() async {
    _generation++;

    _cache.clear();
    _pending.clear();
    _absent.clear();

    final channel = _channel;
    _channel = null;

    if (channel != null) {
      try {
        await supabase.removeChannel(channel);
      } catch (_) {}
    }
  }
}

/// Synchronisation des publications : un compteur qui change quand une
/// publication est ajoutée ou supprimée (par l'utilisateur, ou par un autre
/// membre via Realtime). Les pages concernées se rechargent en silence.
class PostsSync {
  PostsSync._();

  static final PostsSync instance = PostsSync._();

  final ValueNotifier<int> revision = ValueNotifier<int>(0);

  RealtimeChannel? _channel;
  Timer? _debounce;

  /// À appeler après une opération réussie sur les publications.
  void bump() {
    revision.value++;
  }

  void start() {
    if (_channel != null) return;

    final channel = supabase.channel(
      'helink-posts-${DateTime.now().microsecondsSinceEpoch}',
    );

    _channel = channel;

    channel
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'posts',
          callback: (payload) {
            // Nos propres ajouts ont déjà déclenché bump() localement.
            if (payload.eventType == PostgresChangeEvent.insert &&
                payload.newRecord['user_id'] ==
                    supabase.auth.currentUser?.id) {
              return;
            }

            _debounce?.cancel();
            _debounce = Timer(const Duration(milliseconds: 300), bump);
          },
        )
        .subscribe();
  }

  Future<void> stop() async {
    _debounce?.cancel();
    _debounce = null;

    final channel = _channel;
    _channel = null;

    if (channel != null) {
      try {
        await supabase.removeChannel(channel);
      } catch (_) {}
    }
  }
}

/// Affiche un profil toujours à jour : se reconstruit dès que le ProfileStore
/// change. `initial` sert de valeur de secours en attendant le chargement.
class ProfileBuilder extends StatelessWidget {
  final String userId;
  final Map<String, dynamic>? initial;
  final Widget Function(BuildContext context, Map<String, dynamic>? profile)
      builder;

  const ProfileBuilder({
    super.key,
    required this.userId,
    this.initial,
    required this.builder,
  });

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: ProfileStore.instance,
      builder: (context, _) {
        final store = ProfileStore.instance;
        final cached = store.peek(userId);

        if (cached == null) store.ensure(userId);

        return builder(context, cached ?? initial);
      },
    );
  }
}

Future<String> uploadImage({
  required String bucket,
  required Uint8List bytes,
  required String originalName,
  required String userId,
  String? mimeType,
}) async {
  var extension = originalName.contains('.')
      ? originalName.split('.').last.toLowerCase()
      : 'jpg';

  // Sur Flutter Web, le nom du fichier peut être un identifiant sans
  // extension fiable : le type MIME fourni par le navigateur fait foi.
  if (mimeType == 'image/png') {
    extension = 'png';
  } else if (mimeType == 'image/webp') {
    extension = 'webp';
  } else if (mimeType == 'image/jpeg') {
    extension = 'jpg';
  }

  const allowed = ['jpg', 'jpeg', 'png', 'webp'];

  if (!allowed.contains(extension)) {
    throw Exception('Format d’image non accepté.');
  }

  final contentType = switch (extension) {
    'png' => 'image/png',
    'webp' => 'image/webp',
    _ => 'image/jpeg',
  };

  final fileName =
      '${DateTime.now().microsecondsSinceEpoch}.$extension';

  final path = '$userId/$fileName';

  await supabase.storage.from(bucket).uploadBinary(
    path,
    bytes,
    fileOptions: FileOptions(
      contentType: contentType,
      upsert: false,
    ),
  );

  return supabase.storage.from(bucket).getPublicUrl(path);
}

// ============================================================
// AUTHENTIFICATION
// ============================================================

// ---------- AJOUT : écran de démarrage (Splash Screen) ----------

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _fade;
  Timer? _timer;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );

    _fade = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOut,
    );

    _controller.forward();

    // Après 2 secondes : AuthGate choisit la bonne page
    // (accueil si connecté, connexion sinon).
    _timer = Timer(const Duration(seconds: 2), () {
      if (!mounted) return;

      Navigator.of(context).pushReplacement(
        PageRouteBuilder(
          transitionDuration: const Duration(milliseconds: 500),
          pageBuilder: (_, __, ___) => const AuthGate(),
          transitionsBuilder: (_, animation, __, child) {
            return FadeTransition(opacity: animation, child: child);
          },
        ),
      );
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      body: Center(
        child: FadeTransition(
          opacity: _fade,
          child: const Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.people_alt_outlined,
                size: 55,
                color: black,
              ),
              SizedBox(height: 12),
              Text(
                'HELINK',
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 3,
                  color: black,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------- FIN AJOUT ----------

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<AuthState>(
      stream: supabase.auth.onAuthStateChange,
      builder: (context, snapshot) {
        final user = supabase.auth.currentUser;

        if (user == null) {
          return const AuthPage();
        }

        return const MainShell();
      },
    );
  }
}

class AuthPage extends StatefulWidget {
  const AuthPage({super.key});

  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> {
  final email = TextEditingController();
  final password = TextEditingController();
  final name = TextEditingController();

  bool signup = false;
  bool loading = false;
  bool obscure = true;

  Future<void> authenticate() async {
    if (loading) return;

    setState(() => loading = true);

    try {
  if (signup) {
    await supabase.auth.signUp(
      email: email.text.trim(),
      password: password.text,
      emailRedirectTo: 'https://fawenships.github.io/Helink/',
      data: {
        'display_name': name.text.trim(),
      },
    );

        if (!mounted) return;

        showNotice(context, context.helinkText('signup_success'));
      } else {
        await supabase.auth.signInWithPassword(
          email: email.text.trim(),
          password: password.text,
        );
      }
    } catch (e) {
      if (mounted) {
        showNotice(context, errorText(e));
      }
    } finally {
      if (mounted) {
        setState(() => loading = false);
      }
    }
  }

  @override
  void dispose() {
    email.dispose();
    password.dispose();
    name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(28),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 380),
            child: Column(
              children: [
                const Icon(
                  Icons.people_alt_outlined,
                  size: 55,
                  color: black,
                ),
                const SizedBox(height: 12),
                const Text(
                  'HELINK',
                  style: TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 3,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'One Community. Generations Connected.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: grey),
                ),
                const SizedBox(height: 35),
                if (signup)
                  TextField(
                    controller: name,
                    decoration: InputDecoration(
                      labelText: context.helinkText('full_name'),
                      border: OutlineInputBorder(),
                    ),
                  ),
                if (signup) const SizedBox(height: 14),
                TextField(
                  controller: email,
                  keyboardType: TextInputType.emailAddress,
                  decoration: InputDecoration(
                    labelText: context.helinkText('email'),
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: password,
                  obscureText: obscure,
                  decoration: InputDecoration(
                    labelText: context.helinkText('password'),
                    border: const OutlineInputBorder(),
                    suffixIcon: IconButton(
                      onPressed: () {
                        setState(() => obscure = !obscure);
                      },
                      icon: Icon(
                        obscure
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 22),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: FilledButton(
                    onPressed: loading ? null : authenticate,
                    child: loading
                        ? const CircularProgressIndicator(
                            color: Colors.white,
                          )
                        : Text(context.helinkText(signup ? 'sign_up' : 'sign_in')),
                  ),
                ),
                TextButton(
                  onPressed: () {
                    setState(() => signup = !signup);
                  },
                  child: Text(
                    context.helinkText(signup ? 'already_member' : 'sign_up'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ============================================================
// NAVIGATION PRINCIPALE
// ============================================================

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int index = 0;

  @override
  void initState() {
    super.initState();

    // Abonnements Realtime : démarrés ici, annulés dans dispose().
    ProfileStore.instance.start();
    PostsSync.instance.start();

    final user = supabase.auth.currentUser;
    if (user != null) ProfileStore.instance.ensure(user.id);
  }

  @override
  void dispose() {
    unawaited(ProfileStore.instance.stop());
    unawaited(PostsSync.instance.stop());
    super.dispose();
  }

  final pages = const [
    FeedPage(),
    CreatePostPage(),
    InboxPage(),
    ProfilePage(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'HELINK',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            letterSpacing: 2,
          ),
        ),
        actions: [
          IconButton(
            tooltip: context.helinkText('search'),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => Scaffold(
                  appBar: AppBar(title: Text(context.helinkText('search'))),
                  body: const ExplorePage(),
                ),
              ),
            ),
            icon: const Icon(Icons.search),
          ),
          IconButton(
            tooltip: context.helinkText('community_short'),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const CommunityHubPage()),
            ),
            icon: const Icon(Icons.groups_outlined),
          ),
          IconButton(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const NotificationsPage(),
                ),
              );
            },
            icon: const Icon(Icons.favorite_border),
          ),
        ],
      ),
      body: IndexedStack(
        index: index,
        children: pages,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: index,
        onDestinationSelected: (value) {
          setState(() => index = value);
        },
        destinations: [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: context.helinkText('home'),
          ),
          NavigationDestination(
            icon: Icon(Icons.add_box_outlined),
            label: context.helinkText('post'),
          ),
          NavigationDestination(
            icon: Icon(Icons.send_outlined),
            label: context.helinkText('messages'),
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            label: context.helinkText('profile'),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// AVATAR
// ============================================================

class UserAvatar extends StatelessWidget {
  final String url;
  final double size;
  final String? fallback;
  final Uint8List? previewBytes;

  const UserAvatar({
    super.key,
    required this.url,
    this.size = 42,
    this.fallback,
    this.previewBytes,
  });

  Widget _initial() {
    return Text(
      (fallback?.isNotEmpty == true ? fallback![0] : 'H').toUpperCase(),
      style: const TextStyle(
        color: black,
        fontWeight: FontWeight.bold,
      ),
    );
  }

  Widget _fallbackBox() {
    return SizedBox(
      width: size,
      height: size,
      child: Center(child: _initial()),
    );
  }

  @override
  Widget build(BuildContext context) {
    Widget? image;

    if (previewBytes != null) {
      // Aperçu local de la photo choisie (avant/pendant l'envoi).
      image = Image.memory(
        previewBytes!,
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => _fallbackBox(),
      );
    } else if (url.isNotEmpty) {
      image = Image.network(
        url,
        key: ValueKey(url),
        width: size,
        height: size,
        fit: BoxFit.cover,
        // Si l'image ne se charge pas : on affiche l'initiale.
        errorBuilder: (_, __, ___) => _fallbackBox(),
      );
    }

    return CircleAvatar(
      radius: size / 2,
      backgroundColor: border,
      child: image == null ? _initial() : ClipOval(child: image),
    );
  }
}

// ============================================================
// STORIES
// ============================================================

class StoriesStrip extends StatefulWidget {
  const StoriesStrip({super.key});

  @override
  State<StoriesStrip> createState() => _StoriesStripState();
}

class _StoriesStripState extends State<StoriesStrip> {
  List<Map<String, dynamic>> stories = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    loadStories();
  }

  Future<void> loadStories() async {
    try {
      final result = await supabase
          .from('stories')
          .select()
          .gt('expires_at', DateTime.now().toUtc().toIso8601String())
          .order('created_at', ascending: false);

      final list = List<Map<String, dynamic>>.from(result);

      try {
        await ProfileStore.instance.prefetch(list.map((s) => s['user_id']));
      } catch (_) {}

      if (!mounted) return;

      setState(() {
        stories = list;
        loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> createStory() async {
    final user = supabase.auth.currentUser;
    if (user == null) return;

    try {
      final file = await picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
        maxWidth: 1600,
        maxHeight: 1600,
      );

      if (file == null) return;

      final bytes = await file.readAsBytes();

      if (bytes.length > 10 * 1024 * 1024) {
        throw Exception('Image trop volumineuse.');
      }

      final url = await uploadImage(
        bucket: 'stories',
        bytes: bytes,
        originalName: file.name,
        userId: user.id,
      );

      final now = DateTime.now().toUtc();

      await supabase.from('stories').insert({
        'user_id': user.id,
        'image_url': url,
        'created_at': now.toIso8601String(),
        'expires_at': now.add(const Duration(hours: 24)).toIso8601String(),
      });

      await loadStories();

      if (mounted) showNotice(context, 'Story publiée.');
    } catch (e) {
      if (mounted) showNotice(context, errorText(e));
    }
  }

  Future<Map<String, dynamic>?> storyProfile(String id) {
    return getProfile(id);
  }

  void openStory(Map<String, dynamic> story) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => StoryViewer(story: story),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const SizedBox(
        height: 95,
        child: Center(child: CircularProgressIndicator()),
      );
    }

    return SizedBox(
      height: 105,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        children: [
          GestureDetector(
            onTap: createStory,
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 8),
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 31,
                    backgroundColor: border,
                    child: Icon(Icons.add, size: 30, color: black),
                  ),
                  SizedBox(height: 6),
                  Text(context.helinkText('story_yours'), style: TextStyle(fontSize: 11)),
                ],
              ),
            ),
          ),
          ...stories.map((story) {
            return ProfileBuilder(
              userId: story['user_id'].toString(),
              builder: (context, profile) {
                return GestureDetector(
                  onTap: () => openStory(story),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Column(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(3),
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: LinearGradient(
                              colors: [
                                Colors.yellow,
                                Colors.orange,
                                Colors.pink,
                                Colors.purple,
                              ],
                            ),
                          ),
                          child: UserAvatar(
                            url: avatarUrl(profile),
                            fallback: displayName(profile),
                            size: 56,
                          ),
                        ),
                        const SizedBox(height: 6),
                        SizedBox(
                          width: 65,
                          child: Text(
                            displayName(profile),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontSize: 10),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            );
          }),
        ],
      ),
    );
  }
}

class StoryViewer extends StatelessWidget {
  final Map<String, dynamic> story;

  const StoryViewer({super.key, required this.story});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
      ),
      body: Center(
        child: InteractiveViewer(
          child: Image.network(
            story['image_url'].toString(),
            fit: BoxFit.contain,
            errorBuilder: (_, __, ___) {
              return Text(
                context.helinkText('image_unavailable'),
                style: const TextStyle(color: Colors.white),
              );
            },
          ),
        ),
      ),
    );
  }
}

// ============================================================
// FIL D'ACTUALITÉ
// ============================================================

class FeedPage extends StatefulWidget {
  const FeedPage({super.key});

  @override
  State<FeedPage> createState() => _FeedPageState();
}

class _FeedPageState extends State<FeedPage> {
  List<Map<String, dynamic>> posts = [];
  bool loading = true;

  int _loadId = 0;

  @override
  void initState() {
    super.initState();
    PostsSync.instance.revision.addListener(_onPostsChanged);
    loadPosts();
  }

  @override
  void dispose() {
    PostsSync.instance.revision.removeListener(_onPostsChanged);
    super.dispose();
  }

  // Une publication a été ajoutée ou supprimée : rechargement silencieux.
  void _onPostsChanged() {
    if (mounted) loadPosts(silent: true);
  }

  Future<void> loadPosts({bool silent = false}) async {
    final requestId = ++_loadId;

    try {
      final result = await supabase
          .from('posts')
          .select()
          .order('created_at', ascending: false);

      final hiddenIds = await moderatedContentIds('post');
      final blockedIds = await myBlockedMemberIds();
      final list = List<Map<String, dynamic>>.from(result)
          .where((post) => !hiddenIds.contains(post['id'].toString()) &&
              !blockedIds.contains(post['user_id'].toString()))
          .toList();

      // Tous les auteurs en une seule requête (au lieu d'une par publication).
      await ProfileStore.instance.prefetch(list.map((p) => p['user_id']));

      // Une requête plus récente a pris le relais : on ignore celle-ci.
      if (!mounted || requestId != _loadId) return;

      setState(() {
        posts = list;
        loading = false;
      });
    } catch (e) {
      if (!mounted || requestId != _loadId) return;

      setState(() => loading = false);
      if (!silent) showNotice(context, errorText(e));
    }
  }

  Future<void> refresh() async {
    setState(() => loading = true);
    await loadPosts();
  }

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Center(child: CircularProgressIndicator());
    }

    return RefreshIndicator(
      onRefresh: refresh,
      child: ListView(
        children: [
          const StoriesStrip(),
          const Divider(height: 1),
          if (posts.isEmpty)
            Padding(
              padding: const EdgeInsets.all(40),
              child: EmptyPanel(
                icon: Icons.photo_library_outlined,
                title: context.helinkText('no_posts'),
                message: context.helinkText('empty_feed'),
              ),
            ),
          ...posts.map(
            (post) => PostCard(
              // La clé garde « j'aime » et compteurs attachés à la bonne
              // publication quand la liste change.
              key: ValueKey(post['id']),
              post: post,
              onChanged: PostsSync.instance.bump,
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// PUBLICATION
// ============================================================

class PostCard extends StatefulWidget {
  final Map<String, dynamic> post;
  final VoidCallback onChanged;

  const PostCard({
    super.key,
    required this.post,
    required this.onChanged,
  });

  @override
  State<PostCard> createState() => _PostCardState();
}

class _PostCardState extends State<PostCard> {
  bool liked = false;
  int likesCount = 0;
  bool busy = false;

  String get postId => widget.post['id'].toString();

  @override
  void initState() {
    super.initState();
    loadLikes();
  }

  Future<void> loadLikes() async {
    try {
      final userId = supabase.auth.currentUser!.id;

      final result = await Future.wait<Object?>([
        supabase.from('likes').count().eq('post_id', postId),
        supabase
            .from('likes')
            .select('user_id')
            .eq('post_id', postId)
            .eq('user_id', userId)
            .maybeSingle(),
      ]);

      if (!mounted) return;

      setState(() {
        likesCount = result[0] as int;
        liked = result[1] != null;
      });
    } catch (_) {}
  }

  Future<void> toggleLike() async {
    if (busy) return;

    final userId = supabase.auth.currentUser!.id;

    setState(() => busy = true);

    try {
      if (liked) {
        await supabase
            .from('likes')
            .delete()
            .eq('post_id', postId)
            .eq('user_id', userId);

        setState(() {
          liked = false;
          likesCount--;
        });
      } else {
        await supabase.from('likes').insert({
          'post_id': postId,
          'user_id': userId,
        });

        setState(() {
          liked = true;
          likesCount++;
        });
      }
    } catch (e) {
      if (mounted) showNotice(context, errorText(e));
      await loadLikes();
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> deletePost() async {
    final userId = supabase.auth.currentUser!.id;

    if (widget.post['user_id'] != userId) return;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.helinkText('delete_post_title')),
        content: Text(context.helinkText('irreversible')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(context.helinkText('cancel')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(
              context.helinkText('delete'),
              style: const TextStyle(color: red),
            ),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      final imageUrl = widget.post['image_url']?.toString();

      await supabase.from('posts').delete().eq('id', postId).eq('user_id', userId);
      PostsSync.instance.bump();

      // Suppression du fichier uniquement s'il appartient
      // au propriétaire de la publication.
      if (imageUrl != null && imageUrl.isNotEmpty) {
        final marker = '/storage/v1/object/public/posts/';

        if (imageUrl.contains(marker)) {
          final path = imageUrl.split(marker).last;
          final expectedPrefix = '$userId/';

          if (path.startsWith(expectedPrefix)) {
            try {
              await supabase.storage.from('posts').remove([path]);
            } catch (_) {
              // The database row is already deleted. Storage cleanup is best effort.
            }
          }
        }
      }

      if (mounted) {
        showNotice(context, context.helinkText('post_deleted'));
        widget.onChanged();
      }
    } catch (e) {
      if (mounted) showNotice(context, errorText(e));
    }
  }

  Future<void> editPost() async {
    if (widget.post['user_id'] != supabase.auth.currentUser?.id) return;
    final editor = TextEditingController(text: widget.post['content']?.toString() ?? '');
    final updated = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(dialogContext.helinkText('edit_post')),
        content: TextField(
          controller: editor,
          autofocus: true,
          minLines: 3,
          maxLines: 8,
          maxLength: 10000,
          decoration: InputDecoration(hintText: dialogContext.helinkText('write_caption')),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: Text(dialogContext.helinkText('cancel'))),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, editor.text.trim()), child: Text(dialogContext.helinkText('save'))),
        ],
      ),
    );
    editor.dispose();
    if (updated == null || updated.isEmpty || !mounted) return;
    try {
      await supabase.from('posts').update({'content': updated})
          .eq('id', postId).eq('user_id', supabase.auth.currentUser!.id);
      PostsSync.instance.bump();
      if (mounted) showNotice(context, context.helinkText('post_updated'));
    } catch (e) {
      if (mounted) showNotice(context, errorText(e));
    }
  }

  void openComments() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CommentsPage(postId: postId),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = supabase.auth.currentUser?.id;
    final isOwner = widget.post['user_id'] == currentUser;

    final image = widget.post['image_url']?.toString() ?? '';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ProfileBuilder(
          userId: widget.post['user_id'].toString(),
          builder: (context, profile) => ListTile(
            leading: UserAvatar(
              url: avatarUrl(profile),
              fallback: displayName(profile),
            ),
            title: Text(
              displayName(profile),
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Text(
              '@${username(profile)}',
              style: const TextStyle(color: grey, fontSize: 12),
            ),
            trailing: PopupMenuButton<String>(
              onSelected: (value) {
                if (value == 'edit' && isOwner) editPost();
                if (value == 'delete' && isOwner) deletePost();
                if (value == 'report' && !isOwner) {
                  reportCommunityContent(context, 'post', postId);
                }
              },
              itemBuilder: (_) => [
                if (isOwner)
                  PopupMenuItem(
                    value: 'edit',
                    child: Text(context.helinkText('edit_post')),
                  ),
                if (isOwner)
                  PopupMenuItem(
                    value: 'delete',
                    child: Text(context.helinkText('delete')),
                  )
                else
                  PopupMenuItem(
                    value: 'report',
                    child: Text(context.helinkText('report')),
                  ),
              ],
            ),
          ),
        ),
        if (image.isNotEmpty)
          Image.network(
            image,
            width: double.infinity,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) {
              return SizedBox(
                height: 180,
                child: Center(child: Text(context.helinkText('image_unavailable'))),
              );
            },
          ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
          child: Row(
            children: [
              IconButton(
                onPressed: toggleLike,
                icon: Icon(
                  liked ? Icons.favorite : Icons.favorite_border,
                  color: liked ? red : black,
                ),
              ),
              IconButton(
                onPressed: openComments,
                icon: const Icon(Icons.mode_comment_outlined),
              ),
              const Spacer(),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text(
            '$likesCount ${context.helinkText('likes')}',
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
        if (widget.post['content']?.toString().isNotEmpty == true)
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(widget.post['content'].toString()),
          ),
        const Divider(height: 1),
      ],
    );
  }
}

// ============================================================
// CRÉER UNE PUBLICATION
// ============================================================

class CreatePostPage extends StatefulWidget {
  const CreatePostPage({super.key});

  @override
  State<CreatePostPage> createState() => _CreatePostPageState();
}

class _CreatePostPageState extends State<CreatePostPage> {
  final controller = TextEditingController();

  Uint8List? imageBytes;
  String? imageName;

  bool loading = false;

  Future<void> selectImage() async {
    try {
      final file = await picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
        maxWidth: 1600,
        maxHeight: 1600,
      );

      if (file == null) return;

      final bytes = await file.readAsBytes();

      if (bytes.length > 10 * 1024 * 1024) {
        throw Exception(context.helinkText('image_too_large'));
      }

      if (!mounted) return;

      setState(() {
        imageBytes = bytes;
        imageName = file.name;
      });
    } catch (e) {
      if (mounted) showNotice(context, errorText(e));
    }
  }

  Future<void> publish() async {
    if (loading) return;

    final user = supabase.auth.currentUser;

    if (user == null) return;

    final content = controller.text.trim();

    if (content.isEmpty && imageBytes == null) {
      showNotice(context, context.helinkText('add_text_or_photo'));
      return;
    }

    setState(() => loading = true);

    String? uploadedPath;

    try {
      String? imageUrl;

      if (imageBytes != null) {
        final original = imageName ?? 'photo.jpg';
        final extension = original.contains('.')
            ? original.split('.').last.toLowerCase()
            : 'jpg';

        const allowed = ['jpg', 'jpeg', 'png', 'webp'];

        if (!allowed.contains(extension)) {
          throw Exception(context.helinkText('unsupported_image'));
        }

        final fileName =
            '${DateTime.now().microsecondsSinceEpoch}.$extension';

        uploadedPath = '${user.id}/$fileName';

        final contentType = switch (extension) {
          'png' => 'image/png',
          'webp' => 'image/webp',
          _ => 'image/jpeg',
        };

        await supabase.storage.from('posts').uploadBinary(
          uploadedPath,
          imageBytes!,
          fileOptions: FileOptions(
            contentType: contentType,
            upsert: false,
          ),
        );

        imageUrl =
            supabase.storage.from('posts').getPublicUrl(uploadedPath);
      }

      await supabase.from('posts').insert({
        'user_id': user.id,
        'content': content,
        'image_url': imageUrl,
      });

      // Accueil et Profil se rechargent automatiquement.
      PostsSync.instance.bump();

      if (!mounted) return;

      controller.clear();

      setState(() {
        imageBytes = null;
        imageName = null;
      });

      showNotice(context, context.helinkText('post_shared'));

    } catch (e) {
      if (uploadedPath != null) {
        try {
          await supabase.storage.from('posts').remove([uploadedPath]);
        } catch (_) {}
      }

      if (mounted) showNotice(context, errorText(e));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(context.helinkText('new_post')),
        actions: [
          TextButton(
            onPressed: loading ? null : publish,
            child: loading
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(
                    context.helinkText('share'),
                    style: const TextStyle(
                      color: blue,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: controller,
            maxLines: 5,
            decoration: InputDecoration(
              hintText: context.helinkText('write_caption'),
              border: InputBorder.none,
            ),
          ),
          const SizedBox(height: 15),
          if (imageBytes != null)
            Stack(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Image.memory(
                    imageBytes!,
                    width: double.infinity,
                    height: 300,
                    fit: BoxFit.cover,
                  ),
                ),
                Positioned(
                  top: 8,
                  right: 8,
                  child: IconButton(
                    onPressed: () {
                      setState(() {
                        imageBytes = null;
                        imageName = null;
                      });
                    },
                    icon: const Icon(Icons.close, color: Colors.white),
                    style: IconButton.styleFrom(
                      backgroundColor: Colors.black54,
                    ),
                  ),
                ),
              ],
            ),
          const SizedBox(height: 20),
          OutlinedButton.icon(
            onPressed: loading ? null : selectImage,
            icon: const Icon(Icons.photo_library_outlined),
            label: Text(context.helinkText('choose_photo')),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// COMMENTAIRES
// ============================================================

class CommentsPage extends StatefulWidget {
  final String postId;

  const CommentsPage({super.key, required this.postId});

  @override
  State<CommentsPage> createState() => _CommentsPageState();
}

class _CommentsPageState extends State<CommentsPage> {
  final controller = TextEditingController();

  List<Map<String, dynamic>> comments = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    loadComments();
  }

  Future<void> loadComments() async {
    try {
      final result = await supabase
          .from('comments')
          .select()
          .eq('post_id', widget.postId)
          .order('created_at');

      final hiddenIds = await moderatedContentIds('comment');
      final blockedIds = await myBlockedMemberIds();
      final list = List<Map<String, dynamic>>.from(result)
          .where((comment) =>
              !hiddenIds.contains(comment['id'].toString()) &&
              !blockedIds.contains(comment['user_id'].toString()))
          .toList();

      await ProfileStore.instance.prefetch(list.map((c) => c['user_id']));

      if (!mounted) return;

      setState(() {
        comments = list;
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => loading = false);
      showNotice(context, errorText(e));
    }
  }

  Future<void> sendComment() async {
    final text = controller.text.trim();

    if (text.isEmpty) return;

    final user = supabase.auth.currentUser;
    if (user == null) return;

    try {
      await supabase.from('comments').insert({
        'post_id': widget.postId,
        'user_id': user.id,
        'content': text,
      });

      controller.clear();
      await loadComments();
    } catch (e) {
      if (mounted) showNotice(context, errorText(e));
    }
  }

  Future<void> deleteComment(Map<String, dynamic> comment) async {
    final user = supabase.auth.currentUser;

    if (comment['user_id'] != user?.id) return;

    try {
      await supabase
          .from('comments')
          .delete()
          .eq('id', comment['id']);

      await loadComments();
    } catch (e) {
      if (mounted) showNotice(context, errorText(e));
    }
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(context.helinkText('comments'))),
      body: Column(
        children: [
          Expanded(
            child: loading
                ? const Center(child: CircularProgressIndicator())
                : ListView(
                    children: comments.map((comment) {
                      final own = comment['user_id'] ==
                          supabase.auth.currentUser?.id;

                      return ProfileBuilder(
                        userId: comment['user_id'].toString(),
                        builder: (context, profile) => ListTile(
                          leading: UserAvatar(
                            url: avatarUrl(profile),
                            fallback: displayName(profile),
                            size: 36,
                          ),
                          title: Text(
                            displayName(profile),
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          subtitle: Text(comment['content'].toString()),
                          trailing: own
                              ? IconButton(
                                  onPressed: () => deleteComment(comment),
                                  icon: const Icon(
                                    Icons.delete_outline,
                                    color: grey,
                                  ),
                                )
                              : null,
                        ),
                      );
                    }).toList(),
                  ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: controller,
                      decoration: InputDecoration(
                        hintText: context.helinkText('write_comment'),
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: sendComment,
                    icon: const Icon(Icons.send, color: blue),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// RECHERCHE
// ============================================================

class ExplorePage extends StatefulWidget {
  const ExplorePage({super.key});

  @override
  State<ExplorePage> createState() => _ExplorePageState();
}

class _ExplorePageState extends State<ExplorePage> {
  static const int _pageSize = 30;

  final controller = TextEditingController();
  final promotionController = TextEditingController();
  final studyDomainController = TextEditingController();
  final professionController = TextEditingController();

  List<Map<String, dynamic>> results = [];
  bool loading = false;
  bool loadingMore = false;
  bool hasMore = false;
  bool searchFailed = false;
  int _request = 0;
  int _rawFetchedCount = 0;

  Timer? timer;

  void search(String value) {
    // Invalidate an in-flight request immediately, not after the debounce.
    _request++;
    timer?.cancel();

    timer = Timer(const Duration(milliseconds: 400), () {
      searchProfiles(request: _request);
    });
  }

  String _escapeLike(String value) => value
      .replaceAll(r'\', r'\\')
      .replaceAll('%', r'\%')
      .replaceAll('_', r'\_');

  String _quotePostgrest(String value) =>
      '"${value.replaceAll(r'\', r'\\').replaceAll('"', r'\"')}"';

  Future<void> searchProfiles({required int request, bool append = false}) async {
    if (append && (loading || loadingMore || !hasMore)) return;
    final value = controller.text.trim();
    final promotion = promotionController.text.trim();
    final domain = studyDomainController.text.trim();
    final profession = professionController.text.trim();
    if (value.isEmpty && promotion.isEmpty && domain.isEmpty && profession.isEmpty) {
      if (mounted && request == _request) {
        setState(() {
          results = [];
          loading = false;
          loadingMore = false;
          hasMore = false;
          searchFailed = false;
          _rawFetchedCount = 0;
        });
      }
      return;
    }

    setState(() {
      if (append) {
        loadingMore = true;
      } else {
        loading = true;
        loadingMore = false;
        results = [];
        hasMore = false;
        searchFailed = false;
        _rawFetchedCount = 0;
      }
    });

    try {
      dynamic query = supabase.from('profiles').select();
      if (value.isNotEmpty) {
        final escaped = _quotePostgrest('%${_escapeLike(value)}%');
        query = query.or(
          'display_name.ilike.$escaped,username.ilike.$escaped',
        );
      }
      if (promotion.isNotEmpty) {
        query = query.ilike('promotion', '%${_escapeLike(promotion)}%');
      }
      if (domain.isNotEmpty) {
        query = query.ilike('study_domain', '%${_escapeLike(domain)}%');
      }
      if (profession.isNotEmpty) {
        query = query.ilike('profession', '%${_escapeLike(profession)}%');
      }
      // The server page cursor counts raw rows. Some rows may then be hidden
      // or blocked locally, so `results.length` is not a safe offset.
      final offset = append ? _rawFetchedCount : 0;
      final result = await query
          .order('display_name', ascending: true)
          .order('id', ascending: true)
          .range(offset, offset + _pageSize - 1);

      if (!mounted || request != _request) return;

      final hiddenIds = await moderatedContentIds('profile');
      final blockedIds = await myBlockedMemberIds();
      if (!mounted || request != _request) return;
      final rawRows = List<Map<String, dynamic>>.from(result);
      final list = rawRows
          .where((profile) =>
              !hiddenIds.contains(profile['id'].toString()) &&
              !blockedIds.contains(profile['id'].toString()))
          .toList();

      // Les profils trouvés alimentent le cache central.
      for (final row in list) {
        ProfileStore.instance.put(row);
      }

      setState(() {
        if (append) {
          final byId = {for (final row in results) row['id'].toString(): row};
          for (final row in list) {
            byId[row['id'].toString()] = row;
          }
          results = byId.values.toList();
        } else {
          results = list;
        }
        _rawFetchedCount = offset + rawRows.length;
        hasMore = rawRows.length == _pageSize;
        loading = false;
        loadingMore = false;
        searchFailed = false;
      });
    } catch (e) {
      if (!mounted || request != _request) return;

      setState(() {
        loading = false;
        loadingMore = false;
        searchFailed = true;
      });
      showNotice(context, errorText(e));
    }
  }

  @override
  void dispose() {
    timer?.cancel();
    controller.dispose();
    promotionController.dispose();
    studyDomainController.dispose();
    professionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: Column(children: [
            TextField(
              controller: controller,
              onChanged: search,
              decoration: InputDecoration(
                hintText: context.helinkText('member_search_hint'),
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: const Color(0xFFF3F3F3),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 8),
            LayoutBuilder(builder: (context, constraints) {
              final width = constraints.maxWidth > 700
                  ? (constraints.maxWidth - 16) / 3
                  : constraints.maxWidth;
              Widget filter(TextEditingController c, String label) => SizedBox(
                    width: width,
                    child: TextField(
                      controller: c,
                      onChanged: search,
                      decoration: InputDecoration(
                        labelText: label,
                        isDense: true,
                        border: const OutlineInputBorder(
                          borderSide: BorderSide(color: border),
                        ),
                      ),
                    ),
                  );
              return Wrap(spacing: 8, runSpacing: 8, children: [
                filter(promotionController, 'Promotion'),
                filter(studyDomainController, 'Domaine d’études'),
                filter(professionController, 'Profession'),
              ]);
            }),
          ]),
        ),
        if (loading) const LinearProgressIndicator(),
        Expanded(
          child: ListView(
            children: results.map<Widget>((found) {
              return ProfileBuilder(
                userId: found['id'].toString(),
                initial: found,
                builder: (context, live) {
                  final profile = live ?? found;

                  return ListTile(
                    leading: UserAvatar(
                      url: avatarUrl(profile),
                      fallback: displayName(profile),
                    ),
                    title: Text(displayName(profile)),
                    subtitle: Text('@${username(profile)}'),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => MemberProfilePage(
                            profile: profile,
                          ),
                        ),
                      );
                    },
                  );
                },
              );
            }).toList()
              ..addAll([
                if (results.isEmpty && !loading && !searchFailed &&
                    (controller.text.trim().isNotEmpty ||
                        promotionController.text.trim().isNotEmpty ||
                        studyDomainController.text.trim().isNotEmpty ||
                        professionController.text.trim().isNotEmpty))
                  Padding(
                    padding: EdgeInsets.all(32),
                    child: EmptyPanel(
                      icon: Icons.search_off,
                      title: context.helinkText('no_members_found'),
                      message: context.helinkText('try_other_filters'),
                    ),
                  ),
                if (hasMore)
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Center(
                      child: TextButton(
                        onPressed: loadingMore
                            ? null
                            : () => searchProfiles(
                                  request: _request,
                                  append: true,
                                ),
                        child: loadingMore
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : Text(context.helinkText('load_more_members')),
                      ),
                    ),
                  ),
              ]),
          ),
        ),
      ],
    );
  }
}

// ============================================================
// PROFIL D'UN MEMBRE
// ============================================================

class MemberProfilePage extends StatelessWidget {
  final Map<String, dynamic> profile;

  const MemberProfilePage({
    super.key,
    required this.profile,
  });

  @override
  Widget build(BuildContext context) {
    final id = profile['id'].toString();

    return Scaffold(
      appBar: AppBar(title: Text(context.helinkText('profile'))),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _loadVisibleMemberPosts(id),
        builder: (context, snapshot) {
          final posts = snapshot.data ?? [];

          // Seul l'en-tête réagit aux changements de profil ; la requête des
          // publications (FutureBuilder) n'est pas relancée.
          return ProfileBuilder(
            userId: id,
            initial: profile,
            builder: (context, live) {
              final profile = live ?? this.profile;

              return ListView(
            children: [
              const SizedBox(height: 20),
              Center(
                child: UserAvatar(
                  url: avatarUrl(profile),
                  size: 90,
                  fallback: displayName(profile),
                ),
              ),
              const SizedBox(height: 12),
              Center(
                child: Text(
                  displayName(profile),
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 20,
                  ),
                ),
              ),
              Center(
                child: Text(
                  '@${username(profile)}',
                  style: const TextStyle(color: grey),
                ),
              ),
              if (profile['bio'] != null)
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    profile['bio'].toString(),
                    textAlign: TextAlign.center,
                  ),
                ),
              if ((profile['promotion']?.toString().trim().isNotEmpty ?? false) ||
                  (profile['study_domain']?.toString().trim().isNotEmpty ?? false) ||
                  (profile['profession']?.toString().trim().isNotEmpty ?? false))
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (profile['promotion']?.toString().trim().isNotEmpty ?? false)
                        _profileDetail('Promotion', profile['promotion']),
                      if (profile['study_domain']?.toString().trim().isNotEmpty ?? false)
                        _profileDetail('Domaine d’études', profile['study_domain']),
                      if (profile['profession']?.toString().trim().isNotEmpty ?? false)
                        _profileDetail('Profession', profile['profession']),
                    ],
                  ),
                ),
              const Divider(),
              const Padding(
                padding: EdgeInsets.all(12),
                child: Text(
                  'Publications',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
              if (snapshot.connectionState == ConnectionState.waiting)
                const Center(child: CircularProgressIndicator()),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                padding: const EdgeInsets.all(3),
                gridDelegate:
                    const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  crossAxisSpacing: 3,
                  mainAxisSpacing: 3,
                ),
                itemCount: posts.length,
                itemBuilder: (context, index) {
                  final image = posts[index]['image_url']?.toString();

                  if (image == null || image.isEmpty) {
                    return Container(
                      color: const Color(0xFFF1F1F1),
                      child: const Icon(Icons.notes),
                    );
                  }

                  return Image.network(
                    image,
                    fit: BoxFit.cover,
                  );
                },
              ),
            ],
              );
            },
          );
        },
      ),
    );
  }

  Widget _profileDetail(String label, dynamic value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: RichText(
          text: TextSpan(
            style: const TextStyle(color: black, fontSize: 14),
            children: [
              TextSpan(
                text: '$label : ',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              TextSpan(
                text: value.toString(),
                style: const TextStyle(color: grey),
              ),
            ],
          ),
        ),
      );
}

Future<List<Map<String, dynamic>>> _loadVisibleMemberPosts(String userId) async {
  final result = await supabase
      .from('posts')
      .select()
      .eq('user_id', userId)
      .order('created_at', ascending: false);
  final hiddenIds = await moderatedContentIds('post');
  return List<Map<String, dynamic>>.from(result)
      .where((post) => !hiddenIds.contains(post['id'].toString()))
      .toList();
}

// ============================================================
// PROFIL PERSONNEL
// ============================================================

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  Map<String, dynamic>? profile;
  List<Map<String, dynamic>> posts = [];

  bool loading = true;

  // Photo de profil : aperçu local + état d'envoi
  Uint8List? avatarPreview;
  bool uploadingAvatar = false;

  int _postsRequest = 0;

  @override
  void initState() {
    super.initState();
    ProfileStore.instance.addListener(_onProfilesChanged);
    PostsSync.instance.revision.addListener(_onPostsChanged);
    loadProfile();
  }

  @override
  void dispose() {
    ProfileStore.instance.removeListener(_onProfilesChanged);
    PostsSync.instance.revision.removeListener(_onPostsChanged);
    super.dispose();
  }

  // Le cache central a changé (modification, Realtime...) : on l'affiche tout
  // de suite, sans rechargement manuel.
  void _onProfilesChanged() {
    final id = supabase.auth.currentUser?.id;

    if (!mounted || id == null) return;

    final latest = ProfileStore.instance.peek(id);

    if (latest != null && !identical(latest, profile)) {
      setState(() => profile = latest);
    }
  }

  // Publication ajoutée ou supprimée : la grille se met à jour toute seule.
  void _onPostsChanged() {
    if (mounted) loadPosts();
  }

  Future<void> loadPosts() async {
    final id = supabase.auth.currentUser?.id;

    if (id == null) return;

    final request = ++_postsRequest;

    try {
      final result = await supabase
          .from('posts')
          .select()
          .eq('user_id', id)
          .order('created_at', ascending: false);
      final hiddenIds = await moderatedContentIds('post');

      if (!mounted || request != _postsRequest) return;

      setState(() {
        posts = List<Map<String, dynamic>>.from(result)
            .where((post) => !hiddenIds.contains(post['id'].toString()))
            .toList();
      });
    } catch (e) {
      if (mounted) showNotice(context, errorText(e));
    }
  }

  Future<void> loadProfile() async {
    final id = supabase.auth.currentUser?.id;

    if (id == null) return;

    try {
      final data = await ProfileStore.instance.get(id, force: true);

      await loadPosts();

      if (!mounted) return;

      setState(() {
        profile = data ?? profile;
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() => loading = false);
      showNotice(context, errorText(e));
    }
  }

  Future<void> editProfile() async {
    final name = TextEditingController(
      text: profile?['display_name']?.toString() ?? '',
    );

    final userName = TextEditingController(
      text: profile?['username']?.toString() ?? '',
    );

    final bio = TextEditingController(
      text: profile?['bio']?.toString() ?? '',
    );
    final promotion = TextEditingController(
      text: profile?['promotion']?.toString() ?? '',
    );
    final studyDomain = TextEditingController(
      text: profile?['study_domain']?.toString() ?? '',
    );
    final profession = TextEditingController(
      text: profile?['profession']?.toString() ?? '',
    );

    final save = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.helinkText('edit_profile')),
        content: SingleChildScrollView(
          child: Column(
            children: [
              TextField(
                controller: name,
                decoration: InputDecoration(labelText: context.helinkText('name')),
              ),
              TextField(
                controller: userName,
                decoration: InputDecoration(labelText: context.helinkText('username')),
              ),
              TextField(
                controller: bio,
                maxLines: 3,
                decoration: InputDecoration(labelText: context.helinkText('bio')),
              ),
              TextField(
                controller: promotion,
                decoration: InputDecoration(labelText: context.helinkText('promotion')),
              ),
              TextField(
                controller: studyDomain,
                decoration: InputDecoration(labelText: context.helinkText('study_domain')),
              ),
              TextField(
                controller: profession,
                decoration: InputDecoration(labelText: context.helinkText('profession')),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(context.helinkText('cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(context.helinkText('save')),
          ),
        ],
      ),
    );

    if (save == true) {
      try {
        final updated = await supabase
            .from('profiles')
            .update({
              'display_name': name.text.trim(),
              'username': userName.text.trim(),
              'bio': bio.text.trim(),
              'promotion': promotion.text.trim(),
              'study_domain': studyDomain.text.trim(),
              'profession': profession.text.trim(),
            })
            .eq('id', supabase.auth.currentUser!.id)
            .select();

        if (updated.isEmpty) {
          throw Exception(
            'Profil introuvable : les modifications n’ont pas été enregistrées.',
          );
        }

        // Cache central : toutes les vues de profil reçoivent les nouvelles
        // informations, y compris les champs d’études et profession.
        ProfileStore.instance.put(updated.first);

        if (mounted) showNotice(context, 'Profil modifié.');
      } catch (e) {
        if (mounted) showNotice(context, errorText(e));
      }
    }

    name.dispose();
    userName.dispose();
    bio.dispose();
    promotion.dispose();
    studyDomain.dispose();
    profession.dispose();
  }

  Future<void> changeAvatar() async {
    if (uploadingAvatar) return;

    final user = supabase.auth.currentUser;
    if (user == null) return;

    try {
      final file = await picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
        maxWidth: 1024,
        maxHeight: 1024,
      );

      if (file == null) return;

      final bytes = await file.readAsBytes();

      if (bytes.length > 5 * 1024 * 1024) {
        throw Exception('Photo limitée à 5 Mo.');
      }

      if (!mounted) return;

      // Aperçu immédiat + indicateur de chargement
      setState(() {
        avatarPreview = bytes;
        uploadingAvatar = true;
      });

      // 1) Envoi dans le bucket Storage « avatars »
      final url = await uploadImage(
        bucket: 'avatars',
        bytes: bytes,
        originalName: file.name,
        userId: user.id,
        mimeType: file.mimeType,
      );

      // 2) Enregistrement de l'URL dans profiles.avatar_url
      final updated = await supabase
          .from('profiles')
          .update({'avatar_url': url})
          .eq('id', user.id)
          .select();

      if (updated.isEmpty) {
        throw Exception(
          'Profil introuvable : la photo n’a pas pu être enregistrée.',
        );
      }

      // 3) Pré-chargement de l'image distante pour éviter un « clignotement »
      if (mounted) {
        try {
          await precacheImage(NetworkImage(url), context);
        } catch (_) {}
      }

      if (!mounted) return;

      // 4) Mise à jour immédiate de l'avatar affiché
      // Cache central : la nouvelle photo apparaît partout immédiatement.
      ProfileStore.instance.put(updated.first);

      setState(() {
        profile = ProfileStore.instance.peek(user.id) ?? profile;
        avatarPreview = null;
        uploadingAvatar = false;
      });

      showNotice(context, 'Photo de profil modifiée.');
    } catch (e) {
      if (!mounted) return;

      setState(() {
        avatarPreview = null;
        uploadingAvatar = false;
      });

      showNotice(context, errorText(e));
    }
  }

  Future<void> logout() async {
    await supabase.auth.signOut();
  }

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Center(child: CircularProgressIndicator());
    }

    final name = displayName(profile);

    return RefreshIndicator(
      onRefresh: loadProfile,
      child: ListView(
      children: [
        const SizedBox(height: 25),
        Center(
          child: GestureDetector(
            onTap: changeAvatar,
            child: Stack(
              children: [
                UserAvatar(
                  url: avatarUrl(profile),
                  size: 100,
                  fallback: name,
                  previewBytes: avatarPreview,
                ),
                if (uploadingAvatar)
                  Positioned.fill(
                    child: Container(
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.black38,
                      ),
                      child: const Center(
                        child: SizedBox(
                          width: 28,
                          height: 28,
                          child: CircularProgressIndicator(
                            strokeWidth: 3,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ),
                const Positioned(
                  right: 0,
                  bottom: 0,
                  child: CircleAvatar(
                    radius: 16,
                    backgroundColor: blue,
                    child: Icon(
                      Icons.camera_alt,
                      size: 16,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Center(
          child: Text(
            name,
            style: const TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        Center(
          child: Text(
            '@${username(profile)}',
            style: const TextStyle(color: grey),
          ),
        ),
        if (profile?['bio'] != null)
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              profile!['bio'].toString(),
              textAlign: TextAlign.center,
            ),
          ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 25),
          child: OutlinedButton(
            onPressed: editProfile,
            child: Text(context.helinkText('edit_profile')),
          ),
        ),
        const Divider(height: 30),
        const Padding(
          padding: EdgeInsets.all(12),
          child: Text(
            'Mes publications',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.all(3),
          gridDelegate:
              const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            crossAxisSpacing: 3,
            mainAxisSpacing: 3,
          ),
          itemCount: posts.length,
          itemBuilder: (context, index) {
            final image = posts[index]['image_url']?.toString();

            if (image == null || image.isEmpty) {
              return Container(
                color: const Color(0xFFF1F1F1),
                child: const Icon(Icons.notes),
              );
            }

            return Image.network(image, fit: BoxFit.cover);
          },
        ),
        Padding(
          padding: const EdgeInsets.all(20),
          child: OutlinedButton.icon(
            onPressed: logout,
            icon: const Icon(Icons.logout),
            label: Text(context.helinkText('logout')),
          ),
        ),
        // ---------- AJOUT : signature ----------
        const Padding(
          padding: EdgeInsets.fromLTRB(20, 8, 20, 32),
          child: Column(
            children: [
              Text(
                'HELINK © 2026',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 11,
                  color: grey,
                  fontWeight: FontWeight.w500,
                  letterSpacing: 0.5,
                ),
              ),
              SizedBox(height: 4),
              Text(
                'Idée & CEO : Mettelus Luderson',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 11, color: grey),
              ),
              SizedBox(height: 2),
              Text(
                'Développement : Fawenbert Régis',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 11, color: grey),
              ),
            ],
          ),
        ),
        // ---------- FIN AJOUT ----------
      ],
      ),
    );
  }
}

// ============================================================
// MESSAGERIE
// ============================================================

class InboxPage extends StatefulWidget {
  const InboxPage({super.key});

  @override
  State<InboxPage> createState() => _InboxPageState();
}

class _InboxPageState extends State<InboxPage> {
  List<Map<String, dynamic>> conversations = [];
  bool loading = true;
  RealtimeChannel? _channel;
  Timer? _refreshDebounce;
  bool _refreshing = false;
  bool _refreshRequested = false;
  final Map<String, DateTime> _messageActivity = {};
  final Map<String, String> _messagePreview = {};

  @override
  void initState() {
    super.initState();
    loadConversations();
    final channel = supabase.channel(
      'helink-inbox-${supabase.auth.currentUser!.id}',
    );
    _channel = channel;
    channel
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'conversations',
          callback: _onInboxChange,
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'messages',
          callback: _onInboxChange,
        )
        .subscribe((status, error) {
      if (status == RealtimeSubscribeStatus.subscribed) {
        _scheduleConversationRefresh();
      }
    });
  }

  void _onInboxChange(PostgresChangePayload payload) {
    if (payload.table == 'messages' &&
        payload.eventType == PostgresChangeEvent.insert) {
      final row = payload.newRecord;
      final conversationId = row['conversation_id']?.toString();
      final createdAt = DateTime.tryParse(row['created_at']?.toString() ?? '');
      if (conversationId != null && createdAt != null) {
        final previous = _messageActivity[conversationId];
        if (previous == null || createdAt.isAfter(previous)) {
          _messageActivity[conversationId] = createdAt;
          _messagePreview[conversationId] = row['content']?.toString() ?? '';
        }
      }
    }
    _scheduleConversationRefresh();
  }

  void _scheduleConversationRefresh() {
    _refreshDebounce?.cancel();
    _refreshDebounce = Timer(
      const Duration(milliseconds: 250),
      loadConversations,
    );
  }

  Future<void> loadConversations() async {
    if (_refreshing) {
      _refreshRequested = true;
      return;
    }
    _refreshing = true;
    try {
      final userId = supabase.auth.currentUser!.id;

      final result = await supabase
          .from('conversations')
          .select()
          .or('user1_id.eq.$userId,user2_id.eq.$userId')
          .order('updated_at', ascending: false);

      final list = List<Map<String, dynamic>>.from(result);
      final blockedIds = await myBlockedMemberIds();
      list.removeWhere((conversation) {
        final otherId = conversation['user1_id'] == userId
            ? conversation['user2_id']
            : conversation['user1_id'];
        return blockedIds.contains(otherId.toString());
      });

      list.sort((a, b) {
        DateTime activity(Map<String, dynamic> row) {
          final serverTime = DateTime.tryParse(
                row['updated_at']?.toString() ?? '',
              ) ??
              DateTime.fromMillisecondsSinceEpoch(0);
          final eventTime = _messageActivity[row['id'].toString()];
          return eventTime != null && eventTime.isAfter(serverTime)
              ? eventTime
              : serverTime;
        }

        return activity(b).compareTo(activity(a));
      });

      for (final conversation in list) {
        final otherId = conversation['user1_id'] == userId
            ? conversation['user2_id']
            : conversation['user1_id'];

        conversation['other_id'] = otherId.toString();
      }

      // Tous les interlocuteurs en une seule requête.
      await ProfileStore.instance.prefetch(list.map((c) => c['other_id']));

      if (!mounted) return;

      setState(() {
        conversations = list;
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() => loading = false);
      showNotice(context, errorText(e));
    } finally {
      _refreshing = false;
      if (_refreshRequested && mounted) {
        _refreshRequested = false;
        scheduleMicrotask(loadConversations);
      }
    }
  }

  Future<void> startConversation(Map<String, dynamic> profile) async {
    final currentId = supabase.auth.currentUser!.id;
    final otherId = profile['id'].toString();

    if (currentId == otherId) return;

    try {
      final existing = await supabase
          .from('conversations')
          .select()
          .or(
            'and(user1_id.eq.$currentId,user2_id.eq.$otherId),'
            'and(user1_id.eq.$otherId,user2_id.eq.$currentId)',
          )
          .maybeSingle();

      Map<String, dynamic> conversation;

      if (existing != null) {
        conversation = existing;
      } else {
        final first = currentId.compareTo(otherId) < 0
            ? currentId
            : otherId;

        final second = currentId.compareTo(otherId) < 0
            ? otherId
            : currentId;

        conversation = await supabase
            .from('conversations')
            .insert({
              'user1_id': first,
              'user2_id': second,
            })
            .select()
            .single();
      }

      if (!mounted) return;

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ChatPage(
            conversation: conversation,
            otherProfile: profile,
          ),
        ),
      ).then((_) => loadConversations());
    } catch (e) {
      if (mounted) showNotice(context, errorText(e));
    }
  }

  Future<void> findMember() async {
    final selected = await showSearch<Map<String, dynamic>?>(
      context: context,
      delegate: MemberSearchDelegate(),
    );

    if (selected != null) {
      await startConversation(selected);
    }
  }

  @override
  void dispose() {
    _refreshDebounce?.cancel();
    final channel = _channel;
    if (channel != null) unawaited(supabase.removeChannel(channel));
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(context.helinkText('messages')),
        actions: [
          IconButton(
            onPressed: findMember,
            icon: const Icon(Icons.edit_square),
          ),
        ],
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : conversations.isEmpty
              ? EmptyPanel(
                  icon: Icons.send_outlined,
                  title: context.helinkText('no_messages'),
                  message: context.helinkText('start_conversation'),
                )
              : RefreshIndicator(
                  onRefresh: loadConversations,
                  child: ListView(
                    children: conversations.map((conversation) {
                      return ProfileBuilder(
                        userId: conversation['other_id'].toString(),
                        builder: (context, profile) {
                          return ListTile(
                            leading: UserAvatar(
                              url: avatarUrl(profile),
                              fallback: displayName(profile),
                            ),
                            title: Text(displayName(profile)),
                            subtitle: Text(
                              _messagePreview[conversation['id'].toString()] ??
                                  '@${username(profile)}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => ChatPage(
                                    conversation: conversation,
                                    otherProfile: profile ??
                                        {'id': conversation['other_id']},
                                  ),
                                ),
                              ).then((_) => loadConversations());
                            },
                          );
                        },
                      );
                    }).toList(),
                  ),
                ),
    );
  }
}

// ============================================================
// RECHERCHE DE MEMBRES POUR MESSAGERIE
// ============================================================

class MemberSearchDelegate extends SearchDelegate<Map<String, dynamic>?> {
  @override
  String get searchFieldLabel => 'Rechercher un membre';

  @override
  List<Widget> buildActions(BuildContext context) {
    return [
      IconButton(
        onPressed: () => query = '',
        icon: const Icon(Icons.clear),
      ),
    ];
  }

  @override
  Widget buildLeading(BuildContext context) {
    return IconButton(
      onPressed: () => close(context, null),
      icon: const Icon(Icons.arrow_back),
    );
  }

  Future<List<Map<String, dynamic>>> searchMembers() async {
    if (query.trim().isEmpty) return [];

    final escaped = query
        .trim()
        .replaceAll(r'\', r'\\')
        .replaceAll('%', r'\%')
        .replaceAll('_', r'\_');
    final pattern =
        '"${'%$escaped%'.replaceAll(r'\', r'\\').replaceAll('"', r'\"')}"';

    final result = await supabase
        .from('profiles')
        .select()
        .or('display_name.ilike.$pattern,username.ilike.$pattern')
        .neq('id', supabase.auth.currentUser!.id)
        .limit(20);

    final hiddenIds = await moderatedContentIds('profile');
    final blockedIds = await myBlockedMemberIds();
    final list = List<Map<String, dynamic>>.from(result)
        .where((row) =>
            !hiddenIds.contains(row['id'].toString()) &&
            !blockedIds.contains(row['id'].toString()))
        .toList();

    // Les profils trouvés alimentent le cache central.
    for (final row in list) {
      ProfileStore.instance.put(row);
    }

    return list;
  }

  @override
  Widget buildResults(BuildContext context) {
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: searchMembers(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        return ListView(
          children: snapshot.data!.map((profile) {
            return ListTile(
              leading: UserAvatar(
                url: avatarUrl(profile),
                fallback: displayName(profile),
              ),
              title: Text(displayName(profile)),
              subtitle: Text('@${username(profile)}'),
              onTap: () => close(context, profile),
            );
          }).toList(),
        );
      },
    );
  }

  @override
  Widget buildSuggestions(BuildContext context) {
    return buildResults(context);
  }
}

// ============================================================
// DISCUSSION PRIVÉE
// ============================================================

class ChatPage extends StatefulWidget {
  final Map<String, dynamic> conversation;
  final Map<String, dynamic> otherProfile;

  const ChatPage({
    super.key,
    required this.conversation,
    required this.otherProfile,
  });

  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  final controller = TextEditingController();

  final Map<String, Map<String, dynamic>> _messagesById = {};
  List<Map<String, dynamic>> messages = [];
  bool loading = true;
  bool sending = false;
  bool _loadingMessages = false;
  bool _reloadAfterFetch = false;
  RealtimeChannel? _channel;
  Timer? _reconcileDebounce;

  String get conversationId =>
      widget.conversation['id'].toString();

  @override
  void initState() {
    super.initState();

    loadMessages();
    final channel = supabase.channel(
      'helink-chat-$conversationId-${DateTime.now().microsecondsSinceEpoch}',
    );
    _channel = channel;
    channel
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'messages',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'conversation_id',
            value: conversationId,
          ),
          callback: (payload) {
            _mergeMessage(payload.newRecord);
            _reconcileDebounce?.cancel();
            _reconcileDebounce = Timer(
              const Duration(milliseconds: 300),
              () => loadMessages(silent: true),
            );
          },
        )
        .subscribe((status, error) {
      // A fresh snapshot closes the gap after Realtime reconnects.
      if (status == RealtimeSubscribeStatus.subscribed) {
        loadMessages(silent: true);
      }
    });
  }

  void _mergeMessage(Map<String, dynamic> row) {
    final id = row['id']?.toString();
    if (id == null || id.isEmpty) return;
    _messagesById[id] = {...?_messagesById[id], ...row};
    _publishMessages();
  }

  void _publishMessages() {
    final updated = _messagesById.values.toList()
      ..sort((a, b) => (DateTime.tryParse(a['created_at']?.toString() ?? '') ??
              DateTime.fromMillisecondsSinceEpoch(0))
          .compareTo(DateTime.tryParse(b['created_at']?.toString() ?? '') ??
              DateTime.fromMillisecondsSinceEpoch(0)));
    if (!mounted) return;
    setState(() {
      messages = updated;
      loading = false;
    });
  }

  Future<void> loadMessages({bool silent = false}) async {
    if (_loadingMessages) {
      _reloadAfterFetch = true;
      return;
    }
    _loadingMessages = true;
    try {
      final result = await supabase
          .from('messages')
          .select()
          .eq('conversation_id', conversationId)
          .order('created_at');

      if (!mounted) return;

      for (final row in List<Map<String, dynamic>>.from(result)) {
        final id = row['id']?.toString();
        if (id != null) _messagesById[id] = {...?_messagesById[id], ...row};
      }
      _publishMessages();
    } catch (e) {
      if (!mounted) return;

      if (!silent) {
        setState(() => loading = false);
        showNotice(context, errorText(e));
      }
    } finally {
      _loadingMessages = false;
      if (_reloadAfterFetch && mounted) {
        _reloadAfterFetch = false;
        scheduleMicrotask(() => loadMessages(silent: true));
      }
    }
  }

  Future<void> sendMessage() async {
    final content = controller.text.trim();

    if (content.isEmpty || sending) return;

    final user = supabase.auth.currentUser!;

    setState(() => sending = true);

    try {
      await supabase.from('messages').insert({
        'conversation_id': conversationId,
        'sender_id': user.id,
        'content': content,
      });

      controller.clear();
      await loadMessages(silent: true);
    } catch (e) {
      if (mounted) showNotice(context, errorText(e));
    } finally {
      if (mounted) setState(() => sending = false);
    }
  }

  @override
  void dispose() {
    _reconcileDebounce?.cancel();
    final channel = _channel;
    if (channel != null) unawaited(supabase.removeChannel(channel));
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final currentId = supabase.auth.currentUser!.id;

    return Scaffold(
      appBar: AppBar(
        title: ProfileBuilder(
          userId: widget.otherProfile['id']?.toString() ?? '',
          initial: widget.otherProfile,
          builder: (context, profile) => Row(
            children: [
              UserAvatar(
                url: avatarUrl(profile),
                fallback: displayName(profile),
                size: 36,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  displayName(profile),
                  style: const TextStyle(fontSize: 16),
                ),
              ),
            ],
          ),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: loading
                ? const Center(child: CircularProgressIndicator())
                : ListView.builder(
                    reverse: true,
                    padding: const EdgeInsets.all(12),
                    itemCount: messages.length,
                    itemBuilder: (context, index) {
                      final message =
                          messages[messages.length - 1 - index];

                      final mine = message['sender_id'] == currentId;

                      return Align(
                        alignment: mine
                            ? Alignment.centerRight
                            : Alignment.centerLeft,
                        child: Container(
                          constraints: BoxConstraints(
                            maxWidth:
                                MediaQuery.of(context).size.width * .75,
                          ),
                          margin: const EdgeInsets.symmetric(vertical: 4),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: mine
                                ? const Color(0xFFE4F1FF)
                                : const Color(0xFFF1F1F1),
                            borderRadius: BorderRadius.circular(15),
                          ),
                          child: Text(message['content'].toString()),
                        ),
                      );
                    },
                  ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: controller,
                      minLines: 1,
                      maxLines: 4,
                      decoration: InputDecoration(
                        hintText: context.helinkText('write_message'),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(25),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: sending ? null : sendMessage,
                    icon: const Icon(Icons.send, color: blue),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// NOTIFICATIONS
// ============================================================

class NotificationsPage extends StatefulWidget {
  const NotificationsPage({super.key});

  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  List<Map<String, dynamic>> notifications = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    loadNotifications();
  }

  Future<void> loadNotifications() async {
    try {
      final user = supabase.auth.currentUser!;

      final result = await supabase
          .from('notifications')
          .select()
          .eq('recipient_id', user.id)
          .order('created_at', ascending: false);

      final list = List<Map<String, dynamic>>.from(result);

      await ProfileStore.instance.prefetch(list.map((n) => n['actor_id']));

      if (!mounted) return;

      setState(() {
        notifications = list;
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() => loading = false);
      showNotice(context, errorText(e));
    }
  }

  Future<void> markAsRead(Map<String, dynamic> notification) async {
    if (notification['read_at'] != null) return;

    try {
      final now = DateTime.now().toUtc().toIso8601String();

      await supabase
          .from('notifications')
          .update({'read_at': now})
          .eq('id', notification['id'])
          .eq('recipient_id', supabase.auth.currentUser!.id);

      await loadNotifications();
    } catch (e) {
      if (mounted) showNotice(context, errorText(e));
    }
  }

  String notificationText(Map<String, dynamic> notification) {
    switch (notification['type']) {
      case 'like':
        return context.helinkText('notification_like');
      case 'comment':
        return context.helinkText('notification_comment');
      default:
        return context.helinkText('notification_generic');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(context.helinkText('notifications'))),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : notifications.isEmpty
              ? EmptyPanel(
                  icon: Icons.notifications_none,
                  title: context.helinkText('no_notifications'),
                  message: context.helinkText('empty_notifications'),
                )
              : RefreshIndicator(
                  onRefresh: loadNotifications,
                  child: ListView(
                    children: notifications.map((notification) {
                      final unread = notification['read_at'] == null;

                      return ProfileBuilder(
                        userId: notification['actor_id']?.toString() ?? '',
                        builder: (context, profile) => ListTile(
                          tileColor: unread
                              ? const Color(0xFFF0F7FF)
                              : background,
                          leading: UserAvatar(
                            url: avatarUrl(profile),
                            fallback: displayName(profile),
                          ),
                          title: Text(
                            '${displayName(profile)} ${notificationText(notification)}',
                          ),
                          trailing: unread
                              ? const Icon(
                                  Icons.circle,
                                  color: blue,
                                  size: 10,
                                )
                              : null,
                          onTap: () => markAsRead(notification),
                        ),
                      );
                    }).toList(),
                  ),
                ),
    );
  }
}

// ============================================================
// ÉCRAN VIDE
// ============================================================

class EmptyPanel extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;

  const EmptyPanel({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(35),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 55, color: grey),
          const SizedBox(height: 15),
          Text(
            title,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 18,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: grey),
          ),
        ],
      ),
    );
  }
}
