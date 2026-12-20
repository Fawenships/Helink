import 'dart:async';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'supabase_config.dart';

// ==========================================
// COULEURS HELINK — STYLE INSTAGRAM
// ==========================================

const Color helinkBlack = Color(0xFF262626);
const Color helinkGrey = Color(0xFF8E8E8E);
const Color helinkBorder = Color(0xFFDBDBDB);
const Color helinkBlue = Color(0xFF0095F6);
const Color helinkRed = Color(0xFFFF3040);
const Color helinkWhite = Colors.white;
const Color helinkBackground = Colors.white;

const List<Color> storyGradient = [
  Color(0xFFFFD600),
  Color(0xFFFF7A00),
  Color(0xFFFF0069),
  Color(0xFFD300C5),
  Color(0xFF7638FA),
];

SupabaseClient get supabase => Supabase.instance.client;

// ==========================================
// INITIALISATION
// ==========================================

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await Supabase.initialize(
      url: supabaseUrl,
      publishableKey: supabasePublishableKey,
    ).timeout(const Duration(seconds: 15));

    runApp(const HelinkApp());
  } catch (e) {
    runApp(StartupErrorApp(error: e.toString()));
  }
}

class StartupErrorApp extends StatelessWidget {
  final String error;

  const StartupErrorApp({super.key, required this.error});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              'HELINK ne peut pas démarrer.\n\n$error',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ),
    );
  }
}

// ==========================================
// APPLICATION
// ==========================================

class HelinkApp extends StatelessWidget {
  const HelinkApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'HELINK',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: helinkWhite,
        colorScheme: ColorScheme.fromSeed(
          seedColor: helinkBlue,
          primary: helinkBlue,
          surface: helinkWhite,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: helinkWhite,
          foregroundColor: helinkBlack,
          elevation: 0,
          surfaceTintColor: helinkWhite,
        ),
        dividerColor: helinkBorder,
        textTheme: const TextTheme(
          bodyMedium: TextStyle(color: helinkBlack),
        ),
      ),
      home: const AuthGate(),
    );
  }
}

// ==========================================
// AUTHENTIFICATION
// ==========================================

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<AuthState>(
      stream: supabase.auth.onAuthStateChange,
      builder: (context, snapshot) {
        if (supabase.auth.currentUser == null) {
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

  bool registering = false;
  bool loading = false;
  bool hidePassword = true;

  @override
  void dispose() {
    email.dispose();
    password.dispose();
    name.dispose();
    super.dispose();
  }

  void message(String text) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text)),
    );
  }

  Future<void> submit() async {
    final mail = email.text.trim();
    final pass = password.text;

    if (mail.isEmpty ||
        pass.length < 6 ||
        (registering && name.text.trim().isEmpty)) {
      message('Vérifie les informations saisies.');
      return;
    }

    setState(() => loading = true);

    try {
      if (registering) {
        final result = await supabase.auth.signUp(
          email: mail,
          password: pass,
          data: {
            'display_name': name.text.trim(),
          },
        );

        if (result.session == null && mounted) {
          message(
            'Compte créé. Vérifie ton e-mail pour confirmer ton inscription.',
          );
        }
      } else {
        await supabase.auth.signInWithPassword(
          email: mail,
          password: pass,
        );
      }
    } catch (e) {
      message('Erreur : $e');
    } finally {
      if (mounted) {
        setState(() => loading = false);
      }
    }
  }

  InputDecoration decoration(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, color: helinkGrey),
      filled: true,
      fillColor: const Color(0xFFFAFAFA),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: helinkBorder),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: helinkBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: helinkBlue),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: helinkWhite,
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 390),
            child: Column(
              children: [
                const SizedBox(height: 35),

                const Text(
                  'HELINK',
                  style: TextStyle(
                    fontSize: 42,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 2,
                    color: helinkBlack,
                  ),
                ),

                const SizedBox(height: 10),

                const Text(
                  'One Community. Generations Connected.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: helinkGrey),
                ),

                const SizedBox(height: 42),

                if (registering) ...[
                  TextField(
                    controller: name,
                    decoration: decoration(
                      'Nom complet',
                      Icons.person_outline,
                    ),
                  ),
                  const SizedBox(height: 12),
                ],

                TextField(
                  controller: email,
                  keyboardType: TextInputType.emailAddress,
                  decoration: decoration(
                    'Adresse e-mail',
                    Icons.email_outlined,
                  ),
                ),

                const SizedBox(height: 12),

                TextField(
                  controller: password,
                  obscureText: hidePassword,
                  decoration: decoration(
                    'Mot de passe',
                    Icons.lock_outline,
                  ).copyWith(
                    suffixIcon: IconButton(
                      onPressed: () {
                        setState(() {
                          hidePassword = !hidePassword;
                        });
                      },
                      icon: Icon(
                        hidePassword
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                        color: helinkGrey,
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 20),

                SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: helinkBlue,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    onPressed: loading ? null : submit,
                    child: loading
                        ? const CircularProgressIndicator(
                            color: Colors.white,
                          )
                        : Text(
                            registering
                                ? 'Créer mon compte'
                                : 'Se connecter',
                          ),
                  ),
                ),

                const SizedBox(height: 15),

                TextButton(
                  onPressed: () {
                    setState(() {
                      registering = !registering;
                    });
                  },
                  child: Text(
                    registering
                        ? 'J’ai déjà un compte'
                        : 'Créer un compte',
                    style: const TextStyle(color: helinkBlue),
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

// ==========================================
// NAVIGATION PRINCIPALE
// ==========================================

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int index = 0;

  final feedKey = GlobalKey<FeedPageState>();

  @override
  Widget build(BuildContext context) {
    final pages = [
      FeedPage(key: feedKey),
      const ExplorePage(),
      const CreatePostPage(),
      const InboxPage(),
      const ProfilePage(),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'HELINK',
          style: TextStyle(
            fontSize: 25,
            fontWeight: FontWeight.w900,
            letterSpacing: 1,
            color: helinkBlack,
          ),
        ),
        actions: [
          IconButton(
            onPressed: () {
              feedKey.currentState?.reload();
            },
            icon: const Icon(Icons.refresh),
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
          const SizedBox(width: 8),
        ],
      ),

      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: IndexedStack(
            index: index,
            children: pages,
          ),
        ),
      ),

      bottomNavigationBar: NavigationBar(
        height: 65,
        backgroundColor: helinkWhite,
        indicatorColor: Colors.transparent,
        selectedIndex: index,
        onDestinationSelected: (value) {
          setState(() => index = value);
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Accueil',
          ),
          NavigationDestination(
            icon: Icon(Icons.search),
            selectedIcon: Icon(Icons.search),
            label: 'Découvrir',
          ),
          NavigationDestination(
            icon: Icon(Icons.add_box_outlined),
            selectedIcon: Icon(Icons.add_box),
            label: 'Publier',
          ),
          NavigationDestination(
            icon: Icon(Icons.chat_bubble_outline),
            selectedIcon: Icon(Icons.chat_bubble),
            label: 'Messages',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profil',
          ),
        ],
      ),
    );
  }
}

// ==========================================
// STORIES
// ==========================================

class StoriesStrip extends StatelessWidget {
  const StoriesStrip({super.key});

  @override
  Widget build(BuildContext context) {
    const labels = [
      'Votre story',
      'Étudiants',
      'Alumni',
      'Campus',
      'Projets',
    ];

    return Container(
      height: 112,
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: const BoxDecoration(
        color: helinkWhite,
        border: Border(
          bottom: BorderSide(color: helinkBorder),
        ),
      ),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        itemCount: labels.length,
        separatorBuilder: (_, __) => const SizedBox(width: 16),
        itemBuilder: (context, i) {
          return SizedBox(
            width: 65,
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: i == 0
                        ? null
                        : const LinearGradient(
                            colors: storyGradient,
                          ),
                    border: i == 0
                        ? Border.all(color: helinkBorder)
                        : null,
                  ),
                  child: CircleAvatar(
                    radius: 27,
                    backgroundColor: Colors.white,
                    child: CircleAvatar(
                      radius: 24,
                      backgroundColor: const Color(0xFFF2F2F2),
                      child: Icon(
                        i == 0
                            ? Icons.add
                            : Icons.person_outline,
                        color: helinkBlack,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  labels[i],
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 11),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

// ==========================================
// FIL D'ACTUALITÉ
// ==========================================

class FeedPage extends StatefulWidget {
  const FeedPage({super.key});

  @override
  FeedPageState createState() => FeedPageState();
}

class FeedPageState extends State<FeedPage> {
  late Future<List<Map<String, dynamic>>> future;

  @override
  void initState() {
    super.initState();
    future = loadPosts();
  }

  Future<List<Map<String, dynamic>>> loadPosts() async {
    return await supabase
        .from('posts')
        .select()
        .order('created_at', ascending: false)
        .limit(15)
        .timeout(const Duration(seconds: 15));
  }

  void reload() {
    setState(() {
      future = loadPosts();
    });
  }

  Future<void> refresh() async {
    reload();
    await future;
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: refresh,
      child: FutureBuilder<List<Map<String, dynamic>>>(
        future: future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const ListView(
              children: [
                SizedBox(height: 180),
                Center(
                  child: CircularProgressIndicator(
                    color: helinkBlue,
                  ),
                ),
              ],
            );
          }

          if (snapshot.hasError) {
            return ListView(
              children: [
                const SizedBox(height: 100),
                const Icon(
                  Icons.cloud_off_outlined,
                  size: 45,
                  color: helinkGrey,
                ),
                const Center(
                  child: Text('Impossible de charger les publications.'),
                ),
                Center(
                  child: TextButton(
                    onPressed: reload,
                    child: const Text('Réessayer'),
                  ),
                ),
              ],
            );
          }

          final posts = snapshot.data ?? [];

          return ListView(
            children: [
              const StoriesStrip(),

              const Padding(
                padding: EdgeInsets.fromLTRB(14, 16, 14, 5),
                child: Text(
                  'Fil d’actualité',
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),

              if (posts.isEmpty)
                const EmptyPanel(
                  icon: Icons.photo_camera_outlined,
                  title: 'Aucune publication',
                  subtitle: 'Partage la première publication de HELINK.',
                )
              else
                ...posts.map((post) => PostCard(post: post)),
            ],
          );
        },
      ),
    );
  }
}

// ==========================================
// PUBLICATIONS
// ==========================================

class PostCard extends StatefulWidget {
  final Map<String, dynamic> post;

  const PostCard({
    super.key,
    required this.post,
  });

  @override
  State<PostCard> createState() => _PostCardState();
}

class _PostCardState extends State<PostCard> {
  bool liked = false;
  bool busy = false;

  Future<void> toggleLike() async {
    final user = supabase.auth.currentUser;

    if (user == null || busy) return;

    setState(() => busy = true);

    try {
      if (liked) {
        await supabase.from('likes').delete().match({
          'user_id': user.id,
          'post_id': widget.post['id'],
        });
      } else {
        await supabase.from('likes').insert({
          'user_id': user.id,
          'post_id': widget.post['id'],
        });
      }

      if (mounted) {
        setState(() => liked = !liked);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Impossible : $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final content = widget.post['content']?.toString() ?? '';
    final image = widget.post['image_url']?.toString() ?? '';

    final user = supabase.auth.currentUser;

    final display =
        user?.userMetadata?['display_name']?.toString() ??
            'Membre HELINK';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: const BoxDecoration(
        color: helinkWhite,
        border: Border(
          bottom: BorderSide(color: helinkBorder),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                const CircleAvatar(
                  radius: 18,
                  backgroundColor: Color(0xFFF2F2F2),
                  child: Icon(
                    Icons.person,
                    color: helinkBlack,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    display,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const Icon(Icons.more_horiz),
              ],
            ),
          ),

          if (content.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 5, 14, 12),
              child: Text(
                content,
                style: const TextStyle(fontSize: 15),
              ),
            ),

          if (image.isNotEmpty)
            Image.network(
              image,
              width: double.infinity,
              fit: BoxFit.cover,
              loadingBuilder: (context, child, progress) {
                if (progress == null) return child;

                return const SizedBox(
                  height: 220,
                  child: Center(
                    child: CircularProgressIndicator(),
                  ),
                );
              },
              errorBuilder: (_, __, ___) {
                return const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('Image non disponible'),
                );
              },
            ),

          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 8,
              vertical: 5,
            ),
            child: Row(
              children: [
                IconButton(
                  onPressed: busy ? null : toggleLike,
                  icon: Icon(
                    liked
                        ? Icons.favorite
                        : Icons.favorite_border,
                    color: liked ? helinkRed : helinkBlack,
                    size: 27,
                  ),
                ),
                IconButton(
                  onPressed: () {},
                  icon: const Icon(
                    Icons.mode_comment_outlined,
                    size: 25,
                  ),
                ),
                IconButton(
                  onPressed: () {},
                  icon: const Icon(Icons.send_outlined),
                ),
                const Spacer(),
                IconButton(
                  onPressed: () {},
                  icon: const Icon(Icons.bookmark_border),
                ),
              ],
            ),
          ),

          const Padding(
            padding: EdgeInsets.fromLTRB(14, 0, 14, 12),
            child: Text(
              'J’aime  •  Commenter',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ==========================================
// CRÉER UNE PUBLICATION
// ==========================================

class CreatePostPage extends StatefulWidget {
  const CreatePostPage({super.key});

  @override
  State<CreatePostPage> createState() => _CreatePostPageState();
}

class _CreatePostPageState extends State<CreatePostPage> {
  final controller = TextEditingController();

  bool loading = false;

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  Future<void> publish() async {
    final text = controller.text.trim();
    final user = supabase.auth.currentUser;

    if (text.isEmpty || user == null) return;

    setState(() => loading = true);

    try {
      await supabase.from('posts').insert({
        'user_id': user.id,
        'content': text,
      });

      controller.clear();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Publication partagée.'),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur : $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => loading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text(
          'Nouvelle publication',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
          ),
        ),

        const SizedBox(height: 20),

        TextField(
          controller: controller,
          minLines: 6,
          maxLines: 10,
          decoration: InputDecoration(
            hintText: 'Que souhaites-tu partager ?',
            filled: true,
            fillColor: const Color(0xFFFAFAFA),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: helinkBorder),
            ),
          ),
        ),

        const SizedBox(height: 18),

        SizedBox(
          height: 46,
          child: FilledButton(
            onPressed: loading ? null : publish,
            style: FilledButton.styleFrom(
              backgroundColor: helinkBlue,
            ),
            child: Text(
              loading ? 'Publication...' : 'Partager',
            ),
          ),
        ),
      ],
    );
  }
}

// ==========================================
// DÉCOUVRIR
// ==========================================

class ExplorePage extends StatefulWidget {
  const ExplorePage({super.key});

  @override
  State<ExplorePage> createState() => _ExplorePageState();
}

class _ExplorePageState extends State<ExplorePage> {
  final search = TextEditingController();

  Timer? debounce;

  late Future<List<Map<String, dynamic>>> results;

  @override
  void initState() {
    super.initState();

    results = loadProfiles('');
  }

  Future<List<Map<String, dynamic>>> loadProfiles(String query) async {
    final request = supabase
        .from('profiles')
        .select('id, display_name, username, bio');

    if (query.isEmpty) {
      return await request.limit(30);
    }

    return await request
        .or('display_name.ilike.%$query%,username.ilike.%$query%')
        .limit(30);
  }

  void find(String value) {
    debounce?.cancel();

    debounce = Timer(const Duration(milliseconds: 400), () {
      if (!mounted) return;

      setState(() {
        results = loadProfiles(value.trim());
      });
    });
  }

  @override
  void dispose() {
    debounce?.cancel();
    search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text(
          'Découvrir',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
          ),
        ),

        const SizedBox(height: 15),

        TextField(
          controller: search,
          onChanged: find,
          decoration: InputDecoration(
            hintText: 'Rechercher un membre...',
            prefixIcon: const Icon(Icons.search),
            filled: true,
            fillColor: const Color(0xFFFAFAFA),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: helinkBorder),
            ),
          ),
        ),

        const SizedBox(height: 15),

        FutureBuilder<List<Map<String, dynamic>>>(
          future: results,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(
                child: Padding(
                  padding: EdgeInsets.all(25),
                  child: CircularProgressIndicator(),
                ),
              );
            }

            if (snapshot.hasError) {
              return Text('Erreur : ${snapshot.error}');
            }

            final people = snapshot.data ?? [];

            if (people.isEmpty) {
              return const EmptyPanel(
                icon: Icons.person_search,
                title: 'Aucun membre trouvé',
                subtitle: 'Essaie un autre nom.',
              );
            }

            return Column(
              children: people.map((person) {
                return ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: Color(0xFFF2F2F2),
                    child: Icon(
                      Icons.person,
                      color: helinkBlack,
                    ),
                  ),
                  title: Text(
                    person['display_name']?.toString() ??
                        'Membre HELINK',
                  ),
                  subtitle: Text(
                    '@${person['username'] ?? 'membre'}',
                  ),
                );
              }).toList(),
            );
          },
        ),
      ],
    );
  }
}

// ==========================================
// MESSAGES
// ==========================================

class InboxPage extends StatelessWidget {
  const InboxPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const EmptyPanel(
      icon: Icons.chat_bubble_outline,
      title: 'Tes conversations',
      subtitle:
          'La messagerie privée sera disponible après la configuration de ses tables Supabase.',
    );
  }
}

// ==========================================
// PROFIL
// ==========================================

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    final user = supabase.auth.currentUser;

    final name =
        user?.userMetadata?['display_name']?.toString() ??
            'Membre HELINK';

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const SizedBox(height: 15),

        Center(
          child: CircleAvatar(
            radius: 48,
            backgroundColor: const Color(0xFFF2F2F2),
            child: const Icon(
              Icons.person,
              size: 55,
              color: helinkGrey,
            ),
          ),
        ),

        const SizedBox(height: 15),

        Center(
          child: Text(
            name,
            style: const TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),

        const SizedBox(height: 5),

        Center(
          child: Text(
            user?.email ?? '',
            style: const TextStyle(color: helinkGrey),
          ),
        ),

        const SizedBox(height: 25),

        const Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            _ProfileStat(value: '—', label: 'Publications'),
            _ProfileStat(value: '—', label: 'Abonnés'),
            _ProfileStat(value: '—', label: 'Abonnements'),
          ],
        ),

        const SizedBox(height: 25),

        const Divider(),

        ListTile(
          leading: const Icon(Icons.settings_outlined),
          title: const Text('Paramètres'),
          onTap: () {},
        ),

        const Divider(),

        ListTile(
          leading: const Icon(
            Icons.logout,
            color: helinkRed,
          ),
          title: const Text('Se déconnecter'),
          onTap: () async {
            await supabase.auth.signOut();
          },
        ),
      ],
    );
  }
}

class _ProfileStat extends StatelessWidget {
  final String value;
  final String label;

  const _ProfileStat({
    required this.value,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          label,
          style: const TextStyle(
            color: helinkGrey,
            fontSize: 12,
          ),
        ),
      ],
    );
  }
}

// ==========================================
// NOTIFICATIONS
// ==========================================

class NotificationsPage extends StatelessWidget {
  const NotificationsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
      ),
      body: const EmptyPanel(
        icon: Icons.notifications_none,
        title: 'Aucune notification',
        subtitle: 'Tes notifications apparaîtront ici.',
      ),
    );
  }
}

// ==========================================
// COMPOSANT VIDE
// ==========================================

class EmptyPanel extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const EmptyPanel({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(14),
      padding: const EdgeInsets.all(25),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 45,
            color: helinkGrey,
          ),
          const SizedBox(height: 12),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 7),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: helinkGrey,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}
