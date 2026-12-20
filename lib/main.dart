import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'supabase_config.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: supabaseUrl,
    publishableKey: supabasePublishableKey,
  );

  runApp(const HelinkApp());
}

final supabase = Supabase.instance.client;

const Color primaryColor = Color(0xFF24113F);
const Color secondaryColor = Color(0xFF4B2481);
const Color backgroundColor = Color(0xFFF7F7FA);

// APPLICATION

class HelinkApp extends StatelessWidget {
  const HelinkApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'HELINK',
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: backgroundColor,
        colorScheme: ColorScheme.fromSeed(
          seedColor: secondaryColor,
        ),
        fontFamily: 'Roboto',
      ),
      home: const AuthGate(),
    );
  }
}

// AUTHENTIFICATION

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<AuthState>(
      stream: supabase.auth.onAuthStateChange,
      builder: (context, snapshot) {
        if (supabase.auth.currentSession != null) {
          return const HomeScreen();
        }

        return const LoginPage();
      },
    );
  }
}

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final emailController = TextEditingController();
  final passwordController = TextEditingController();

  bool isLoading = false;
  bool isRegister = false;

  void showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> authenticate() async {
    final email = emailController.text.trim();
    final password = passwordController.text.trim();

    if (email.isEmpty || password.isEmpty) {
      showMessage('Veuillez remplir tous les champs.');
      return;
    }

    if (password.length < 6) {
      showMessage('Le mot de passe doit contenir au moins 6 caractères.');
      return;
    }

    setState(() => isLoading = true);

    try {
      if (isRegister) {
        await supabase.auth.signUp(
          email: email,
          password: password,
        );

        showMessage(
          'Inscription envoyée. Vérifiez votre adresse e-mail si nécessaire.',
        );
      } else {
        await supabase.auth.signInWithPassword(
          email: email,
          password: password,
        );
      }
    } on AuthException catch (e) {
      showMessage(e.message);
    } catch (e) {
      showMessage('Une erreur est survenue.');
    } finally {
      if (mounted) {
        setState(() => isLoading = false);
      }
    }
  }

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(25),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(
              children: [
                const Icon(
                  Icons.hub,
                  color: secondaryColor,
                  size: 65,
                ),
                const SizedBox(height: 15),
                const Text(
                  'HELINK',
                  style: TextStyle(
                    color: primaryColor,
                    fontSize: 34,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 3,
                  ),
                ),
                const Text(
                  'One Community. Generations Connected.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.black54),
                ),
                const SizedBox(height: 40),
                Text(
                  isRegister ? 'Créer un compte' : 'Bienvenue',
                  style: const TextStyle(
                    color: primaryColor,
                    fontSize: 25,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 25),
                TextField(
                  controller: emailController,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'Adresse e-mail',
                    prefixIcon: Icon(Icons.email_outlined),
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 15),
                TextField(
                  controller: passwordController,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Mot de passe',
                    prefixIcon: Icon(Icons.lock_outline),
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 22),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: FilledButton(
                    onPressed: isLoading ? null : authenticate,
                    style: FilledButton.styleFrom(
                      backgroundColor: secondaryColor,
                    ),
                    child: isLoading
                        ? const CircularProgressIndicator(
                            color: Colors.white,
                          )
                        : Text(
                            isRegister
                                ? 'Créer mon compte'
                                : 'Se connecter',
                          ),
                  ),
                ),
                TextButton(
                  onPressed: () {
                    setState(() => isRegister = !isRegister);
                  },
                  child: Text(
                    isRegister
                        ? 'Déjà inscrit ? Se connecter'
                        : 'Créer un nouveau compte',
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

// NAVIGATION PRINCIPALE

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int selectedIndex = 0;
  int postsRefreshVersion = 0;

  final titles = [
    'HELINK',
    'Découvrir',
    'Publier',
    'Messages',
    'Mon profil',
  ];

  @override
  Widget build(BuildContext context) {
    final pages = [
      AccueilPage(
        key: ValueKey(postsRefreshVersion),
      ),
      const DecouvrirPage(),
      PublierPage(
        onPublished: () {
          setState(() {
            postsRefreshVersion++;
            selectedIndex = 0;
          });
        },
      ),
      const MessagesPage(),
      const ProfilPage(),
    ];

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        title: Text(
          titles[selectedIndex],
          style: const TextStyle(
            color: primaryColor,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          IconButton(
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Les notifications arrivent bientôt.'),
                ),
              );
            },
            icon: const Icon(
              Icons.notifications_none,
              color: primaryColor,
            ),
          ),
        ],
      ),
      body: IndexedStack(
        index: selectedIndex,
        children: pages,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: selectedIndex,
        onDestinationSelected: (index) {
          setState(() => selectedIndex = index);
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            label: 'Accueil',
          ),
          NavigationDestination(
            icon: Icon(Icons.search),
            label: 'Découvrir',
          ),
          NavigationDestination(
            icon: Icon(Icons.add_circle_outline),
            label: 'Publier',
          ),
          NavigationDestination(
            icon: Icon(Icons.chat_bubble_outline),
            label: 'Messages',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            label: 'Profil',
          ),
        ],
      ),
    );
  }
}

// ACCUEIL

class AccueilPage extends StatelessWidget {
  const AccueilPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(18),
      children: [
        const Text(
          'Bienvenue sur HELINK',
          style: TextStyle(
            fontSize: 25,
            fontWeight: FontWeight.bold,
            color: primaryColor,
          ),
        ),
        const SizedBox(height: 8),
        const Text('One Community. Generations Connected.'),
        const SizedBox(height: 22),
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [primaryColor, secondaryColor],
            ),
            borderRadius: BorderRadius.circular(20),
          ),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'ENSEMBLE, PLUS LOIN.',
                style: TextStyle(color: Colors.white70),
              ),
              SizedBox(height: 15),
              Text(
                'Votre communauté,\nà portée de main.',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 27,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 25),
        const Text(
          'Actualités de la communauté',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: primaryColor,
          ),
        ),
        const SizedBox(height: 15),
        const PublicationsList(),
      ],
    );
  }
}

// PUBLICATIONS

class PublicationsList extends StatefulWidget {
  const PublicationsList({super.key});

  @override
  State<PublicationsList> createState() => _PublicationsListState();
}

class _PublicationsListState extends State<PublicationsList> {
  late Future<List<Map<String, dynamic>>> future;

  @override
  void initState() {
    super.initState();
    future = loadPosts();
  }

  Future<List<Map<String, dynamic>>> loadPosts() async {
    final result = await supabase
        .from('posts')
        .select()
        .order('created_at', ascending: false);

    return List<Map<String, dynamic>>.from(result);
  }

  Future<void> refreshPosts() async {
    setState(() {
      future = loadPosts();
    });
    await future;
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: future,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(),
          );
        }

        if (snapshot.hasError) {
          return const Text(
            'Impossible de charger les publications.',
          );
        }

        final posts = snapshot.data ?? [];

        if (posts.isEmpty) {
          return const Card(
            child: Padding(
              padding: EdgeInsets.all(22),
              child: Text(
                'Aucune publication pour le moment.',
                textAlign: TextAlign.center,
              ),
            ),
          );
        }

        return Column(
          children: posts.map((post) {
            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              child: ListTile(
                leading: const CircleAvatar(
                  child: Icon(Icons.person),
                ),
                title: Text(
                  post['content']?.toString() ?? '',
                ),
                subtitle: Text(
                  post['created_at']?.toString() ?? '',
                ),
              ),
            );
          }).toList(),
        );
      },
    );
  }
}

// DECOUVRIR

class DecouvrirPage extends StatefulWidget {
  const DecouvrirPage({super.key});

  @override
  State<DecouvrirPage> createState() => _DecouvrirPageState();
}

class _DecouvrirPageState extends State<DecouvrirPage> {
  final controller = TextEditingController();

  List<Map<String, dynamic>> members = [];
  bool loading = false;

  Future<void> searchMembers(String value) async {
    if (value.trim().isEmpty) {
      setState(() => members = []);
      return;
    }

    setState(() => loading = true);

    try {
      final result = await supabase
          .from('profiles')
          .select('id, username, display_name, bio')
          .ilike('display_name', '%${value.trim()}%')
          .limit(20);

      if (mounted) {
        setState(() {
          members = List<Map<String, dynamic>>.from(result);
        });
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Erreur pendant la recherche.'),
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
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(18),
      children: [
        const Text(
          'Découvrir les membres',
          style: TextStyle(
            fontSize: 23,
            fontWeight: FontWeight.bold,
            color: primaryColor,
          ),
        ),
        const SizedBox(height: 18),
        TextField(
          controller: controller,
          onChanged: searchMembers,
          decoration: const InputDecoration(
            hintText: 'Rechercher un membre...',
            prefixIcon: Icon(Icons.search),
            filled: true,
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 20),
        if (loading)
          const Center(
            child: CircularProgressIndicator(),
          ),
        ...members.map(
          (member) => Card(
            child: ListTile(
              leading: const CircleAvatar(
                child: Icon(Icons.person),
              ),
              title: Text(
                member['display_name']?.toString() ??
                    member['username']?.toString() ??
                    'Membre HELINK',
              ),
              subtitle: Text(
                member['bio']?.toString() ?? '',
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// PUBLIER

class PublierPage extends StatefulWidget {
  final VoidCallback onPublished;

  const PublierPage({
    super.key,
    required this.onPublished,
  });

  @override
  State<PublierPage> createState() => _PublierPageState();
}

class _PublierPageState extends State<PublierPage> {
  final controller = TextEditingController();
  bool loading = false;

  Future<void> publish() async {
    final content = controller.text.trim();
    final user = supabase.auth.currentUser;

    if (content.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Écrivez une publication.'),
        ),
      );
      return;
    }

    if (user == null) return;

    setState(() => loading = true);

    try {
      await supabase.from('posts').insert({
        'user_id': user.id,
        'content': content,
      });

      controller.clear();

      if (!mounted) return;

      widget.onPublished();

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Publication envoyée avec succès.'),
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Impossible de publier. Vérifiez les permissions.',
            ),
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
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(18),
      children: [
        const Text(
          'Partager avec la communauté',
          style: TextStyle(
            color: primaryColor,
            fontSize: 23,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 20),
        TextField(
          controller: controller,
          maxLines: 7,
          decoration: const InputDecoration(
            hintText: 'Que souhaitez-vous partager ?',
            filled: true,
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 18),
        FilledButton(
          onPressed: loading ? null : publish,
          style: FilledButton.styleFrom(
            backgroundColor: secondaryColor,
          ),
          child: loading
              ? const CircularProgressIndicator(
                  color: Colors.white,
                )
              : const Text('Publier'),
        ),
      ],
    );
  }
}

// MESSAGES

class MessagesPage extends StatelessWidget {
  const MessagesPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(25),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.chat_bubble_outline,
              size: 55,
              color: secondaryColor,
            ),
            SizedBox(height: 15),
            Text(
              'Messagerie HELINK',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: primaryColor,
              ),
            ),
            SizedBox(height: 8),
            Text(
              'La messagerie privée sera ajoutée dans la prochaine étape.',
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

// PROFIL

class ProfilPage extends StatelessWidget {
  const ProfilPage({super.key});

  Future<Map<String, dynamic>?> loadProfile() async {
    final user = supabase.auth.currentUser;

    if (user == null) return null;

    final result = await supabase
        .from('profiles')
        .select()
        .eq('id', user.id)
        .maybeSingle();

    return result;
  }

  Future<void> logout(BuildContext context) async {
    await supabase.auth.signOut();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, dynamic>?>(
      future: loadProfile(),
      builder: (context, snapshot) {
        final profile = snapshot.data;

        return ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const CircleAvatar(
              radius: 45,
              child: Icon(
                Icons.person,
                size: 50,
              ),
            ),
            const SizedBox(height: 15),
            Center(
              child: Text(
                profile?['display_name']?.toString() ??
                    supabase.auth.currentUser?.email ??
                    'Mon profil',
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: primaryColor,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Center(
              child: Text(
                profile?['bio']?.toString() ?? '',
              ),
            ),
            const SizedBox(height: 30),
            Card(
              child: ListTile(
                leading: const Icon(Icons.email_outlined),
                title: Text(
                  supabase.auth.currentUser?.email ?? '',
                ),
              ),
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: () => logout(context),
              icon: const Icon(Icons.logout),
              label: const Text('Se déconnecter'),
              style: FilledButton.styleFrom(
                backgroundColor: secondaryColor,
              ),
            ),
          ],
        );
      },
    );
  }
}