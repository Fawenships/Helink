import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'supabase_config.dart';

const Color helinkPurple = Color(0xFF24113F);
const Color helinkViolet = Color(0xFF4B2481);
const Color helinkBlue = Color(0xFF2F80ED);
const Color helinkBg = Color(0xFFF6F5F8);

SupabaseClient get supabase => Supabase.instance.client;

Future<void> main() async {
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
    return MaterialApp(
      title: 'HELINK',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: helinkBg,
        colorScheme: ColorScheme.fromSeed(
          seedColor: helinkPurple,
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
        return supabase.auth.currentUser == null
            ? const AuthPage()
            : const MainShell();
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
      message('Vérifie les champs. Le mot de passe doit contenir 6 caractères minimum.');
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
      message('Connexion impossible : $e');
    } finally {
      if (mounted) {
        setState(() => loading = false);
      }
    }
  }

  InputDecoration fieldDecoration(
    String label,
    IconData icon,
  ) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, color: helinkViolet),
      filled: true,
      fillColor: helinkBg,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 430),
            child: Column(
              children: [
                Container(
                  width: 78,
                  height: 78,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [
                        helinkPurple,
                        helinkViolet,
                        helinkBlue,
                      ],
                    ),
                    borderRadius: BorderRadius.circular(25),
                  ),
                  child: const Icon(
                    Icons.hub_rounded,
                    color: Colors.white,
                    size: 42,
                  ),
                ),
                const SizedBox(height: 18),
                const Text(
                  'HELINK',
                  style: TextStyle(
                    color: helinkPurple,
                    fontSize: 32,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 2.5,
                  ),
                ),
                const Text(
                  'One Community. Generations Connected.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.black54),
                ),
                const SizedBox(height: 38),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    registering ? 'Créer un compte' : 'Bienvenue',
                    style: const TextStyle(
                      fontSize: 25,
                      fontWeight: FontWeight.bold,
                      color: helinkPurple,
                    ),
                  ),
                ),
                const SizedBox(height: 22),

                if (registering) ...[
                  TextField(
                    controller: name,
                    decoration: fieldDecoration(
                      'Nom complet',
                      Icons.person_outline,
                    ),
                  ),
                  const SizedBox(height: 14),
                ],

                TextField(
                  controller: email,
                  keyboardType: TextInputType.emailAddress,
                  decoration: fieldDecoration(
                    'Adresse e-mail',
                    Icons.email_outlined,
                  ),
                ),

                const SizedBox(height: 14),

                TextField(
                  controller: password,
                  obscureText: hidePassword,
                  decoration: fieldDecoration(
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
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 22),

                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: helinkPurple,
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
    final pages = <Widget>[
      FeedPage(key: feedKey),
      const ExplorePage(),
      const CreatePostPage(),
      const InboxPage(),
      const ProfilePage(),
    ];

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        elevation: 0,
        titleSpacing: 20,
        title: const Text(
          'HELINK',
          style: TextStyle(
            color: helinkPurple,
            fontWeight: FontWeight.w900,
            letterSpacing: 2.2,
            fontSize: 23,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Actualiser',
            onPressed: () => feedKey.currentState?.reload(),
            icon: const Icon(
              Icons.refresh_rounded,
              color: helinkPurple,
            ),
          ),
          IconButton(
            tooltip: 'Notifications',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const NotificationsPage(),
                ),
              );
            },
            icon: const Icon(
              Icons.favorite_border_rounded,
              color: helinkPurple,
            ),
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
        height: 68,
        backgroundColor: Colors.white,
        indicatorColor: const Color(0xFFECE5F5),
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
            icon: Icon(Icons.search_rounded),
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
// FIL D'ACTUALITÉ
// ==========================================

class FeedPage extends StatefulWidget {
  const FeedPage({super.key});

  @override
  State<FeedPage> createState() => FeedPageState();
}

class FeedPageState extends State<FeedPage> {
  late Future<List<Map<String, dynamic>>> future;

  @override
  void initState() {
    super.initState();
    future = loadPosts();
  }

  Future<List<Map<String, dynamic>>> loadPosts() {
    return supabase
        .from('posts')
        .select()
        .order('created_at', ascending: false);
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
            return const Center(
              child: CircularProgressIndicator(
                color: helinkPurple,
              ),
            );
          }

          if (snapshot.hasError) {
            return ListView(
              children: [
                const SizedBox(height: 90),
                const Icon(
                  Icons.cloud_off_outlined,
                  size: 48,
                  color: Colors.grey,
                ),
                const Center(
                  child: Text(
                    'Impossible de charger le fil d’actualité.',
                  ),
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
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 24),
            children: [
              const StoriesStrip(),
              const SizedBox(height: 18),

              Row(
                children: [
                  const Text(
                    'Fil d’actualité',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: helinkPurple,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '${posts.length} publication(s)',
                    style: const TextStyle(
                      color: Colors.black45,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 12),

              if (posts.isEmpty)
                const EmptyPanel(
                  icon: Icons.forum_outlined,
                  title: 'La communauté commence ici',
                  subtitle:
                      'Aucune publication pour le moment. Partage la première avec les membres HELINK.',
                )
              else
                ...posts.map(
                  (post) => PostCard(post: post),
                ),
            ],
          );
        },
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
    final labels = [
      'Votre story',
      'Étudiants',
      'Alumni',
      'Campus',
      'Projets',
    ];

    final colors = [
      helinkPurple,
      helinkViolet,
      helinkBlue,
      const Color(0xFF6B7280),
      const Color(0xFF9A6BC4),
    ];

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: SizedBox(
        height: 92,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          itemCount: labels.length,
          separatorBuilder: (_, __) => const SizedBox(width: 17),
          itemBuilder: (context, i) {
            return SizedBox(
              width: 62,
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: colors[i],
                        width: 2,
                      ),
                    ),
                    child: CircleAvatar(
                      radius: 25,
                      backgroundColor: colors[i].withValues(alpha: 0.12),
                      child: Icon(
                        i == 0
                            ? Icons.add
                            : Icons.person_outline,
                        color: colors[i],
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    labels[i],
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            );
          },
        ),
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
          SnackBar(
            content: Text('Action J’aime impossible : $e'),
          ),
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
      margin: const EdgeInsets.only(top: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
            child: Row(
              children: [
                const CircleAvatar(
                  backgroundColor: helinkPurple,
                  child: Icon(
                    Icons.person,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        display,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const Text(
                        'Communauté HELINK',
                        style: TextStyle(
                          fontSize: 11,
                          color: Colors.black45,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.more_horiz,
                  color: Colors.black54,
                ),
              ],
            ),
          ),

          if (content.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 15,
                vertical: 8,
              ),
              child: Text(
                content,
                style: const TextStyle(
                  fontSize: 15,
                  height: 1.4,
                ),
              ),
            ),

          if (image.isNotEmpty)
            Image.network(
              image,
              width: double.infinity,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) {
                return const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('Image non disponible'),
                );
              },
            ),

          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
            child: Row(
              children: [
                IconButton(
                  onPressed: busy ? null : toggleLike,
                  icon: Icon(
                    liked
                        ? Icons.favorite
                        : Icons.favorite_border,
                    color: liked ? Colors.red : helinkPurple,
                  ),
                ),
                const Text('J’aime'),
                const SizedBox(width: 18),
                const Icon(
                  Icons.mode_comment_outlined,
                  color: helinkPurple,
                  size: 21,
                ),
                const SizedBox(width: 7),
                const Text('Commenter'),
                const Spacer(),
                const Icon(
                  Icons.bookmark_border,
                  color: helinkPurple,
                ),
              ],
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

    if (text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Écris un message avant de publier.'),
        ),
      );
      return;
    }

    if (user == null) return;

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
            content: Text(
              'Publication partagée avec la communauté.',
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Publication impossible : $e'),
          ),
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
          'Créer une publication',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            color: helinkPurple,
          ),
        ),
        const SizedBox(height: 5),
        const Text(
          'Partage une idée, une expérience ou une actualité avec la communauté.',
        ),
        const SizedBox(height: 20),

        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  const CircleAvatar(
                    backgroundColor: helinkPurple,
                    child: Icon(
                      Icons.person,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    supabase.auth.currentUser
                            ?.userMetadata?['display_name']
                            ?.toString() ??
                        'Votre profil',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              TextField(
                controller: controller,
                minLines: 6,
                maxLines: 10,
                decoration: InputDecoration(
                  hintText: 'Que souhaites-tu partager ?',
                  filled: true,
                  fillColor: helinkBg,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),

              const SizedBox(height: 16),

              SizedBox(
                width: double.infinity,
                height: 48,
                child: FilledButton.icon(
                  onPressed: loading ? null : publish,
                  style: FilledButton.styleFrom(
                    backgroundColor: helinkPurple,
                  ),
                  icon: const Icon(Icons.send_rounded),
                  label: Text(
                    loading ? 'Publication...' : 'Partager',
                  ),
                ),
              ),
            ],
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

  late Future<List<Map<String, dynamic>>> results;

  @override
  void initState() {
    super.initState();

    results = supabase
        .from('profiles')
        .select('id, display_name, username, bio')
        .limit(30);
  }

  void find(String value) {
    final q = value.trim();

    if (q.isEmpty) {
      setState(() {
        results = supabase
            .from('profiles')
            .select('id, display_name, username, bio')
            .limit(30);
      });
      return;
    }

    setState(() {
      results = supabase
          .from('profiles')
          .select('id, display_name, username, bio')
          .or(
            'display_name.ilike.%$q%,username.ilike.%$q%',
          )
          .limit(30);
    });
  }

  @override
  void dispose() {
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
            fontWeight: FontWeight.w800,
            color: helinkPurple,
          ),
        ),

        const SizedBox(height: 5),

        const Text(
          'Retrouve les membres de ta communauté.',
        ),

        const SizedBox(height: 16),

        TextField(
          controller: search,
          onChanged: find,
          decoration: InputDecoration(
            hintText: 'Rechercher un membre...',
            prefixIcon: const Icon(
              Icons.search,
              color: helinkViolet,
            ),
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide.none,
            ),
          ),
        ),

        const SizedBox(height: 14),

        FutureBuilder<List<Map<String, dynamic>>>(
          future: results,
          builder: (context, snapshot) {
            if (snapshot.connectionState ==
                ConnectionState.waiting) {
              return const Center(
                child: Padding(
                  padding: EdgeInsets.all(30),
                  child: CircularProgressIndicator(),
                ),
              );
            }

            if (snapshot.hasError) {
              return Text(
                'Recherche indisponible : ${snapshot.error}',
              );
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
                return Container(
                  margin: const EdgeInsets.only(bottom: 9),
                  padding: const EdgeInsets.all(13),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: Row(
                    children: [
                      const CircleAvatar(
                        backgroundColor: Color(0xFFECE5F5),
                        child: Icon(
                          Icons.person,
                          color: helinkPurple,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment:
                              CrossAxisAlignment.start,
                          children: [
                            Text(
                              person['display_name']?.toString() ??
                                  'Membre HELINK',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              '@${person['username'] ?? 'membre'}',
                              style: const TextStyle(
                                color: Colors.black45,
                                fontSize: 12,
                              ),
                            ),
                            if ((person['bio'] ?? '')
                                .toString()
                                .isNotEmpty)
                              Text(
                                person['bio'].toString(),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                          ],
                        ),
                      ),
                    ],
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
    return const Padding(
      padding: EdgeInsets.all(24),
      child: EmptyPanel(
        icon: Icons.forum_outlined,
        title: 'Tes conversations',
        subtitle:
            'La messagerie privée sera activée après la mise en place de ses tables et autorisations Supabase.',
      ),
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
      padding: const EdgeInsets.all(18),
      children: [
        Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [
                helinkPurple,
                helinkViolet,
              ],
            ),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            children: [
              const CircleAvatar(
                radius: 42,
                backgroundColor: Colors.white24,
                child: Icon(
                  Icons.person,
                  size: 46,
                  color: Colors.white,
                ),
              ),

              const SizedBox(height: 12),

              Text(
                name,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 21,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 5),

              Text(
                user?.email ?? '',
                style: const TextStyle(
                  color: Colors.white70,
                ),
              ),

              const SizedBox(height: 18),

              const Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _ProfileStat(
                    value: '—',
                    label: 'Publications',
                  ),
                  _ProfileStat(
                    value: '—',
                    label: 'Abonnés',
                  ),
                  _ProfileStat(
                    value: '—',
                    label: 'Abonnements',
                  ),
                ],
              ),
            ],
          ),
        ),

        const SizedBox(height: 16),

        ListTile(
          tileColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          leading: const Icon(
            Icons.settings_outlined,
            color: helinkPurple,
          ),
          title: const Text('Paramètres du compte'),
          subtitle: const Text('Gérer ta session HELINK'),
        ),

        const SizedBox(height: 10),

        ListTile(
          tileColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          leading: const Icon(
            Icons.logout,
            color: Colors.red,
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
            color: Colors.white,
            fontSize: 19,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          label,
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 11,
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
        subtitle:
            'Les notifications apparaîtront ici lorsqu’elles seront configurées.',
      ),
    );
  }
}

// ==========================================
// PANNEAU VIDE RÉUTILISABLE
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
      margin: const EdgeInsets.only(top: 14),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 42,
            color: helinkViolet,
          ),
          const SizedBox(height: 12),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.bold,
              color: helinkPurple,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.black54,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}
