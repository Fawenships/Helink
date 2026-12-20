import 'dart:async';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'supabase_config.dart';

// ==========================================
// HELINK — IDENTITÉ VISUELLE
// ==========================================

const Color black = Color(0xFF262626);
const Color grey = Color(0xFF8E8E8E);
const Color border = Color(0xFFDBDBDB);
const Color blue = Color(0xFF0095F6);
const Color red = Color(0xFFFF3040);
const Color background = Colors.white;

const List<Color> instagramGradient = [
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
    );

    runApp(const HelinkApp());
  } catch (e) {
    runApp(MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text('Erreur de connexion : $e'),
          ),
        ),
      ),
    ));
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
        scaffoldBackgroundColor: background,
        colorScheme: ColorScheme.fromSeed(
          seedColor: blue,
          primary: blue,
          surface: background,
        ),
        fontFamily: 'Roboto',
        dividerColor: border,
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
  bool hidden = true;

  @override
  void dispose() {
    email.dispose();
    password.dispose();
    name.dispose();
    super.dispose();
  }

  void showMessage(String text) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text)),
    );
  }

  Future<void> submit() async {
    final mail = email.text.trim();
    final pass = password.text.trim();

    if (mail.isEmpty || pass.length < 6) {
      showMessage('Vérifie ton adresse e-mail et ton mot de passe.');
      return;
    }

    if (registering && name.text.trim().isEmpty) {
      showMessage('Entre ton nom complet.');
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
          showMessage(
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
      showMessage('Erreur : $e');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(25),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 380),
            child: Column(
              children: [
                const SizedBox(height: 45),

                const Icon(
                  Icons.camera_alt_outlined,
                  size: 55,
                  color: black,
                ),

                const SizedBox(height: 12),

                const Text(
                  'HELINK',
                  style: TextStyle(
                    fontSize: 38,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 2,
                  ),
                ),

                const SizedBox(height: 8),

                const Text(
                  'One Community. Generations Connected.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: grey),
                ),

                const SizedBox(height: 40),

                if (registering) ...[
                  authField(
                    name,
                    'Nom complet',
                    Icons.person_outline,
                  ),
                  const SizedBox(height: 12),
                ],

                authField(
                  email,
                  'Adresse e-mail',
                  Icons.email_outlined,
                ),

                const SizedBox(height: 12),

                TextField(
                  controller: password,
                  obscureText: hidden,
                  decoration: InputDecoration(
                    hintText: 'Mot de passe',
                    prefixIcon: const Icon(Icons.lock_outline),
                    suffixIcon: IconButton(
                      onPressed: () {
                        setState(() => hidden = !hidden);
                      },
                      icon: Icon(
                        hidden
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(9),
                    ),
                  ),
                ),

                const SizedBox(height: 20),

                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: FilledButton(
                    onPressed: loading ? null : submit,
                    style: FilledButton.styleFrom(
                      backgroundColor: blue,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(9),
                      ),
                    ),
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
                    setState(() => registering = !registering);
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

  Widget authField(
    TextEditingController controller,
    String hint,
    IconData icon,
  ) {
    return TextField(
      controller: controller,
      decoration: InputDecoration(
        hintText: hint,
        prefixIcon: Icon(icon),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(9),
        ),
      ),
    );
  }
}

// ==========================================
// NAVIGATION
// ==========================================

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int index = 0;
  int refreshVersion = 0;

  void refreshFeed() {
    setState(() => refreshVersion++);
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      FeedPage(
        key: ValueKey(refreshVersion),
      ),
      const ExplorePage(),
      CreatePostPage(onPublished: refreshFeed),
      const InboxPage(),
      const ProfilePage(),
    ];

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        title: const Text(
          'HELINK',
          style: TextStyle(
            fontSize: 27,
            fontWeight: FontWeight.w900,
            letterSpacing: 1,
            color: black,
          ),
        ),
        actions: [
          IconButton(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const NotificationsPage(),
                ),
              );
            },
            icon: const Icon(
              Icons.favorite_border,
              color: black,
              size: 27,
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),

      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 650),
          child: IndexedStack(
            index: index,
            children: pages,
          ),
        ),
      ),

      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(
            top: BorderSide(color: border),
          ),
        ),
        child: NavigationBar(
          height: 62,
          backgroundColor: Colors.white,
          indicatorColor: Colors.transparent,
          selectedIndex: index,
          onDestinationSelected: (value) {
            setState(() => index = value);
          },
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.home_outlined, color: black),
              selectedIcon: Icon(Icons.home, color: black),
              label: 'Accueil',
            ),
            NavigationDestination(
              icon: Icon(Icons.search, color: black),
              selectedIcon: Icon(Icons.search, color: blue),
              label: 'Recherche',
            ),
            NavigationDestination(
              icon: Icon(Icons.add_box_outlined, color: black),
              selectedIcon: Icon(Icons.add_box, color: black),
              label: 'Publier',
            ),
            NavigationDestination(
              icon: Icon(Icons.chat_bubble_outline, color: black),
              selectedIcon: Icon(Icons.chat_bubble, color: black),
              label: 'Messages',
            ),
            NavigationDestination(
              icon: Icon(Icons.person_outline, color: black),
              selectedIcon: Icon(Icons.person, color: black),
              label: 'Profil',
            ),
          ],
        ),
      ),
    );
  }
}

// ==========================================
// STORIES VISUELLES
// ==========================================

class StoriesStrip extends StatelessWidget {
  const StoriesStrip({super.key});

  @override
  Widget build(BuildContext context) {
    const names = [
      'Votre story',
      'Campus',
      'Étudiants',
      'Projets',
      'Communauté',
    ];

    return SizedBox(
      height: 112,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 10,
        ),
        itemCount: names.length,
        itemBuilder: (context, index) {
          return SizedBox(
            width: 75,
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: index == 0
                        ? null
                        : const LinearGradient(
                            colors: instagramGradient,
                          ),
                    border: index == 0
                        ? Border.all(color: border)
                        : null,
                  ),
                  child: CircleAvatar(
                    radius: 28,
                    backgroundColor: Colors.white,
                    child: CircleAvatar(
                      radius: 25,
                      backgroundColor: const Color(0xFFF2F2F2),
                      child: Icon(
                        index == 0
                            ? Icons.add
                            : Icons.person_outline,
                        color: black,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  names[index],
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
// ACCUEIL
// ==========================================

class FeedPage extends StatefulWidget {
  const FeedPage({super.key});

  @override
  State<FeedPage> createState() => _FeedPageState();
}

class _FeedPageState extends State<FeedPage> {
  late Future<List<Map<String, dynamic>>> future;

  @override
  void initState() {
    super.initState();
    future = loadPosts();
  }

  Future<List<Map<String, dynamic>>> loadPosts() async {
    final response = await supabase
        .from('posts')
        .select('*, profiles(display_name, username, avatar_url)')
        .order('created_at', ascending: false)
        .limit(25);

    return List<Map<String, dynamic>>.from(response);
  }

  Future<void> reload() async {
    setState(() => future = loadPosts());
    await future;
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: reload,
      child: FutureBuilder<List<Map<String, dynamic>>>(
        future: future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: blue),
            );
          }

          if (snapshot.hasError) {
            return ListView(
              children: [
                const SizedBox(height: 100),
                const Icon(Icons.cloud_off, size: 45, color: grey),
                const Center(
                  child: Text('Impossible de charger le fil.'),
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

              const Divider(height: 1),

              if (posts.isEmpty)
                const EmptyPanel(
                  icon: Icons.camera_alt_outlined,
                  title: 'Bienvenue sur HELINK',
                  subtitle: 'Sois le premier à partager une publication.',
                ),

              ...posts.map(
                (post) => PostCard(
                  post: post,
                  onChanged: reload,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

// ==========================================
// PUBLICATION
// ==========================================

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
  bool loading = true;
  bool busy = false;
  int likesCount = 0;

  @override
  void initState() {
    super.initState();
    loadLikes();
  }

  Future<void> loadLikes() async {
    try {
      final user = supabase.auth.currentUser!;

      final response = await supabase
          .from('likes')
          .select('user_id')
          .eq('post_id', widget.post['id']);

      final rows = List<Map<String, dynamic>>.from(response);

      if (!mounted) return;

      setState(() {
        likesCount = rows.length;
        liked = rows.any((row) => row['user_id'] == user.id);
        loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => loading = false);
    }
  }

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

      if (!mounted) return;

      setState(() {
        liked = !liked;
        likesCount += liked ? 1 : -1;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur : $e')),
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = widget.post['profiles'] is Map
        ? Map<String, dynamic>.from(widget.post['profiles'])
        : <String, dynamic>{};

    final name = profile['display_name']?.toString().trim().isNotEmpty == true
        ? profile['display_name'].toString()
        : 'Membre HELINK';

    final avatar = profile['avatar_url']?.toString() ?? '';
    final content = widget.post['content']?.toString() ?? '';
    final image = widget.post['image_url']?.toString() ?? '';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(
          bottom: BorderSide(color: border),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ListTile(
            leading: UserAvatar(
              image: avatar,
              radius: 19,
            ),
            title: Text(
              name,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
            subtitle: Text(
              '@${profile['username'] ?? 'membre'}',
              style: const TextStyle(fontSize: 12, color: grey),
            ),
            trailing: const Icon(Icons.more_horiz),
          ),

          if (content.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 4, 14, 12),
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
              errorBuilder: (_, __, ___) => const SizedBox(
                height: 180,
                child: Center(child: Text('Image indisponible')),
              ),
            ),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 7),
            child: Row(
              children: [
                IconButton(
                  onPressed: busy ? null : toggleLike,
                  icon: Icon(
                    liked ? Icons.favorite : Icons.favorite_border,
                    color: liked ? red : black,
                    size: 27,
                  ),
                ),
                IconButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => CommentsPage(
                          postId: widget.post['id'].toString(),
                        ),
                      ),
                    );
                  },
                  icon: const Icon(
                    Icons.mode_comment_outlined,
                    size: 25,
                  ),
                ),
                IconButton(
                  onPressed: () {},
                  icon: const Icon(Icons.send_outlined, size: 25),
                ),
                const Spacer(),
                const Icon(Icons.bookmark_border, size: 25),
                const SizedBox(width: 10),
              ],
            ),
          ),

          Padding(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
            child: Text(
              loading
                  ? 'Chargement des J’aime...'
                  : '$likesCount J’aime',
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ==========================================
// COMMENTAIRES
// ==========================================

class CommentsPage extends StatefulWidget {
  final String postId;

  const CommentsPage({
    super.key,
    required this.postId,
  });

  @override
  State<CommentsPage> createState() => _CommentsPageState();
}

class _CommentsPageState extends State<CommentsPage> {
  final controller = TextEditingController();
  bool sending = false;

  Future<List<Map<String, dynamic>>> loadComments() async {
    final response = await supabase
        .from('comments')
        .select('*, profiles(display_name, username, avatar_url)')
        .eq('post_id', widget.postId)
        .order('created_at');

    return List<Map<String, dynamic>>.from(response);
  }

  late Future<List<Map<String, dynamic>>> future = loadComments();

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  Future<void> sendComment() async {
    final text = controller.text.trim();
    final user = supabase.auth.currentUser;

    if (text.isEmpty || user == null || sending) return;

    setState(() => sending = true);

    try {
      await supabase.from('comments').insert({
        'post_id': widget.postId,
        'user_id': user.id,
        'content': text,
      });

      controller.clear();

      if (mounted) {
        setState(() => future = loadComments());
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur : $e')),
        );
      }
    } finally {
      if (mounted) setState(() => sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Commentaires',
          style: TextStyle(color: black),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: FutureBuilder<List<Map<String, dynamic>>>(
              future: future,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(color: blue),
                  );
                }

                if (snapshot.hasError) {
                  return Center(
                    child: Text('Erreur : ${snapshot.error}'),
                  );
                }

                final comments = snapshot.data ?? [];

                if (comments.isEmpty) {
                  return const EmptyPanel(
                    icon: Icons.chat_bubble_outline,
                    title: 'Aucun commentaire',
                    subtitle: 'Commence la conversation.',
                  );
                }

                return ListView.builder(
                  itemCount: comments.length,
                  itemBuilder: (context, index) {
                    final item = comments[index];
                    final profile = item['profiles'] is Map
                        ? Map<String, dynamic>.from(item['profiles'])
                        : <String, dynamic>{};

                    return ListTile(
                      leading: UserAvatar(
                        image: profile['avatar_url']?.toString() ?? '',
                        radius: 19,
                      ),
                      title: Text(
                        profile['display_name']?.toString() ??
                            'Membre HELINK',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      subtitle: Text(
                        item['content']?.toString() ?? '',
                      ),
                      trailing: item['user_id'] ==
                              supabase.auth.currentUser?.id
                          ? IconButton(
                              icon: const Icon(
                                Icons.delete_outline,
                                color: grey,
                              ),
                              onPressed: () async {
                                await supabase
                                    .from('comments')
                                    .delete()
                                    .eq('id', item['id']);

                                if (mounted) {
                                  setState(() => future = loadComments());
                                }
                              },
                            )
                          : null,
                    );
                  },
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
                      decoration: InputDecoration(
                        hintText: 'Ajouter un commentaire...',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(25),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                        ),
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: sending ? null : sendComment,
                    icon: const Icon(
                      Icons.send,
                      color: blue,
                    ),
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

// ==========================================
// CRÉER UNE PUBLICATION
// ==========================================

class CreatePostPage extends StatefulWidget {
  final VoidCallback onPublished;

  const CreatePostPage({
    super.key,
    required this.onPublished,
  });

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
      widget.onPublished();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Publication partagée avec la communauté.'),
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
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = supabase.auth.currentUser;
    final name = user?.userMetadata?['display_name']?.toString() ??
        'Membre HELINK';

    return ListView(
      padding: const EdgeInsets.all(18),
      children: [
        const Text(
          'Créer une publication',
          style: TextStyle(
            fontSize: 23,
            fontWeight: FontWeight.bold,
          ),
        ),

        const SizedBox(height: 22),

        Row(
          children: [
            const UserAvatar(image: '', radius: 23),
            const SizedBox(width: 12),
            Text(
              name,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ],
        ),

        const SizedBox(height: 20),

        TextField(
          controller: controller,
          minLines: 7,
          maxLines: 12,
          decoration: InputDecoration(
            hintText: 'Que souhaites-tu partager avec la communauté ?',
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),

        const SizedBox(height: 18),

        SizedBox(
          height: 48,
          child: FilledButton(
            onPressed: loading ? null : publish,
            style: FilledButton.styleFrom(
              backgroundColor: blue,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(9),
              ),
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
// RECHERCHE
// ==========================================

class ExplorePage extends StatefulWidget {
  const ExplorePage({super.key});

  @override
  State<ExplorePage> createState() => _ExplorePageState();
}

class _ExplorePageState extends State<ExplorePage> {
  final controller = TextEditingController();
  Timer? debounce;

  List<Map<String, dynamic>> people = [];
  bool loading = true;
  String? error;

  @override
  void initState() {
    super.initState();
    search('');
  }

  Future<void> search(String value) async {
    try {
      var request = supabase
          .from('profiles')
          .select('id, display_name, username, bio, avatar_url');

      final query = value.trim();

      final response = query.isEmpty
          ? await request.limit(30)
          : await request
              .or(
                'display_name.ilike.%$query%,username.ilike.%$query%',
              )
              .limit(30);

      if (!mounted) return;

      setState(() {
        people = List<Map<String, dynamic>>.from(response);
        loading = false;
        error = null;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        loading = false;
        error = e.toString();
      });
    }
  }

  void onSearch(String value) {
    debounce?.cancel();

    setState(() => loading = true);

    debounce = Timer(
      const Duration(milliseconds: 400),
      () => search(value),
    );
  }

  @override
  void dispose() {
    debounce?.cancel();
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(15),
      children: [
        const Text(
          'Découvrir',
          style: TextStyle(
            fontSize: 23,
            fontWeight: FontWeight.bold,
          ),
        ),

        const SizedBox(height: 18),

        TextField(
          controller: controller,
          onChanged: onSearch,
          decoration: InputDecoration(
            hintText: 'Rechercher un membre...',
            prefixIcon: const Icon(Icons.search),
            filled: true,
            fillColor: const Color(0xFFF5F5F5),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
          ),
        ),

        const SizedBox(height: 15),

        if (loading)
          const Center(
            child: Padding(
              padding: EdgeInsets.all(25),
              child: CircularProgressIndicator(color: blue),
            ),
          ),

        if (error != null) Text('Erreur : $error'),

        if (!loading && people.isEmpty)
          const EmptyPanel(
            icon: Icons.person_search,
            title: 'Aucun membre trouvé',
            subtitle: 'Essaie un autre nom.',
          ),

        ...people.map((person) {
          return ListTile(
            contentPadding: const EdgeInsets.symmetric(vertical: 5),
            leading: UserAvatar(
              image: person['avatar_url']?.toString() ?? '',
              radius: 23,
            ),
            title: Text(
              person['display_name']?.toString() ?? 'Membre HELINK',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Text('@${person['username'] ?? 'membre'}'),
          );
        }),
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
      title: 'Messages',
      subtitle:
          'La messagerie privée sera disponible après la configuration de sa base de données.',
    );
  }
}

// ==========================================
// PROFIL
// ==========================================

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  late Future<Map<String, dynamic>> future;

  @override
  void initState() {
    super.initState();
    future = loadProfile();
  }

  Future<Map<String, dynamic>> loadProfile() async {
    final user = supabase.auth.currentUser!;

    final response = await supabase
        .from('profiles')
        .select()
        .eq('id', user.id)
        .single();

    return response;
  }

  Future<void> editProfile(Map<String, dynamic> profile) async {
    final name = TextEditingController(
      text: profile['display_name']?.toString() ?? '',
    );
    final username = TextEditingController(
      text: profile['username']?.toString() ?? '',
    );
    final bio = TextEditingController(
      text: profile['bio']?.toString() ?? '',
    );

    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Modifier mon profil'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: name,
                decoration: const InputDecoration(
                  labelText: 'Nom complet',
                ),
              ),
              TextField(
                controller: username,
                decoration: const InputDecoration(
                  labelText: 'Nom d’utilisateur',
                ),
              ),
              TextField(
                controller: bio,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Biographie',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Enregistrer'),
          ),
        ],
      ),
    );

    if (result == true) {
      try {
        await supabase.from('profiles').update({
          'display_name': name.text.trim(),
          'username': username.text.trim().isEmpty
              ? null
              : username.text.trim(),
          'bio': bio.text.trim(),
        }).eq('id', supabase.auth.currentUser!.id);

        if (mounted) {
          setState(() => future = loadProfile());
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Profil mis à jour.')),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Erreur : $e')),
          );
        }
      }
    }

    name.dispose();
    username.dispose();
    bio.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, dynamic>>(
      future: future,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(color: blue),
          );
        }

        if (snapshot.hasError || !snapshot.hasData) {
          return const Center(
            child: Text('Impossible de charger ton profil.'),
          );
        }

        final profile = snapshot.data!;
        final name = profile['display_name']?.toString() ?? 'Membre HELINK';
        final username = profile['username']?.toString() ?? 'membre';
        final bio = profile['bio']?.toString() ?? '';
        final avatar = profile['avatar_url']?.toString() ?? '';

        return ListView(
          padding: const EdgeInsets.all(18),
          children: [
            Row(
              children: [
                UserAvatar(image: avatar, radius: 43),
                const SizedBox(width: 30),
                const Expanded(
                  child: Text(
                    'Bienvenue dans ta communauté',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 18),

            Text(
              name,
              style: const TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.bold,
              ),
            ),

            Text(
              '@$username',
              style: const TextStyle(color: grey),
            ),

            if (bio.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(bio),
            ],

            const SizedBox(height: 18),

            OutlinedButton(
              onPressed: () => editProfile(profile),
              child: const Text('Modifier le profil'),
            ),

            const Divider(height: 35),

            const Center(
              child: Text(
                'MES PUBLICATIONS',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1,
                ),
              ),
            ),

            const SizedBox(height: 25),

            ListTile(
              leading: const Icon(Icons.settings_outlined),
              title: const Text('Paramètres'),
              onTap: () {},
            ),

            ListTile(
              leading: const Icon(Icons.logout, color: red),
              title: const Text('Se déconnecter'),
              onTap: () async {
                await supabase.auth.signOut();
              },
            ),
          ],
        );
      },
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
        title: 'Notifications',
        subtitle: 'Les notifications seront disponibles prochainement.',
      ),
    );
  }
}

// ==========================================
// AVATAR
// ==========================================

class UserAvatar extends StatelessWidget {
  final String image;
  final double radius;

  const UserAvatar({
    super.key,
    required this.image,
    this.radius = 25,
  });

  @override
  Widget build(BuildContext context) {
    return CircleAvatar(
      radius: radius,
      backgroundColor: const Color(0xFFF0F0F0),
      backgroundImage: image.isNotEmpty ? NetworkImage(image) : null,
      child: image.isEmpty
          ? Icon(
              Icons.person,
              size: radius,
              color: grey,
            )
          : null,
    );
  }
}

// ==========================================
// ÉCRAN VIDE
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
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(25),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48, color: grey),
            const SizedBox(height: 15),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: grey,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
