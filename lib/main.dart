```dart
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
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.white,
          foregroundColor: helinkPurple,
          elevation: 0,
        ),
      ),
      home: const HomeScreen(),
    );
  }
}

class HelinkPost {
  final String author;
  final String description;
  final String image;
  final String avatar;
  int likes;
  bool liked;

  HelinkPost({
    required this.author,
    required this.description,
    required this.image,
    required this.avatar,
    this.likes = 0,
    this.liked = false,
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
      image:
          'https://images.unsplash.com/photo-1523580494863-6f3031224c94?w=900',
      avatar:
          'https://images.unsplash.com/photo-1521737711867-e3b97375f902?w=200',
      likes: 128,
    ),
    HelinkPost(
      author: 'Vie universitaire',
      description:
          'Chaque rencontre est une occasion de découvrir de nouvelles perspectives.',
      image:
          'https://images.unsplash.com/photo-1523050854058-8df90110c9f1?w=900',
      avatar:
          'https://images.unsplash.com/photo-1524504388940-b1c1722653e1?w=200',
      likes: 76,
    ),
  ];

  void addPost(String description) {
    setState(() {
      posts.insert(
        0,
        HelinkPost(
          author: 'Mon profil',
          description: description,
          image: '',
          avatar: '',
          likes: 0,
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
            fontSize: 25,
            fontWeight: FontWeight.bold,
            letterSpacing: 1.5,
            color: helinkPurple,
          ),
        ),
        actions: [
          IconButton(
            onPressed: () {
              setState(() => selectedIndex = 3);
            },
            icon: const Icon(Icons.send_outlined),
          ),
          IconButton(
            onPressed: () {},
            icon: const Icon(Icons.notifications_none),
          ),
          const SizedBox(width: 5),
        ],
      ),
      body: IndexedStack(
        index: selectedIndex,
        children: pages,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: selectedIndex,
        backgroundColor: Colors.white,
        indicatorColor: helinkPurple.withValues(alpha: 0.10),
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
      padding: const EdgeInsets.only(bottom: 20),
      children: [
        const StoriesSection(),
        const Divider(height: 1),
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

  final List<Map<String, String>> members = const [
    {
      'name': 'Votre story',
      'image': '',
    },
    {
      'name': 'Marie',
      'image':
          'https://images.unsplash.com/photo-1534528741775-53994a69daeb?w=200',
    },
    {
      'name': 'David',
      'image':
          'https://images.unsplash.com/photo-1500648767791-00dcc994a43e?w=200',
    },
    {
      'name': 'Sarah',
      'image':
          'https://images.unsplash.com/photo-1531123897727-8f129e1688ce?w=200',
    },
    {
      'name': 'Samuel',
      'image':
          'https://images.unsplash.com/photo-1506794778202-cad84cf45f1d?w=200',
    },
  ];

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 115,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        itemCount: members.length,
        itemBuilder: (context, index) {
          final member = members[index];
          final isFirst = index == 0;

          return Container(
            width: 76,
            margin: const EdgeInsets.only(right: 10),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: isFirst ? Colors.grey.shade300 : helinkSecondary,
                      width: 2,
                    ),
                  ),
                  child: CircleAvatar(
                    radius: 27,
                    backgroundColor: helinkPurple.withValues(alpha: 0.1),
                    backgroundImage:
                        member['image']!.isNotEmpty
                            ? NetworkImage(member['image']!)
                            : null,
                    child:
                        member['image']!.isEmpty
                            ? const Icon(Icons.add, color: helinkPurple)
                            : null,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  member['name']!,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12),
                ),
              ],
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

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ListTile(
          leading: CircleAvatar(
            backgroundColor: helinkPurple.withValues(alpha: 0.1),
            backgroundImage:
                post.avatar.isNotEmpty ? NetworkImage(post.avatar) : null,
            child:
                post.avatar.isEmpty
                    ? const Icon(Icons.person, color: helinkPurple)
                    : null,
          ),
          title: Text(
            post.author,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          subtitle: const Text('Communauté HELINK'),
          trailing: IconButton(
            onPressed: () {},
            icon: const Icon(Icons.more_horiz),
          ),
        ),

        if (post.image.isNotEmpty)
          Image.network(
            post.image,
            width: double.infinity,
            height: 260,
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) {
              return Container(
                height: 180,
                color: helinkBackground,
                child: const Center(
                  child: Icon(Icons.image_not_supported_outlined),
                ),
              );
            },
          ),

        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Row(
            children: [
              IconButton(
                onPressed: onLike,
                icon: Icon(
                  post.liked ? Icons.favorite : Icons.favorite_border,
                  color: post.liked ? Colors.red : helinkPurple,
                  size: 27,
                ),
              ),
              IconButton(
                onPressed: () {},
                icon: const Icon(Icons.chat_bubble_outline, size: 25),
              ),
              IconButton(
                onPressed: () {},
                icon: const Icon(Icons.send_outlined, size: 25),
              ),
              const Spacer(),
              IconButton(
                onPressed: () {},
                icon: const Icon(Icons.bookmark_border, size: 25),
              ),
            ],
          ),
        ),

        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text(
            '${post.likes} J’aime',
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ),

        Padding(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 14),
          child: RichText(
            text: TextSpan(
              style: const TextStyle(color: Colors.black, fontSize: 14),
              children: [
                TextSpan(
                  text: '${post.author} ',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                TextSpan(text: post.description),
              ],
            ),
          ),
        ),

        const Divider(height: 1),
      ],
    );
  }
}

// DECOUVRIR

class DiscoverPage extends StatelessWidget {
  const DiscoverPage({super.key});

  @override
  Widget build(BuildContext context) {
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
        const SizedBox(height: 8),
        const Text(
          'Explorez votre communauté universitaire.',
          style: TextStyle(color: Colors.grey),
        ),
        const SizedBox(height: 20),
        const DiscoverCard(
          title: 'Étudiants',
          subtitle: 'Rencontrez de nouveaux étudiants.',
          icon: Icons.school_outlined,
        ),
        const DiscoverCard(
          title: 'Alumni',
          subtitle: 'Retrouvez les anciens étudiants.',
          icon: Icons.groups_outlined,
        ),
        const DiscoverCard(
          title: 'Mentorat',
          subtitle: 'Échangez avec des mentors.',
          icon: Icons.workspace_premium_outlined,
        ),
        const DiscoverCard(
          title: 'Opportunités',
          subtitle: 'Découvrez des stages et des offres.',
          icon: Icons.work_outline,
        ),
      ],
    );
  }
}

class DiscoverCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;

  const DiscoverCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      color: helinkBackground,
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        contentPadding: const EdgeInsets.all(12),
        leading: CircleAvatar(
          backgroundColor: helinkPurple,
          child: Icon(icon, color: Colors.white),
        ),
        title: Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.arrow_forward_ios, size: 16),
      ),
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
  final TextEditingController controller = TextEditingController();

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  void publish() {
    final text = controller.text.trim();

    if (text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Écris quelque chose avant de publier.')),
      );
      return;
    }

    widget.onPublish(text);

    controller.clear();

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Publication ajoutée à ton fil local.')),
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
              Text(
                'Mon profil',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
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
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              color: helinkBackground,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Row(
              children: [
                Icon(Icons.image_outlined, color: helinkPurple),
                SizedBox(width: 10),
                Text('Ajouter une photo (à intégrer)'),
              ],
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
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text(
                'Publier',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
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
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: TextField(
            decoration: InputDecoration(
              hintText: 'Rechercher une conversation...',
              prefixIcon: const Icon(Icons.search),
              filled: true,
              fillColor: helinkBackground,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
            ),
          ),
        ),
        const Expanded(
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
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
                Text(
                  'Vos conversations apparaîtront ici.',
                  style: TextStyle(color: Colors.grey),
                ),
              ],
            ),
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
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Mon profil',
                    style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold),
                  ),
                  SizedBox(height: 5),
                  Text(
                    'Membre HELINK',
                    style: TextStyle(color: Colors.grey),
                  ),
                ],
              ),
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
        const Text(
          'Bienvenue sur mon profil HELINK.',
          style: TextStyle(fontSize: 15),
        ),
        const SizedBox(height: 20),
        OutlinedButton(
          onPressed: () {},
          child: const Text('Modifier le profil'),
        ),
        const SizedBox(height: 25),
        const Divider(),
        const ListTile(
          leading: Icon(Icons.school_outlined, color: helinkPurple),
          title: Text('Formation'),
          subtitle: Text('Ajouter votre établissement et votre filière'),
        ),
        const ListTile(
          leading: Icon(Icons.settings_outlined, color: helinkPurple),
          title: Text('Paramètres'),
        ),
        const ListTile(
          leading: Icon(Icons.lock_outline, color: helinkPurple),
          title: Text('Confidentialité'),
        ),
        const ListTile(
          leading: Icon(Icons.help_outline, color: helinkPurple),
          title: Text('Aide et assistance'),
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
        const SizedBox(height: 5),
        Text(label, style: const TextStyle(color: Colors.grey)),
      ],
    );
  }
}
```
