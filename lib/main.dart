import 'package:flutter/material.dart';

void main() {
  runApp(const HelinkApp());
}

const Color primaryColor = Color(0xFF24113F);
const Color secondaryColor = Color(0xFF4B2481);
const Color backgroundColor = Color(0xFFF7F7FA);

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
        colorScheme: ColorScheme.fromSeed(seedColor: secondaryColor),
        fontFamily: 'Roboto',
      ),
      home: const HomeScreen(),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int selectedIndex = 0;

  final List<String> titles = [
    'HELINK',
    'Découvrir',
    'Créer une publication',
    'Messages',
    'Mon profil',
  ];

  final List<Widget> pages = const [
    AccueilPage(),
    DecouvrirPage(),
    PublierPage(),
    MessagesPage(),
    ProfilPage(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: Text(
          titles[selectedIndex],
          style: const TextStyle(
            color: primaryColor,
            fontWeight: FontWeight.bold,
            fontSize: 22,
            letterSpacing: 1,
          ),
        ),
        actions: [
          IconButton(
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Les notifications seront bientôt disponibles.'),
                ),
              );
            },
            icon: const Icon(
              Icons.notifications_none,
              color: primaryColor,
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: IndexedStack(
        index: selectedIndex,
        children: pages,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: selectedIndex,
        backgroundColor: Colors.white,
        indicatorColor: const Color(0xFFEAE2F5),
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
        const SizedBox(height: 6),
        const Text(
          'Connectons notre communauté.',
          style: TextStyle(color: Colors.black54, fontSize: 15),
        ),
        const SizedBox(height: 22),

        // BANNIERE

        Container(
          padding: const EdgeInsets.all(23),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [primaryColor, secondaryColor],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(20),
          ),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'ENSEMBLE, PLUS LOIN.',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 12,
                  letterSpacing: 2,
                ),
              ),
              SizedBox(height: 15),
              Text(
                'Votre communauté,\nà portée de main.',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 27,
                  fontWeight: FontWeight.bold,
                  height: 1.3,
                ),
              ),
              SizedBox(height: 12),
              Text(
                'Échangez, découvrez et construisez de nouvelles relations.',
                style: TextStyle(color: Colors.white70, fontSize: 14),
              ),
            ],
          ),
        ),

        const SizedBox(height: 28),

        const SectionTitle(title: 'Explorer HELINK'),

        const SizedBox(height: 14),

        Row(
          children: [
            Expanded(
              child: FeatureCard(
                icon: Icons.people_outline,
                title: 'Membres',
                subtitle: 'Rencontrer',
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: FeatureCard(
                icon: Icons.groups_outlined,
                title: 'Groupes',
                subtitle: 'Participer',
              ),
            ),
          ],
        ),

        const SizedBox(height: 12),

        Row(
          children: [
            Expanded(
              child: FeatureCard(
                icon: Icons.work_outline,
                title: 'Opportunités',
                subtitle: 'Découvrir',
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: FeatureCard(
                icon: Icons.forum_outlined,
                title: 'Communauté',
                subtitle: 'Échanger',
              ),
            ),
          ],
        ),

        const SizedBox(height: 28),

        const SectionTitle(title: 'Suggestions de membres'),

        const SizedBox(height: 14),

        const MemberCard(
          name: 'Membre HELINK',
          description: 'Étudiant',
          initials: 'MH',
        ),

        const SizedBox(height: 10),

        const MemberCard(
          name: 'Nouvelle communauté',
          description: 'Membre actif',
          initials: 'NC',
        ),

        const SizedBox(height: 28),

        const SectionTitle(title: 'Actualités de la communauté'),

        const SizedBox(height: 14),

        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(17),
            border: Border.all(color: Colors.black.withValues(alpha: 0.06)),
          ),
          child: const Column(
            children: [
              Icon(
                Icons.dynamic_feed_outlined,
                size: 42,
                color: secondaryColor,
              ),
              SizedBox(height: 12),
              Text(
                'Bienvenue dans votre espace communautaire.',
                textAlign: TextAlign.center,
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
              ),
              SizedBox(height: 7),
              Text(
                'Les premières publications apparaîtront ici.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.black54, fontSize: 13),
              ),
            ],
          ),
        ),
      ],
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
  final TextEditingController controller = TextEditingController();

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
          'Découvrez votre communauté',
          style: TextStyle(
            color: primaryColor,
            fontSize: 23,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 18),
        TextField(
          controller: controller,
          decoration: InputDecoration(
            hintText: 'Rechercher un membre...',
            prefixIcon: const Icon(Icons.search),
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide.none,
            ),
          ),
        ),
        const SizedBox(height: 25),
        const SectionTitle(title: 'Membres'),
        const SizedBox(height: 14),
        const MemberCard(
          name: 'Membre HELINK',
          description: 'Étudiant',
          initials: 'MH',
        ),
        const SizedBox(height: 12),
        const MemberCard(
          name: 'Communauté HELINK',
          description: 'Membre',
          initials: 'CH',
        ),
      ],
    );
  }
}

// PUBLIER

class PublierPage extends StatefulWidget {
  const PublierPage({super.key});

  @override
  State<PublierPage> createState() => _PublierPageState();
}

class _PublierPageState extends State<PublierPage> {
  final TextEditingController controller = TextEditingController();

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
            fontSize: 22,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 20),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(17),
          ),
          child: Column(
            children: [
              TextField(
                controller: controller,
                maxLines: 7,
                decoration: const InputDecoration(
                  hintText: 'Que souhaitez-vous partager ?',
                  border: InputBorder.none,
                ),
              ),
              const Divider(),
              Row(
                children: [
                  const Icon(Icons.image_outlined, color: secondaryColor),
                  const SizedBox(width: 8),
                  const Text('Photo'),
                  const Spacer(),
                  FilledButton(
                    onPressed: () {
                      if (controller.text.trim().isEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Écrivez quelque chose avant de publier.'),
                          ),
                        );
                      } else {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'La publication sera activée après la connexion au serveur.',
                            ),
                          ),
                        );
                      }
                    },
                    style: FilledButton.styleFrom(
                      backgroundColor: secondaryColor,
                    ),
                    child: const Text('Publier'),
                  ),
                ],
              ),
            ],
          ),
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
    return ListView(
      padding: const EdgeInsets.all(18),
      children: const [
        Text(
          'Vos conversations',
          style: TextStyle(
            fontSize: 23,
            fontWeight: FontWeight.bold,
            color: primaryColor,
          ),
        ),
        SizedBox(height: 30),
        Center(
          child: Column(
            children: [
              Icon(
                Icons.chat_bubble_outline,
                size: 55,
                color: secondaryColor,
              ),
              SizedBox(height: 14),
              Text(
                'Aucune conversation pour le moment.',
                textAlign: TextAlign.center,
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
              ),
              SizedBox(height: 7),
              Text(
                'Vos messages apparaîtront ici.',
                style: TextStyle(color: Colors.black54),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// PROFIL

class ProfilPage extends StatelessWidget {
  const ProfilPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(18),
      children: [
        const Center(
          child: Column(
            children: [
              CircleAvatar(
                radius: 48,
                backgroundColor: Color(0xFFEAE2F5),
                child: Icon(Icons.person, size: 55, color: secondaryColor),
              ),
              SizedBox(height: 14),
              Text(
                'Mon profil',
                style: TextStyle(
                  fontSize: 23,
                  fontWeight: FontWeight.bold,
                  color: primaryColor,
                ),
              ),
              SizedBox(height: 6),
              Text(
                'Bienvenue dans votre espace personnel.',
                style: TextStyle(color: Colors.black54),
              ),
            ],
          ),
        ),
        const SizedBox(height: 30),
        const ProfileOption(
          icon: Icons.person_outline,
          title: 'Informations personnelles',
        ),
        const ProfileOption(
          icon: Icons.school_outlined,
          title: 'Formation et parcours',
        ),
        const ProfileOption(
          icon: Icons.settings_outlined,
          title: 'Paramètres',
        ),
        const ProfileOption(
          icon: Icons.lock_outline,
          title: 'Confidentialité et sécurité',
        ),
      ],
    );
  }
}

// COMPOSANTS

class SectionTitle extends StatelessWidget {
  final String title;

  const SectionTitle({super.key, required this.title});

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: const TextStyle(
        color: primaryColor,
        fontSize: 19,
        fontWeight: FontWeight.bold,
      ),
    );
  }
}

class FeatureCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const FeatureCard({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.black.withValues(alpha: 0.06)),
      ),
      child: Column(
        children: [
          Icon(icon, size: 30, color: secondaryColor),
          const SizedBox(height: 10),
          Text(
            title,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
          ),
          const SizedBox(height: 5),
          Text(
            subtitle,
            style: const TextStyle(color: Colors.black54, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

class MemberCard extends StatelessWidget {
  final String name;
  final String description;
  final String initials;

  const MemberCard({
    super.key,
    required this.name,
    required this.description,
    required this.initials,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: Colors.black.withValues(alpha: 0.06)),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 25,
            backgroundColor: const Color(0xFFEAE2F5),
            child: Text(
              initials,
              style: const TextStyle(
                color: secondaryColor,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                Text(
                  description,
                  style: const TextStyle(color: Colors.black54, fontSize: 13),
                ),
              ],
            ),
          ),
          const Icon(Icons.arrow_forward_ios, size: 15, color: Colors.black45),
        ],
      ),
    );
  }
}

class ProfileOption extends StatelessWidget {
  final IconData icon;
  final String title;

  const ProfileOption({
    super.key,
    required this.icon,
    required this.title,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Colors.white,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        leading: Icon(icon, color: secondaryColor),
        title: Text(title),
        trailing: const Icon(Icons.chevron_right),
        onTap: () {},
      ),
    );
  }
}