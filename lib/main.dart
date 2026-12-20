import 'package:flutter/material.dart';

const Color helinkPurple = Color(0xFF24113F);
const Color helinkSecondary = Color(0xFF4B2481);
const Color helinkBackground = Color(0xFFF8F8FA);

void main() {
  runApp(const HelinkApp());
}

class HelinkApp extends StatelessWidget {
  const HelinkApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'HELINK',
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: Colors.white,
        colorScheme: ColorScheme.fromSeed(
          seedColor: helinkPurple,
          primary: helinkPurple,
        ),
      ),
      home: const HomeScreen(),
    );
  }
}

class HelinkPost {
  final String author;
  final String description;
  int likes;
  bool liked;
  final String image;

  HelinkPost({
    required this.author,
    required this.description,
    this.likes = 0,
    this.liked = false,
    this.image = '',
  });
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int selectedIndex = 0;

  final List<HelinkPost> posts = [
    HelinkPost(
      author: 'Communauté HELINK',
      description:
          'Bienvenue sur HELINK ! Un espace pour apprendre, partager et construire ensemble.',
      likes: 128,
      image:
          'https://images.unsplash.com/photo-1523580494863-6f3031224c94?w=900',
    ),
    HelinkPost(
      author: 'Vie universitaire',
      description:
          'Chaque rencontre est une occasion de découvrir de nouvelles perspectives.',
      likes: 76,
      image:
          'https://images.unsplash.com/photo-1523050854058-8df90110c9f1?w=900',
    ),
  ];

  void addPost(String description) {
    setState(() {
      posts.insert(
        0,
        HelinkPost(
          author: 'Mon profil',
          description: description,
        ),
      );
      selectedIndex = 0;
    });
  }

  void toggleLike(HelinkPost post) {
    setState(() {
      post.liked = !post.liked;
      post.likes += post.liked ? 1 : -1;
    });
  }

  void openPage(Widget page) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => page),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      FeedPage(posts: posts, onLike: toggleLike),
      const DiscoverPage(),
      PublishPage(onPublish: addPost),
      const MessagesPage(),
      const ProfilePage(),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'HELINK',
          style: TextStyle(
            color: helinkPurple,
            fontWeight: FontWeight.bold,
            letterSpacing: 1.5,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Messages',
            onPressed: () => setState(() => selectedIndex = 3),
            icon: const Icon(Icons.send_outlined),
          ),
          IconButton(
            tooltip: 'Notifications',
            onPressed: () => openPage(const NotificationsPage()),
            icon: const Icon(Icons.notifications_none),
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
            selectedIcon: Icon(Icons.home),
            label: 'Accueil',
          ),
          NavigationDestination(
            icon: Icon(Icons.search),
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

// ACCUEIL

class FeedPage extends StatelessWidget {
  final List<HelinkPost> posts;
  final Function(HelinkPost) onLike;

  const FeedPage({
    super.key,
    required this.posts,
    required this.onLike,
  });

  @override
  Widget build(BuildContext context) {
    return ListView(
      children: [
        const StoriesSection(),
        const Divider(),
        ...posts.map(
          (post) => PostCard(
            post: post,
            onLike: () => onLike(post),
          ),
        ),
      ],
    );
  }
}

// STORIES

class StoriesSection extends StatelessWidget {
  const StoriesSection({super.key});

  @override
  Widget build(BuildContext context) {
    final members = [
      'Votre story',
      'Marie',
      'David',
      'Sarah',
      'Samuel',
    ];

    return SizedBox(
      height: 115,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: members.length,
        padding: const EdgeInsets.all(12),
        itemBuilder: (context, index) {
          return GestureDetector(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => SimplePage(title: members[index]),
                ),
              );
            },
            child: SizedBox(
              width: 76,
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 30,
                    backgroundColor: helinkPurple,
                    child: Icon(
                      index == 0 ? Icons.add : Icons.person,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    members[index],
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

// PUBLICATIONS

class PostCard extends StatelessWidget {
  final HelinkPost post;
  final VoidCallback onLike;

  const PostCard({
    super.key,
    required this.post,
    required this.onLike,
  });

  void openComments(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CommentsPage(author: post.author),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ListTile(
          leading: const CircleAvatar(
            backgroundColor: helinkPurple,
            child: Icon(Icons.person, color: Colors.white),
          ),
          title: Text(
            post.author,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          subtitle: const Text('Communauté HELINK'),
          trailing: IconButton(
            onPressed: () {
              showModalBottomSheet(
                context: context,
                builder: (_) => SafeArea(
                  child: ListTile(
                    leading: const Icon(Icons.report_outlined),
                    title: const Text('Signaler la publication'),
                    onTap: () {
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Signalement non disponible pour le moment.'),
                        ),
                      );
                    },
                  ),
                ),
              );
            },
            icon: const Icon(Icons.more_horiz),
          ),
        ),
        if (post.image.isNotEmpty)
          Image.network(
            post.image,
            width: double.infinity,
            height: 250,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => Container(
              height: 180,
              color: helinkBackground,
              child: const Icon(Icons.image_not_supported),
            ),
          ),
        Row(
          children: [
            IconButton(
              onPressed: onLike,
              icon: Icon(
                post.liked ? Icons.favorite : Icons.favorite_border,
                color: post.liked ? Colors.red : helinkPurple,
              ),
            ),
            IconButton(
              onPressed: () => openComments(context),
              icon: const Icon(Icons.chat_bubble_outline),
            ),
            IconButton(
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Partage non disponible pour le moment.'),
                  ),
                );
              },
              icon: const Icon(Icons.send_outlined),
            ),
            const Spacer(),
            IconButton(
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Publication enregistrée localement.')),
                );
              },
              icon: const Icon(Icons.bookmark_border),
            ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text(
            '${post.likes} J’aime',
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: Text('${post.author} ${post.description}'),
        ),
        const Divider(),
      ],
    );
  }
}

// DECOUVRIR

class DiscoverPage extends StatelessWidget {
  const DiscoverPage({super.key});

  @override
  Widget build(BuildContext context) {
    final categories = [
      ['Étudiants', 'Rencontrez de nouveaux étudiants.', Icons.school],
      ['Alumni', 'Retrouvez les anciens étudiants.', Icons.groups],
      ['Mentorat', 'Échangez avec des mentors.', Icons.workspace_premium],
      ['Opportunités', 'Découvrez des stages et des offres.', Icons.work],
    ];

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        TextField(
          decoration: InputDecoration(
            hintText: 'Rechercher des membres...',
            prefixIcon: const Icon(Icons.search),
            filled: true,
            fillColor: helinkBackground,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide.none,
            ),
          ),
        ),
        const SizedBox(height: 25),
        const Text(
          'Découvrir HELINK',
          style: TextStyle(fontSize: 23, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 20),
        ...categories.map(
          (category) => Card(
            elevation: 0,
            color: helinkBackground,
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: helinkPurple,
                child: Icon(category[2] as IconData, color: Colors.white),
              ),
              title: Text(category[0] as String),
              subtitle: Text(category[1] as String),
              trailing: const Icon(Icons.arrow_forward_ios, size: 16),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => SimplePage(title: category[0] as String),
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

// PUBLICATION

class PublishPage extends StatefulWidget {
  final Function(String) onPublish;

  const PublishPage({super.key, required this.onPublish});

  @override
  State<PublishPage> createState() => _PublishPageState();
}

class _PublishPageState extends State<PublishPage> {
  final controller = TextEditingController();

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  void publish() {
    final text = controller.text.trim();

    if (text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Écris quelque chose avant de publier.'),
        ),
      );
      return;
    }

    widget.onPublish(text);
    controller.clear();

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Publication ajoutée au fil.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Créer une publication',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 25),
          const Row(
            children: [
              CircleAvatar(
                backgroundColor: helinkPurple,
                child: Icon(Icons.person, color: Colors.white),
              ),
              SizedBox(width: 12),
              Text('Mon profil'),
            ],
          ),
          const SizedBox(height: 20),
          TextField(
            controller: controller,
            maxLines: 7,
            decoration: InputDecoration(
              hintText: 'Que souhaitez-vous partager avec HELINK ?',
              filled: true,
              fillColor: helinkBackground,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(15),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const Spacer(),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton(
              onPressed: publish,
              style: ElevatedButton.styleFrom(
                backgroundColor: helinkPurple,
                foregroundColor: Colors.white,
              ),
              child: const Text('Publier'),
            ),
          ),
        ],
      ),
    );
  }
}

// MESSAGES

class MessagesPage extends StatelessWidget {
  const MessagesPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        TextField(
          decoration: InputDecoration(
            hintText: 'Rechercher une conversation...',
            prefixIcon: const Icon(Icons.search),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
        ),
        const SizedBox(height: 30),
        const Center(
          child: Column(
            children: [
              Icon(
                Icons.chat_bubble_outline,
                size: 65,
                color: helinkSecondary,
              ),
              SizedBox(height: 15),
              Text(
                'Vos messages',
                style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 8),
              Text('Vos conversations apparaîtront ici.'),
            ],
          ),
        ),
      ],
    );
  }
}

// PROFIL

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    final options = [
      ['Modifier le profil', Icons.edit],
      ['Formation', Icons.school],
      ['Paramètres', Icons.settings],
      ['Confidentialité', Icons.lock],
      ['Aide et assistance', Icons.help],
    ];

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Row(
          children: [
            CircleAvatar(
              radius: 42,
              backgroundColor: helinkPurple,
              child: Icon(Icons.person, size: 45, color: Colors.white),
            ),
            SizedBox(width: 25),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Mon profil',
                  style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold),
                ),
                Text('Membre HELINK'),
              ],
            ),
          ],
        ),
        const SizedBox(height: 25),
        const Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            ProfileStat(number: '0', label: 'Publications'),
            ProfileStat(number: '0', label: 'Abonnés'),
            ProfileStat(number: '0', label: 'Abonnements'),
          ],
        ),
        const SizedBox(height: 25),
        const Text('Bienvenue sur mon profil HELINK.'),
        const SizedBox(height: 20),
        ...options.map(
          (option) => ListTile(
            leading: Icon(option[1] as IconData, color: helinkPurple),
            title: Text(option[0] as String),
            trailing: const Icon(Icons.arrow_forward_ios, size: 15),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => SimplePage(title: option[0] as String),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class ProfileStat extends StatelessWidget {
  final String number;
  final String label;

  const ProfileStat({
    super.key,
    required this.number,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          number,
          style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
        ),
        Text(label, style: const TextStyle(color: Colors.grey)),
      ],
    );
  }
}

// COMMENTAIRES

class CommentsPage extends StatefulWidget {
  final String author;

  const CommentsPage({super.key, required this.author});

  @override
  State<CommentsPage> createState() => _CommentsPageState();
}

class _CommentsPageState extends State<CommentsPage> {
  final controller = TextEditingController();
  final comments = <String>[];

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Commentaires')),
      body: Column(
        children: [
          Expanded(
            child: comments.isEmpty
                ? const Center(child: Text('Aucun commentaire pour le moment.'))
                : ListView(
                    children: comments
                        .map((comment) => ListTile(
                              leading: const CircleAvatar(
                                child: Icon(Icons.person),
                              ),
                              title: const Text('Mon profil'),
                              subtitle: Text(comment),
                            ))
                        .toList(),
                  ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: controller,
                    decoration: const InputDecoration(
                      hintText: 'Écrire un commentaire...',
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () {
                    final text = controller.text.trim();
                    if (text.isNotEmpty) {
                      setState(() {
                        comments.add(text);
                        controller.clear();
                      });
                    }
                  },
                  icon: const Icon(Icons.send, color: helinkPurple),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// NOTIFICATIONS

class NotificationsPage extends StatelessWidget {
  const NotificationsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Notifications')),
      body: const Center(
        child: Text('Vous n’avez pas encore de notifications.'),
      ),
    );
  }
}

// PAGE GENERIQUE

class SimplePage extends StatelessWidget {
  final String title;

  const SimplePage({super.key, required this.title});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Center(
        child: Text(
          title,
          style: const TextStyle(
            fontSize: 23,
            fontWeight: FontWeight.bold,
            color: helinkPurple,
          ),
        ),
      ),
    );
  }
}
