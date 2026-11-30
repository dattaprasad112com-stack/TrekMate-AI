import 'dart:async';
import 'dart:convert';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'media_storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_player/video_player.dart';
import 'package:latlong2/latlong.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const TrekMateApp());
}

// ============================================================
// APP
// ============================================================

class TrekMateApp extends StatefulWidget {
  const TrekMateApp({super.key});

  @override
  State<TrekMateApp> createState() => _TrekMateAppState();
}

class _TrekMateAppState extends State<TrekMateApp> {
  bool darkMode = false;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'TrekMate AI',
      themeMode: darkMode ? ThemeMode.dark : ThemeMode.light,

      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: Colors.teal,
        scaffoldBackgroundColor: const Color(0xfff7faf8),
      ),

      darkTheme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: Colors.teal,
        brightness: Brightness.dark,
      ),

      home: AuthGate(
        darkMode: darkMode,
        onDarkModeChanged: (value) {
          setState(() {
            darkMode = value;
          });
        },
      ),
    );
  }
}

// ============================================================
// TREK MODEL
// ============================================================

class TrekData {
  final String name;
  final String location;
  final String difficulty;
  final String distance;
  final String duration;
  final String description;
  final double latitude;
  final double longitude;
  final IconData icon;

  const TrekData({
    required this.name,
    required this.location,
    required this.difficulty,
    required this.distance,
    required this.duration,
    required this.description,
    required this.latitude,
    required this.longitude,
    required this.icon,
  });
}

// ============================================================
// SEARCH RESULT
// ============================================================

class SearchResult {
  final String name;
  final String address;
  final double latitude;
  final double longitude;

  const SearchResult({
    required this.name,
    required this.address,
    required this.latitude,
    required this.longitude,
  });
}

const List<TrekData> treks = [
  TrekData(
    name: 'Sinhagad Fort',
    location: 'Pune, Maharashtra',
    difficulty: 'Moderate',
    distance: '5.2 km',
    duration: '2–3 hrs',
    description:
        'A historic hill fort near Pune with beautiful Sahyadri views and a popular trekking route.',
    latitude: 18.3663,
    longitude: 73.7559,
    icon: Icons.castle,
  ),
  TrekData(
    name: 'Rajmachi Fort',
    location: 'Lonavala, Maharashtra',
    difficulty: 'Moderate',
    distance: '12 km',
    duration: '5–6 hrs',
    description:
        'A scenic Sahyadri trek surrounded by forests, valleys and historic forts.',
    latitude: 18.8333,
    longitude: 73.4000,
    icon: Icons.landscape,
  ),
  TrekData(
    name: 'Harishchandragad',
    location: 'Maharashtra',
    difficulty: 'Hard',
    distance: '14 km',
    duration: '7–9 hrs',
    description:
        'A challenging trek famous for Konkan Kada, caves, temples and mountain scenery.',
    latitude: 19.3889,
    longitude: 73.7703,
    icon: Icons.terrain,
  ),
  TrekData(
    name: 'Lohagad Fort',
    location: 'Lonavala, Maharashtra',
    difficulty: 'Easy',
    distance: 'Trail distance varies by route',
    duration: '2–3 hrs',
    description:
        'A popular hill fort near Lonavala, known for its historic gates and scenic Sahyadri views.',
    latitude: 18.7089,
    longitude: 73.4767,
    icon: Icons.castle,
  ),
  TrekData(
    name: 'Rajgad Fort',
    location: 'Pune, Maharashtra',
    difficulty: 'Hard',
    distance: 'Trail distance varies by route',
    duration: '5–7 hrs',
    description:
        'A historic hill fort with several approach routes, including Gunjavane and Pali.',
    latitude: 18.2466,
    longitude: 73.6822,
    icon: Icons.landscape,
  ),
  TrekData(
    name: 'Torna Fort',
    location: 'Velhe, Pune, Maharashtra',
    difficulty: 'Hard',
    distance: 'Trail distance varies by route',
    duration: '4–6 hrs',
    description:
        'A high Sahyadri fort with steep climbs, rocky paths and expansive mountain views.',
    latitude: 18.2761,
    longitude: 73.6227,
    icon: Icons.terrain,
  ),
  TrekData(
    name: 'Shivneri Fort',
    location: 'Junnar, Pune, Maharashtra',
    difficulty: 'Easy',
    distance: 'Trail distance varies by route',
    duration: '2–3 hrs',
    description:
        'A historic fort near Junnar, known as the birthplace of Chhatrapati Shivaji Maharaj.',
    latitude: 19.1967,
    longitude: 73.8583,
    icon: Icons.account_balance,
  ),
];

// ============================================================
// FIREBASE AUTHENTICATION
// ============================================================

class AuthGate extends StatelessWidget {
  final bool darkMode;
  final ValueChanged<bool> onDarkModeChanged;

  const AuthGate({
    super.key,
    required this.darkMode,
    required this.onDarkModeChanged,
  });

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }
        if (snapshot.hasData) {
          return MainScreen(
            darkMode: darkMode,
            onDarkModeChanged: onDarkModeChanged,
          );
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
  bool loading = false;
  bool obscurePassword = true;

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  String errorText(FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-email':
        return 'Please enter a valid email address.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Email or password is incorrect.';
      case 'user-disabled':
        return 'This account has been disabled.';
      case 'too-many-requests':
        return 'Too many attempts. Please try again later.';
      case 'network-request-failed':
        return 'Network error. Check your internet connection.';
      default:
        return e.message ?? 'Login failed. Please try again.';
    }
  }

  Future<void> login() async {
    final email = emailController.text.trim();
    final password = passwordController.text;
    if (email.isEmpty || password.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter your email and password.')),
      );
      return;
    }
    setState(() => loading = true);
    try {
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(errorText(e))),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Login failed. Please try again.')),
      );
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> forgotPassword() async {
    final email = emailController.text.trim();
    if (email.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter your email first.')),
      );
      return;
    }
    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(email: email);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Password reset email sent. Check your inbox.')),
      );
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(errorText(e))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 430),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    width: 90,
                    height: 90,
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.primaryContainer,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.hiking,
                      size: 52,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'TrekMate AI',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Welcome back, Trekker! 🥾',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 30),
                  TextField(
                    controller: emailController,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      labelText: 'Email',
                      hintText: 'Enter your email',
                      prefixIcon: Icon(Icons.email_outlined),
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: passwordController,
                    obscureText: obscurePassword,
                    onSubmitted: (_) => login(),
                    decoration: InputDecoration(
                      labelText: 'Password',
                      hintText: 'Enter your password',
                      prefixIcon: const Icon(Icons.lock_outline),
                      border: const OutlineInputBorder(),
                      suffixIcon: IconButton(
                        onPressed: () => setState(() => obscurePassword = !obscurePassword),
                        icon: Icon(obscurePassword ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    height: 52,
                    child: FilledButton(
                      onPressed: loading ? null : login,
                      child: loading
                          ? const SizedBox(
                              width: 24,
                              height: 24,
                              child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
                            )
                          : const Text('LOGIN', style: TextStyle(fontWeight: FontWeight.bold)),
                    ),
                  ),
                  TextButton(
                    onPressed: loading ? null : forgotPassword,
                    child: const Text('Forgot Password?'),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: loading
                        ? null
                        : () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(builder: (_) => const RegisterPage()),
                            );
                          },
                    icon: const Icon(Icons.person_add_outlined),
                    label: const Text('Create New Account'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final nameController = TextEditingController();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final confirmPasswordController = TextEditingController();
  bool loading = false;
  bool obscurePassword = true;
  bool obscureConfirmPassword = true;

  @override
  void dispose() {
    nameController.dispose();
    emailController.dispose();
    passwordController.dispose();
    confirmPasswordController.dispose();
    super.dispose();
  }

  String errorText(FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-email':
        return 'Please enter a valid email address.';
      case 'email-already-in-use':
        return 'An account already exists with this email.';
      case 'weak-password':
        return 'Password is too weak. Use at least 6 characters.';
      case 'network-request-failed':
        return 'Network error. Check your internet connection.';
      default:
        return e.message ?? 'Account creation failed.';
    }
  }

  Future<void> register() async {
    final name = nameController.text.trim();
    final email = emailController.text.trim();
    final password = passwordController.text;
    final confirmPassword = confirmPasswordController.text;
    if (name.isEmpty || email.isEmpty || password.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please fill in all required fields.')),
      );
      return;
    }
    if (password.length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Password must be at least 6 characters.')),
      );
      return;
    }
    if (password != confirmPassword) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Passwords do not match.')),
      );
      return;
    }
    setState(() => loading = true);
    try {
      final credential = await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      await credential.user?.updateDisplayName(name);
      await credential.user?.reload();
      if (!mounted) return;
      Navigator.pop(context);
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(errorText(e))),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not create the account. Please try again.')),
      );
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Create Account')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Icon(Icons.hiking, size: 70),
              const SizedBox(height: 12),
              const Text(
                'Create your TrekMate account',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 25, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 25),
              TextField(
                controller: nameController,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Name',
                  hintText: 'Enter your name',
                  prefixIcon: Icon(Icons.person_outline),
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: emailController,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Email',
                  hintText: 'Enter your email',
                  prefixIcon: Icon(Icons.email_outlined),
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: passwordController,
                obscureText: obscurePassword,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(
                  labelText: 'Password',
                  hintText: 'At least 6 characters',
                  prefixIcon: const Icon(Icons.lock_outline),
                  border: const OutlineInputBorder(),
                  suffixIcon: IconButton(
                    onPressed: () => setState(() => obscurePassword = !obscurePassword),
                    icon: Icon(obscurePassword ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: confirmPasswordController,
                obscureText: obscureConfirmPassword,
                onSubmitted: (_) => register(),
                decoration: InputDecoration(
                  labelText: 'Confirm Password',
                  hintText: 'Enter password again',
                  prefixIcon: const Icon(Icons.lock_reset_outlined),
                  border: const OutlineInputBorder(),
                  suffixIcon: IconButton(
                    onPressed: () => setState(() => obscureConfirmPassword = !obscureConfirmPassword),
                    icon: Icon(obscureConfirmPassword ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                  ),
                ),
              ),
              const SizedBox(height: 22),
              SizedBox(
                height: 52,
                child: FilledButton(
                  onPressed: loading ? null : register,
                  child: loading
                      ? const SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
                        )
                      : const Text('CREATE ACCOUNT', style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================
// MAIN NAVIGATION
// ============================================================

class MainScreen extends StatefulWidget {
  final bool darkMode;
  final ValueChanged<bool> onDarkModeChanged;

  const MainScreen({
    super.key,
    required this.darkMode,
    required this.onDarkModeChanged,
  });

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int currentIndex = 0;
  TrekData selectedTrek = treks[0];
  bool selectedPopularTrekMode = false;

  SearchResult selectedDestination = const SearchResult(
    name: 'Sinhagad Fort',
    address: 'Pune, Maharashtra',
    latitude: 18.3663,
    longitude: 73.7559,
  );

  void openTrek(TrekData trek) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => TrekDetailsPage(
          trek: trek,
          onMap: () {
            Navigator.pop(context);

            setState(() {
              selectedTrek = trek;
              selectedPopularTrekMode = true;
              selectedDestination = SearchResult(
                name: trek.name,
                address: trek.location,
                latitude: trek.latitude,
                longitude: trek.longitude,
              );
              currentIndex = 1;
            });
          },
        ),
      ),
    );
  }

  void openSearchResult(SearchResult result) {
    setState(() {
      selectedPopularTrekMode = false;
      selectedDestination = result;
      currentIndex = 1;
    });
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      HomePage(
        selectedTrek: selectedTrek,
        onTrekSelected: openTrek,
        onSearchResultSelected: openSearchResult,
      ),

      MapPage(
        key: ValueKey('${selectedDestination.latitude},${selectedDestination.longitude},$selectedPopularTrekMode'),
        destination: selectedDestination,
        selectedTrek: selectedTrek,
        trailMode: selectedPopularTrekMode,
      ),

      const JournalPage(),

      ProfilePage(
        darkMode: widget.darkMode,
        onDarkModeChanged: widget.onDarkModeChanged,
        onLogout: () async {
          await FirebaseAuth.instance.signOut();
        },
      ),
    ];

    return Scaffold(
      body: IndexedStack(
        index: currentIndex,
        children: pages,
      ),

      bottomNavigationBar: NavigationBar(
        selectedIndex: currentIndex,

        onDestinationSelected: (index) {
          setState(() {
            currentIndex = index;
          });
        },

        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Home',
          ),

          NavigationDestination(
            icon: Icon(Icons.map_outlined),
            selectedIcon: Icon(Icons.map),
            label: 'Map',
          ),

          NavigationDestination(
            icon: Icon(Icons.menu_book_outlined),
            selectedIcon: Icon(Icons.menu_book),
            label: 'Journal',
          ),

          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}

// ============================================================
// HOME
// ============================================================

class HomePage extends StatefulWidget {
  final TrekData selectedTrek;
  final ValueChanged<TrekData> onTrekSelected;
  final ValueChanged<SearchResult> onSearchResultSelected;

  const HomePage({
    super.key,
    required this.selectedTrek,
    required this.onTrekSelected,
    required this.onSearchResultSelected,
  });

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final TextEditingController searchController =
      TextEditingController();

  List<SearchResult> searchResults = [];
  bool searching = false;
  bool hasSearched = false;

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  Future<void> searchLocation() async {
    final query = searchController.text.trim();

    if (query.isEmpty) {
      return;
    }

    FocusScope.of(context).unfocus();

    setState(() {
      searching = true;
      hasSearched = true;
      searchResults = [];
    });

    try {
      final uri = Uri.https(
        'nominatim.openstreetmap.org',
        '/search',
        {
          'q': query,
          'format': 'jsonv2',
          'limit': '8',
          'addressdetails': '1',
          'countrycodes': 'in',
          'dedupe': '1',
        },
      );

      final response = await http.get(
        uri,
        headers: {
          'User-Agent': 'TrekMateAI/1.0',
          'Accept': 'application/json',
        },
      );

      if (response.statusCode != 200) {
        throw Exception('Search failed');
      }

      final data = jsonDecode(response.body);
      final results = <SearchResult>[];

      if (data is List) {
        for (final item in data) {
          if (item is! Map) continue;

          final latitude = double.tryParse(
            item['lat']?.toString() ?? '',
          );
          final longitude = double.tryParse(
            item['lon']?.toString() ?? '',
          );

          if (latitude == null || longitude == null) {
            continue;
          }

          final displayName =
              item['display_name']?.toString() ?? query;

          final name =
              item['name']?.toString() ??
              displayName.split(',').first.trim();

          results.add(
            SearchResult(
              name: name,
              address: displayName,
              latitude: latitude,
              longitude: longitude,
            ),
          );
        }
      }

      if (!mounted) return;

      setState(() {
        searchResults = results;
        searching = false;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        searching = false;
        searchResults = [];
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Unable to search. Check your internet connection.',
          ),
        ),
      );
    }
  }

  void selectSearchResult(SearchResult result) {
    searchController.text = result.name;

    setState(() {
      searchResults = [];
      hasSearched = false;
    });

    widget.onSearchResultSelected(result);
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: CustomScrollView(
        slivers: [
          SliverAppBar(
            floating: true,
            title: const Text(
              'TrekMate AI',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            actions: [
              IconButton(
                icon: const Icon(Icons.smart_toy_outlined),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const AIAssistantPage(),
                    ),
                  );
                },
              ),
            ],
          ),

          SliverPadding(
            padding: const EdgeInsets.all(16),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                const Text(
                  'Hello, Trekker 👋',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 5),
                const Text(
                  'Discover your next adventure.',
                  style: TextStyle(fontSize: 16),
                ),
                const SizedBox(height: 18),

                TextField(
                  controller: searchController,
                  textInputAction: TextInputAction.search,
                  onChanged: (value) {
                    setState(() {
                      searchResults.clear();
                      hasSearched = false;
                    });
                  },
                  onSubmitted: (_) => searchLocation(),
                  decoration: InputDecoration(
                    hintText: 'Search any trek or location...',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: searching
                        ? const Padding(
                            padding: EdgeInsets.all(14),
                            child: SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                              ),
                            ),
                          )
                        : IconButton(
                            icon: const Icon(Icons.arrow_forward),
                            onPressed: searchLocation,
                          ),
                    filled: true,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),

                if (!searching && searchResults.isNotEmpty)
                  Card(
                    margin: const EdgeInsets.only(top: 10),
                    child: Column(
                      children: searchResults.map((result) {
                        return ListTile(
                          leading: const CircleAvatar(
                            child: Icon(Icons.location_on),
                          ),
                          title: Text(
                            result.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          subtitle: Text(
                            result.address,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          trailing: const Icon(
                            Icons.arrow_forward_ios,
                            size: 16,
                          ),
                          onTap: () => selectSearchResult(result),
                        );
                      }).toList(),
                    ),
                  ),

                if (!searching &&
                    hasSearched &&
                    searchResults.isEmpty)
                  const Card(
                    margin: EdgeInsets.only(top: 10),
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: Row(
                        children: [
                          Icon(Icons.location_off),
                          SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'No location found. Try another trek or place name.',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                const SizedBox(height: 16),

                Card(
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const AIAssistantPage(),
                        ),
                      );
                    },
                    child: Container(
                      padding: const EdgeInsets.all(18),
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Color(0xff008f5a),
                            Color(0xff00b86b),
                          ],
                        ),
                      ),
                      child: const Row(
                        children: [
                          Icon(
                            Icons.smart_toy,
                            color: Colors.white,
                            size: 40,
                          ),
                          SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'AI Trek Assistant 🤖',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 19,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                SizedBox(height: 5),
                                Text(
                                  'Get smart trek suggestions, safety tips and nature information.',
                                  style: TextStyle(color: Colors.white),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 16),

                WeatherCard(
                  selectedTrek: widget.selectedTrek,
                ),

                const SizedBox(height: 22),

                const Text(
                  'Popular Treks',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),

                ...treks.map(
                  (trek) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: TrekCard(
                      trek: trek,
                      onTap: () => widget.onTrekSelected(trek),
                    ),
                  ),
                ),
              ]),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// TREK CARD
// ============================================================

class TrekCard extends StatelessWidget {
  final TrekData trek;
  final VoidCallback onTap;

  const TrekCard({
    super.key,
    required this.trek,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        onTap: onTap,

        child: Padding(
          padding: const EdgeInsets.all(14),

          child: Row(
            children: [
              Container(
                width: 70,
                height: 70,

                decoration: BoxDecoration(
                  color: Theme.of(context)
                      .colorScheme
                      .primaryContainer,
                  borderRadius: BorderRadius.circular(15),
                ),

                child: Icon(
                  trek.icon,
                  size: 35,
                  color: Theme.of(context)
                      .colorScheme
                      .primary,
                ),
              ),

              const SizedBox(width: 14),

              Expanded(
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,

                  children: [
                    Text(
                      trek.name,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 4),

                    Text(trek.location),

                    const SizedBox(height: 6),

                    Text(
                      '${trek.distance}  •  ${trek.difficulty}',
                      style: TextStyle(
                        color: Theme.of(context)
                            .colorScheme
                            .onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),

              const Icon(Icons.chevron_right),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================
// WEATHER MODEL
// ============================================================

class WeatherData {
  final double temperature;
  final int humidity;
  final double windSpeed;
  final int weatherCode;
  final String location;

  const WeatherData({
    required this.temperature,
    required this.humidity,
    required this.windSpeed,
    required this.weatherCode,
    required this.location,
  });
}

// ============================================================
// WEATHER TEXT
// ============================================================

String weatherText(int code) {
  if (code == 0) {
    return 'Clear sky';
  }

  if (code == 1 || code == 2) {
    return 'Partly cloudy';
  }

  if (code == 3) {
    return 'Cloudy';
  }

  if (code == 45 || code == 48) {
    return 'Foggy';
  }

  if (code >= 51 && code <= 57) {
    return 'Drizzle';
  }

  if (code >= 61 && code <= 67) {
    return 'Rain';
  }

  if (code >= 71 && code <= 77) {
    return 'Snow';
  }

  if (code >= 80 && code <= 82) {
    return 'Rain showers';
  }

  if (code >= 95) {
    return 'Thunderstorm';
  }

  return 'Unknown';
}

// ============================================================
// WEATHER ICON
// ============================================================

IconData weatherIcon(int code) {
  if (code == 0) {
    return Icons.wb_sunny;
  }

  if (code == 1 || code == 2) {
    return Icons.wb_cloudy;
  }

  if (code == 3) {
    return Icons.cloud;
  }

  if (code == 45 || code == 48) {
    return Icons.foggy;
  }

  if (code >= 51 && code <= 67) {
    return Icons.water_drop;
  }

  if (code >= 71 && code <= 86) {
    return Icons.ac_unit;
  }

  if (code >= 95) {
    return Icons.thunderstorm;
  }

  return Icons.cloud;
}

// ============================================================
// FETCH WEATHER FROM OPEN-METEO
// ============================================================

Future<WeatherData> fetchWeather({
  required double latitude,
  required double longitude,
  required String location,
}) async {
  final uri = Uri.https(
    'api.open-meteo.com',
    '/v1/forecast',
    {
      'latitude': latitude.toString(),
      'longitude': longitude.toString(),

      'current':
          'temperature_2m,relative_humidity_2m,weather_code,wind_speed_10m',

      'timezone': 'auto',
    },
  );

  final response = await http.get(uri);

  if (response.statusCode != 200) {
    throw Exception('Weather API error');
  }

  final json = jsonDecode(response.body);

  final current = json['current'];

  return WeatherData(
    temperature:
        (current['temperature_2m'] as num).toDouble(),

    humidity:
        (current['relative_humidity_2m'] as num).round(),

    windSpeed:
        (current['wind_speed_10m'] as num).toDouble(),

    weatherCode:
        (current['weather_code'] as num).round(),

    location: location,
  );
}

// ============================================================
// WEATHER CARD
// ============================================================

class WeatherCard extends StatefulWidget {
  final TrekData selectedTrek;

  const WeatherCard({
    super.key,
    required this.selectedTrek,
  });

  @override
  State<WeatherCard> createState() => _WeatherCardState();
}

class _WeatherCardState extends State<WeatherCard> {
  WeatherData? currentWeather;
  WeatherData? trekWeather;

  bool loading = true;
  String? error;

  @override
  void initState() {
    super.initState();
    loadWeather();
  }

  Future<Position?> getCurrentLocation() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        return null;
      }

      LocationPermission permission =
          await Geolocator.checkPermission();

      if (permission == LocationPermission.denied) {
        permission =
            await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied ||
          permission ==
              LocationPermission.deniedForever) {
        return null;
      }

      return await Geolocator.getCurrentPosition();
    } catch (_) {
      return null;
    }
  }

  Future<void> loadWeather() async {
    setState(() {
      loading = true;
      error = null;
    });

    try {
      final position = await getCurrentLocation();

      // If GPS is unavailable, use Pune as a demo fallback.
      final current = position == null
          ? await fetchWeather(
              latitude: 18.5204,
              longitude: 73.8567,
              location: 'Current area',
            )
          : await fetchWeather(
              latitude: position.latitude,
              longitude: position.longitude,
              location: 'Your location',
            );

      final trek = await fetchWeather(
        latitude: widget.selectedTrek.latitude,
        longitude: widget.selectedTrek.longitude,
        location: widget.selectedTrek.name,
      );

      if (!mounted) return;

      setState(() {
        currentWeather = current;
        trekWeather = trek;
        loading = false;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        loading = false;
        error =
            'Unable to load weather. Check your internet connection.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),

        child: Column(
          crossAxisAlignment:
              CrossAxisAlignment.start,

          children: [
            Row(
              children: [
                const Icon(Icons.cloud_outlined),

                const SizedBox(width: 8),

                const Expanded(
                  child: Text(
                    'Weather',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),

                IconButton(
                  onPressed:
                      loading ? null : loadWeather,
                  icon: const Icon(Icons.refresh),
                ),
              ],
            ),

            const SizedBox(height: 8),

            if (loading)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(20),
                  child: CircularProgressIndicator(),
                ),
              )

            else if (error != null)
              Column(
                children: [
                  Text(error!),

                  const SizedBox(height: 10),

                  FilledButton(
                    onPressed: loadWeather,
                    child: const Text('Try Again'),
                  ),
                ],
              )

            else ...[
              WeatherMiniRow(
                title: 'Current Location',
                weather: currentWeather!,
              ),

              const Divider(height: 25),

              WeatherMiniRow(
                title: widget.selectedTrek.name,
                weather: trekWeather!,
              ),

              const SizedBox(height: 8),

              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => WeatherPage(
                          selectedTrek: widget.selectedTrek,
                        ),
                      ),
                    );
                  },
                  icon: const Icon(Icons.arrow_forward),
                  label: const Text('Full Weather'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ============================================================
// WEATHER MINI ROW
// ============================================================

class WeatherMiniRow extends StatelessWidget {
  final String title;
  final WeatherData weather;

  const WeatherMiniRow({
    super.key,
    required this.title,
    required this.weather,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(
          weatherIcon(weather.weatherCode),
          size: 40,
          color: Colors.orange,
        ),

        const SizedBox(width: 12),

        Expanded(
          child: Column(
            crossAxisAlignment:
                CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                ),
              ),

              Text(
                weatherText(weather.weatherCode),
              ),
            ],
          ),
        ),

        Text(
          '${weather.temperature.toStringAsFixed(0)}°C',
          style: const TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }
}

// ============================================================
// FULL WEATHER PAGE
// ============================================================

class WeatherPage extends StatefulWidget {
  final TrekData selectedTrek;

  const WeatherPage({
    super.key,
    required this.selectedTrek,
  });

  @override
  State<WeatherPage> createState() => _WeatherPageState();
}

class _WeatherPageState extends State<WeatherPage> {
  WeatherData? current;
  WeatherData? trek;

  bool loading = true;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<Position?> getLocation() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        return null;
      }

      LocationPermission permission =
          await Geolocator.checkPermission();

      if (permission == LocationPermission.denied) {
        permission =
            await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied ||
          permission ==
              LocationPermission.deniedForever) {
        return null;
      }

      return await Geolocator.getCurrentPosition();
    } catch (_) {
      return null;
    }
  }

  Future<void> load() async {
    setState(() {
      loading = true;
    });

    try {
      final position = await getLocation();

      final currentData = position == null
          ? await fetchWeather(
              latitude: 18.5204,
              longitude: 73.8567,
              location: 'Current area',
            )
          : await fetchWeather(
              latitude: position.latitude,
              longitude: position.longitude,
              location: 'Your location',
            );

      final trekData = await fetchWeather(
        latitude: widget.selectedTrek.latitude,
        longitude: widget.selectedTrek.longitude,
        location: widget.selectedTrek.name,
      );

      if (!mounted) return;

      setState(() {
        current = currentData;
        trek = trekData;
        loading = false;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Weather'),
        actions: [
          IconButton(
            onPressed: load,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),

      body: loading
          ? const Center(
              child: CircularProgressIndicator(),
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                WeatherDetailCard(
                  title: '📍 Current Location',
                  weather: current!,
                ),

                const SizedBox(height: 18),

                WeatherDetailCard(
                  title:
                      '🏔️ ${widget.selectedTrek.name}',
                  weather: trek!,
                ),

                const SizedBox(height: 20),

                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      crossAxisAlignment:
                          CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.info_outline),

                        const SizedBox(width: 12),

                        Expanded(
                          child: Text(
                            'Weather information is provided using Open-Meteo. '
                            'Always check local trail conditions before starting a trek.',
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

// ============================================================
// WEATHER DETAIL CARD
// ============================================================

class WeatherDetailCard extends StatelessWidget {
  final String title;
  final WeatherData weather;

  const WeatherDetailCard({
    super.key,
    required this.title,
    required this.weather,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),

        child: Column(
          crossAxisAlignment:
              CrossAxisAlignment.start,

          children: [
            Text(
              title,
              style: const TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 18),

            Row(
              children: [
                Icon(
                  weatherIcon(weather.weatherCode),
                  size: 60,
                  color: Colors.orange,
                ),

                const SizedBox(width: 15),

                Text(
                  '${weather.temperature.toStringAsFixed(0)}°C',
                  style: const TextStyle(
                    fontSize: 40,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 8),

            Text(
              weatherText(weather.weatherCode),
              style: const TextStyle(
                fontSize: 17,
              ),
            ),

            const Divider(height: 30),

            Row(
              children: [
                Expanded(
                  child: Column(
                    children: [
                      const Icon(Icons.water_drop),
                      const SizedBox(height: 5),
                      const Text('Humidity'),
                      Text(
                        '${weather.humidity}%',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),

                Expanded(
                  child: Column(
                    children: [
                      const Icon(Icons.air),
                      const SizedBox(height: 5),
                      const Text('Wind'),
                      Text(
                        '${weather.windSpeed.toStringAsFixed(1)} km/h',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// TREK DETAILS
// ============================================================

class TrekDetailsPage extends StatelessWidget {
  final TrekData trek;
  final VoidCallback onMap;

  const TrekDetailsPage({
    super.key,
    required this.trek,
    required this.onMap,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(trek.name),
      ),

      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            height: 200,

            decoration: BoxDecoration(
              color: Theme.of(context)
                  .colorScheme
                  .primaryContainer,
              borderRadius: BorderRadius.circular(20),
            ),

            child: Icon(
              trek.icon,
              size: 90,
              color: Theme.of(context)
                  .colorScheme
                  .primary,
            ),
          ),

          const SizedBox(height: 18),

          Text(
            trek.name,
            style: const TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
            ),
          ),

          Text(trek.location),

          const SizedBox(height: 18),

          Row(
            children: [
              Expanded(
                child: InfoBox(
                  icon: Icons.trending_up,
                  text: trek.difficulty,
                ),
              ),

              const SizedBox(width: 8),

              Expanded(
                child: InfoBox(
                  icon: Icons.straighten,
                  text: trek.distance,
                ),
              ),

              const SizedBox(width: 8),

              Expanded(
                child: InfoBox(
                  icon: Icons.timer,
                  text: trek.duration,
                ),
              ),
            ],
          ),

          const SizedBox(height: 22),

          const Text(
            'About this trek',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 8),

          Text(
            trek.description,
            style: const TextStyle(
              fontSize: 16,
              height: 1.5,
            ),
          ),

          const SizedBox(height: 20),

          FilledButton.icon(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => WeatherPage(
                    selectedTrek: trek,
                  ),
                ),
              );
            },
            icon: const Icon(Icons.cloud),
            label: const Text('Check Weather'),
          ),

          const SizedBox(height: 10),

          OutlinedButton.icon(
            onPressed: onMap,
            icon: const Icon(Icons.map),
            label: const Text('Open Trek Map'),
          ),
        ],
      ),
    );
  }
}

class InfoBox extends StatelessWidget {
  final IconData icon;
  final String text;

  const InfoBox({
    super.key,
    required this.icon,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),

      decoration: BoxDecoration(
        color: Theme.of(context)
            .colorScheme
            .surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
      ),

      child: Column(
        children: [
          Icon(icon),
          const SizedBox(height: 5),
          Text(
            text,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// MAP
// ============================================================

class MapPage extends StatefulWidget {
  final SearchResult destination;
  final TrekData selectedTrek;
  final bool trailMode;

  const MapPage({
    super.key,
    required this.destination,
    required this.selectedTrek,
    this.trailMode = false,
  });

  @override
  State<MapPage> createState() => _MapPageState();
}

class _MapPageState extends State<MapPage> {
  final MapController mapController = MapController();

  Position? position;
  late SearchResult activeDestination;
  final TextEditingController toController = TextEditingController();
  StreamSubscription<Position>? subscription;

  bool tracking = false;
  bool paused = false;
  bool loadingRoute = false;
  final TextEditingController fromController = TextEditingController();
  double? plannedDistanceKm;
  double? plannedDurationMinutes;

  double distance = 0;
  DateTime? startTime;
  DateTime? lastAcceptedLocationTime;
  Duration elapsedBeforePause = Duration.zero;
  DateTime? pauseStartedAt;

  final List<LatLng> route = [];
  final List<LatLng> plannedRoute = [];
  final List<List<LatLng>> mappedTrailSegments = [];
  bool loadingTrail = false;
  bool trailUnavailable = false;
  String trailStatus = 'Trail map not loaded';

  @override
  void initState() {
    super.initState();
    fromController.text = 'Current location';
    activeDestination = widget.destination;
    toController.text = widget.destination.name;
    getLocation();
    restoreTrekDraft();
    if (widget.trailMode) {
      loadMappedTrail();
    }
  }

  Future<void> restoreTrekDraft() async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool('trek_draft_exists') != true || !mounted) return;
    final savedRoute = prefs.getString('trek_draft_route');
    final restoredPoints = <LatLng>[];
    if (savedRoute != null) {
      try {
        final decoded = jsonDecode(savedRoute) as List;
        for (final item in decoded) {
          if (item is List && item.length >= 2) {
            restoredPoints.add(LatLng(
              (item[0] as num).toDouble(),
              (item[1] as num).toDouble(),
            ));
          }
        }
      } catch (_) {}
    }
    setState(() {
      distance = prefs.getDouble('trek_draft_distance_m') ?? 0;
      elapsedBeforePause = Duration(seconds: prefs.getInt('trek_draft_duration_s') ?? 0);
      route
        ..clear()
        ..addAll(restoredPoints);
      paused = true;
      pauseStartedAt = DateTime.now();
    });
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Unfinished trek restored: ${(distance / 1000).toStringAsFixed(2)} km. Resume when ready.')),
      );
    }
  }

  Future<List<List<LatLng>>> _loadTrailFromOpenStreetMapApi(int relationId) async {
    final uri = Uri.parse(
      'https://api.openstreetmap.org/api/0.6/relation/$relationId/full',
    );
    final response = await http.get(
      uri,
      headers: {
        'User-Agent': 'TrekMateAI/1.0',
        'Accept': 'application/xml,text/xml',
      },
    ).timeout(const Duration(seconds: 35));

    if (response.statusCode != 200) {
      throw Exception('OpenStreetMap API returned HTTP ${response.statusCode}');
    }

    final xml = response.body;
    final relationMatch = RegExp(
      r'<relation\b[^>]*\bid="' + relationId.toString() + r'"[^>]*>([\s\S]*?)</relation>',
    ).firstMatch(xml);
    if (relationMatch == null) {
      throw Exception('OpenStreetMap relation $relationId was not found');
    }

    final wayIds = RegExp(
      r'<member\b(?=[^>]*\btype="way")(?=[^>]*\bref="(\d+)")[^>]*/?>',
    ).allMatches(relationMatch.group(1)!)
        .map((match) => match.group(1)!)
        .toList();

    if (wayIds.isEmpty) {
      throw Exception('No trail segments were found in the OSM relation');
    }

    final coordinates = <String, LatLng>{};
    for (final match in RegExp(
      r'<node\b(?=[^>]*\bid="(\d+)")(?=[^>]*\blat="([^"]+)")(?=[^>]*\blon="([^"]+)")[^>]*/?>',
    ).allMatches(xml)) {
      final id = match.group(1)!;
      final lat = double.tryParse(match.group(2)!);
      final lon = double.tryParse(match.group(3)!);
      if (lat != null && lon != null) {
        coordinates[id] = LatLng(lat, lon);
      }
    }

    final ways = <String, List<String>>{};
    for (final match in RegExp(
      r'<way\b(?=[^>]*\bid="(\d+)")[^>]*>([\s\S]*?)</way>',
    ).allMatches(xml)) {
      ways[match.group(1)!] = RegExp(r'<nd\b[^>]*\bref="(\d+)"[^>]*/?>')
          .allMatches(match.group(2)!)
          .map((node) => node.group(1)!)
          .toList();
    }

    final segments = <List<LatLng>>[];
    for (final wayId in wayIds) {
      final nodeIds = ways[wayId];
      if (nodeIds == null) continue;
      final points = nodeIds
          .map((nodeId) => coordinates[nodeId])
          .whereType<LatLng>()
          .toList();
      if (points.length > 1) segments.add(points);
    }

    if (segments.isEmpty) {
      throw Exception('OpenStreetMap returned no usable trail geometry');
    }
    return segments;
  }

  Future<List<List<LatLng>>> _loadTrailFromOverpass(int relationId) async {
    final query =
        '[out:json][timeout:25];relation($relationId);out geom;';
    final endpoints = [
      'https://overpass.kumi.systems/api/interpreter',
      'https://overpass-api.de/api/interpreter',
      'https://overpass.nchc.org.tw/api/interpreter',
    ];
    Object? lastError;

    for (final endpoint in endpoints) {
      try {
        final uri = Uri.parse(endpoint).replace(
          queryParameters: {'data': query},
        );
        final response = await http.get(
          uri,
          headers: {
            'User-Agent': 'TrekMateAI/1.0',
            'Accept': 'application/json',
          },
        ).timeout(const Duration(seconds: 35));

        if (response.statusCode != 200) {
          throw Exception('Trail service returned HTTP ${response.statusCode}');
        }

        final decoded = jsonDecode(response.body);
        if (decoded is! Map<String, dynamic>) {
          throw Exception('Invalid trail response');
        }

        final segments = <List<LatLng>>[];
        for (final element in decoded['elements'] as List? ?? []) {
          if (element is! Map) continue;
          for (final member in element['members'] as List? ?? []) {
            if (member is! Map) continue;
            final geometry = member['geometry'] as List?;
            if (geometry == null) continue;
            final points = <LatLng>[];
            for (final point in geometry) {
              if (point is Map && point['lat'] is num && point['lon'] is num) {
                points.add(LatLng(
                  (point['lat'] as num).toDouble(),
                  (point['lon'] as num).toDouble(),
                ));
              }
            }
            if (points.length > 1) segments.add(points);
          }
        }
        if (segments.isNotEmpty) return segments;
        throw Exception('No mapped trail geometry was returned');
      } catch (error) {
        lastError = error;
      }
    }
    throw Exception('All Overpass servers failed: $lastError');
  }

  int? _knownTrailRelationId(String trekName) {
    final name = trekName.toLowerCase();
    if (name.contains('sinhagad')) return 11855988;
    if (name.contains('rajmachi')) return 15552720;
    if (name.contains('rajgad')) return 15554626;
    if (name.contains('torna')) return 15554627;
    if (name.contains('shivneri')) return 15552592;
    return null;
  }

  Future<List<List<LatLng>>> _loadNearbyNamedHikingTrail() async {
    final name = widget.selectedTrek.name.replaceAll('"', '').trim();
    final searchName = name.toLowerCase().contains('harishchandra')
        ? 'Harishchandra|Harishchandragad|Harishchandra gad'
        : name.toLowerCase().contains('lohagad')
            ? 'Lohagad|Lohagad Fort'
            : RegExp.escape(name);
    final lat = widget.selectedTrek.latitude;
    final lon = widget.selectedTrek.longitude;
    final query = '[out:json][timeout:25];'
        'relation(around:10000,$lat,$lon)["route"~"hiking|foot"]'
        '["name"~"$searchName",i];out geom;';
    const endpoints = [
      'https://overpass.kumi.systems/api/interpreter',
      'https://overpass-api.de/api/interpreter',
      'https://overpass.nchc.org.tw/api/interpreter',
    ];
    Object? lastError;
    for (final endpoint in endpoints) {
      try {
        final uri = Uri.parse(endpoint).replace(
          queryParameters: {'data': query},
        );
        final response = await http.get(
          uri,
          headers: {
            'User-Agent': 'TrekMateAI/1.0',
            'Accept': 'application/json',
          },
        ).timeout(const Duration(seconds: 30));
        if (response.statusCode != 200) {
          throw Exception('Trail service returned HTTP ${response.statusCode}');
        }
        final decoded = jsonDecode(response.body);
        if (decoded is! Map<String, dynamic>) {
          throw Exception('Invalid trail response');
        }
        final segments = <List<LatLng>>[];
        for (final element in decoded['elements'] as List? ?? []) {
          if (element is! Map) continue;
          final tags = element['tags'];
          if (tags is! Map) continue;
          final routeName = (tags['name'] ?? '').toString().toLowerCase();
          final requestedName = name.toLowerCase();
          if (!routeName.contains(requestedName) &&
              !requestedName.contains(routeName)) continue;
          for (final member in element['members'] as List? ?? []) {
            if (member is! Map) continue;
            final geometry = member['geometry'] as List?;
            if (geometry == null) continue;
            final points = <LatLng>[];
            for (final point in geometry) {
              if (point is Map && point['lat'] is num && point['lon'] is num) {
                points.add(LatLng(
                  (point['lat'] as num).toDouble(),
                  (point['lon'] as num).toDouble(),
                ));
              }
            }
            if (points.length > 1) segments.add(points);
          }
        }
        if (segments.isNotEmpty) return segments;
        throw Exception('No named hiking relation found for $name');
      } catch (error) {
        lastError = error;
      }
    }
    throw Exception('No mapped hiking route found: $lastError');
  }

  Future<void> loadMappedTrail() async {
    if (!widget.trailMode) return;

    if (!mounted) return;
    setState(() {
      loadingTrail = true;
      trailUnavailable = false;
      trailStatus = 'Loading mapped ${widget.selectedTrek.name} trail…';
    });

    List<List<LatLng>>? segments;
    final relationId = _knownTrailRelationId(widget.selectedTrek.name);

    // Use known OpenStreetMap hiking relations where available.
    if (relationId != null) {
      try {
        segments = await _loadTrailFromOpenStreetMapApi(relationId);
      } catch (_) {}

      if (segments == null) {
        try {
          segments = await _loadTrailFromOverpass(relationId);
        } catch (_) {}
      }
    }

    // For other popular treks, look for a named hiking/foot relation nearby.
    if (segments == null) {
      try {
        segments = await _loadNearbyNamedHikingTrail();
      } catch (_) {}
    }

    if (!mounted) return;

    if (segments == null || segments.isEmpty) {
      setState(() {
        loadingTrail = false;
        trailUnavailable = true;
        trailStatus = '';
      });
      return;
    }

    setState(() {
      mappedTrailSegments
        ..clear()
        ..addAll(segments!);
      loadingTrail = false;
      trailUnavailable = false;
      trailStatus =
          'OpenStreetMap hiking route loaded. Community-mapped reference only; '
          'not a surveyed GPS track. Listed trek distance: ${widget.selectedTrek.distance}.';
    });

    final allPoints = segments.expand((segment) => segment).toList();
    if (allPoints.length > 1) {
      mapController.fitCamera(CameraFit.bounds(
        bounds: LatLngBounds.fromPoints(allPoints),
        padding: const EdgeInsets.all(55),
      ));
    }
  }

  @override
  void didUpdateWidget(covariant MapPage oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.destination.latitude != widget.destination.latitude ||
        oldWidget.destination.longitude != widget.destination.longitude) {
      activeDestination = widget.destination;
      toController.text = widget.destination.name;
      plannedRoute.clear();
      route.clear();
      distance = 0;
      if (!widget.trailMode && position != null) {
        getRoute(position!.latitude, position!.longitude);
      }
    }
  }

  @override
  void dispose() {
    subscription?.cancel();
    fromController.dispose();
    toController.dispose();
    super.dispose();
  }

  Future<bool> locationPermission() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Turn on your phone location/GPS and tap the location button again.'),
          ),
        );
      }
      return false;
    }

    var permission = await Geolocator.checkPermission();

    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    if (permission == LocationPermission.deniedForever) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Location permission is blocked. Allow it in Android Settings > Apps > TrekMate AI > Permissions.'),
          ),
        );
      }
      return false;
    }

    if (permission == LocationPermission.denied) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please allow location permission to find your current position.')),
        );
      }
      return false;
    }

    return true;
  }

  Future<void> getLocation() async {
    try {
      if (!await locationPermission()) return;

      Position? currentPosition;

      try {
        currentPosition = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.high,
            timeLimit: Duration(seconds: 30),
          ),
        );
      } catch (_) {
        // Use the most recent known GPS fix if a fresh fix is temporarily unavailable.
        currentPosition = await Geolocator.getLastKnownPosition();
      }

      if (currentPosition == null) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('GPS could not find your position. Turn on precise location and try outdoors.'),
          ),
        );
        return;
      }

      if (!mounted) return;

      setState(() {
        position = currentPosition;
        // Tapping My Location always replaces a previously typed starting place.
        fromController.text = 'Current location';
      });

      final point = LatLng(currentPosition.latitude, currentPosition.longitude);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        try {
          mapController.move(point, 15);
        } catch (_) {}
      });

      if (!widget.trailMode) {
        await getRoute(currentPosition.latitude, currentPosition.longitude);
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to read your phone location. Check GPS and app permissions, then try again.'),
        ),
      );
    }
  }

  Future<void> getRoute(
    double startLatitude,
    double startLongitude,
  ) async {
    if (!mounted) return;

    setState(() {
      loadingRoute = true;
      plannedRoute.clear();
      plannedDistanceKm = null;
      plannedDurationMinutes = null;
    });

    try {
      final uri = Uri.parse(
        'https://router.project-osrm.org/route/v1/driving/'
        '$startLongitude,$startLatitude;'
        '${activeDestination.longitude},${activeDestination.latitude}'
        '?overview=full&geometries=geojson',
      );

      final response = await http.get(uri);

      if (response.statusCode != 200) {
        throw Exception('Route request failed');
      }

      final data = jsonDecode(response.body);

      if (data['routes'] == null || data['routes'].isEmpty) {
        throw Exception('No route found');
      }

      final routeData = data['routes'][0] as Map<String, dynamic>;
      final routeMeters = (routeData['distance'] as num).toDouble();
      final routeSeconds = (routeData['duration'] as num).toDouble();
      final coordinates =
          routeData['geometry']['coordinates'] as List;

      final newRoute = <LatLng>[];

      for (final coordinate in coordinates) {
        if (coordinate is List && coordinate.length >= 2) {
          newRoute.add(
            LatLng(
              (coordinate[1] as num).toDouble(),
              (coordinate[0] as num).toDouble(),
            ),
          );
        }
      }

      if (!mounted) return;

      setState(() {
        plannedRoute.addAll(newRoute);
        plannedDistanceKm = routeMeters / 1000;
        plannedDurationMinutes = routeSeconds / 60;
        loadingRoute = false;
      });

      if (plannedRoute.length > 1) {
        mapController.fitCamera(
          CameraFit.bounds(
            bounds: LatLngBounds.fromPoints(plannedRoute),
            padding: const EdgeInsets.all(60),
          ),
        );
      }
    } catch (_) {
      if (!mounted) return;

      setState(() {
        loadingRoute = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Could not load the route. Please try again.',
          ),
        ),
      );
    }
  }

  Future<void> searchToLocation() async {
    final query = toController.text.trim();
    if (query.isEmpty) return;

    try {
      final uri = Uri.https('nominatim.openstreetmap.org', '/search', {
        'q': query,
        'format': 'jsonv2',
        'limit': '1',
        'countrycodes': 'in',
      });
      final response = await http.get(uri, headers: {
        'User-Agent': 'TrekMateAI/1.0 (route planner)',
        'Accept': 'application/json',
      });
      if (response.statusCode != 200) throw Exception('Search failed');
      final results = jsonDecode(response.body) as List;
      if (results.isEmpty) throw Exception('No destination found');

      final place = results.first as Map<String, dynamic>;
      final lat = double.parse(place['lat'].toString());
      final lon = double.parse(place['lon'].toString());
      if (!mounted) return;

      setState(() {
        activeDestination = SearchResult(
          name: place['name']?.toString() ??
              place['display_name']?.toString().split(',').first ??
              query,
          address: place['display_name']?.toString() ?? query,
          latitude: lat,
          longitude: lon,
        );
        plannedRoute.clear();
      });

      if (position != null) {
        await getRoute(position!.latitude, position!.longitude);
      } else {
        await searchFromLocation();
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not find that destination. Try a more specific place.')),
      );
    }
  }

  Future<void> searchFromLocation() async {
    final query = fromController.text.trim();
    if (query.isEmpty || query.toLowerCase() == 'current location') {
      await getLocation();
      return;
    }
    try {
      final uri = Uri.https('nominatim.openstreetmap.org', '/search', {
        'q': query,
        'format': 'jsonv2',
        'limit': '1',
      });
      final response = await http.get(uri, headers: {
        'User-Agent': 'TrekMateAI/1.0 (route planner)',
      });
      if (response.statusCode != 200) throw Exception('Search failed');
      final results = jsonDecode(response.body) as List;
      if (results.isEmpty) throw Exception('No place found');
      final place = results.first as Map<String, dynamic>;
      final lat = double.parse(place['lat'].toString());
      final lon = double.parse(place['lon'].toString());
      if (!mounted) return;
      setState(() {
        position = null;
      });
      await getRoute(lat, lon);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not find that starting location. Try a more specific place.')),
      );
    }
  }

  Future<void> startTrek({bool resume = false}) async {
    if (!widget.trailMode && plannedRoute.length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Find a road route before starting.')),
      );
      return;
    }
    if (!await locationPermission()) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please allow location access.')),
      );
      return;
    }

    Position? firstFix;
    try {
      firstFix = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.bestForNavigation,
          timeLimit: Duration(seconds: 35),
        ),
      );
    } catch (_) {
      try {
        firstFix = await Geolocator.getLastKnownPosition();
      } catch (_) {
        firstFix = null;
      }
    }

    if (firstFix != null && firstFix.accuracy > 0 && firstFix.accuracy <= 150) {
      position = firstFix;
      mapController.move(LatLng(firstFix.latitude, firstFix.longitude), 17);
    }

    await subscription?.cancel();
    final now = DateTime.now();
    setState(() {
      tracking = true;
      paused = false;
      if (!resume) {
        distance = 0;
        route.clear();
        startTime = now;
        elapsedBeforePause = Duration.zero;
      } else if (pauseStartedAt != null) {
        elapsedBeforePause += pauseStartedAt!.difference(startTime ?? pauseStartedAt!);
        startTime = now;
      }
      pauseStartedAt = null;
      lastAcceptedLocationTime = now;
      if (route.isEmpty) route.add(LatLng(position!.latitude, position!.longitude));
    });

    if (firstFix == null || firstFix.accuracy > 35) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Trek started. Waiting for a more accurate GPS signal; move to an open area.'),
          ),
        );
      }
    }

    subscription = Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.bestForNavigation,
        distanceFilter: 3,
      ),
    ).listen((p) {
      if (!mounted || !tracking || paused) return;
      if (p.accuracy <= 0 || p.accuracy > 35) return;
      final newPoint = LatLng(p.latitude, p.longitude);
      if (route.isNotEmpty) {
        final last = route.last;
        final segmentDistance = Geolocator.distanceBetween(
          last.latitude, last.longitude, newPoint.latitude, newPoint.longitude,
        );
        final previousTime = lastAcceptedLocationTime;
        final seconds = previousTime == null ? 0 : p.timestamp.difference(previousTime).inSeconds;
        if (segmentDistance < 2 || segmentDistance > 100) return;
        if (seconds > 0 && segmentDistance / seconds > 6) return;
      }
      setState(() {
        if (route.isNotEmpty) {
          distance += Geolocator.distanceBetween(
            route.last.latitude, route.last.longitude, newPoint.latitude, newPoint.longitude,
          );
        }
        position = p;
        route.add(newPoint);
        lastAcceptedLocationTime = p.timestamp;
      });
      mapController.move(newPoint, 16);
    }, onError: (_) {
      if (!mounted) return;
      setState(() { tracking = false; paused = true; pauseStartedAt = DateTime.now(); });
      saveTrekDraft();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('GPS tracking stopped. Your trek is saved as unfinished.')),
      );
    });
  }

  Duration get currentTrekDuration {
    if (startTime == null) return elapsedBeforePause;
    if (paused && pauseStartedAt != null) {
      return elapsedBeforePause + pauseStartedAt!.difference(startTime!);
    }
    return elapsedBeforePause + DateTime.now().difference(startTime!);
  }

  Future<void> saveTrekDraft() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('trek_draft_exists', true);
    await prefs.setString('trek_draft_name', widget.trailMode ? widget.selectedTrek.name : activeDestination.name);
    await prefs.setDouble('trek_draft_distance_m', distance);
    await prefs.setInt('trek_draft_duration_s', currentTrekDuration.inSeconds);
    await prefs.setString('trek_draft_route', jsonEncode(
      route.map((point) => [point.latitude, point.longitude]).toList(),
    ));
    await prefs.setBool('trek_draft_paused', true);
  }

  Future<void> pauseTrek() async {
    if (!tracking) return;
    await subscription?.cancel();
    subscription = null;
    setState(() {
      tracking = false;
      paused = true;
      pauseStartedAt = DateTime.now();
      lastAcceptedLocationTime = null;
    });
    await saveTrekDraft();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Trek paused. Your progress has been saved.')),
    );
  }

  Future<void> stopTrek() async {
    await subscription?.cancel();
    subscription = null;
    final duration = currentTrekDuration;
    final prefs = await SharedPreferences.getInstance();
    final completed = prefs.getInt('treks_completed') ?? 0;
    final totalDistance = prefs.getDouble('total_trek_distance_km') ?? 0.0;
    final history = prefs.getStringList('trekmate_trek_history') ?? <String>[];
    final trekRecord = <String, dynamic>{
      'id': DateTime.now().microsecondsSinceEpoch.toString(),
      'name': widget.trailMode ? widget.selectedTrek.name : activeDestination.name,
      'date': DateTime.now().toIso8601String(),
      'distanceMeters': distance,
      'durationSeconds': duration.inSeconds,
      'points': route.map((point) => [point.latitude, point.longitude]).toList(),
    };
    history.insert(0, jsonEncode(trekRecord));
    if (history.length > 300) history.removeRange(300, history.length);
    await prefs.setStringList('trekmate_trek_history', history);
    await prefs.setInt('treks_completed', completed + 1);
    await prefs.setDouble('total_trek_distance_km', totalDistance + distance / 1000);
    await prefs.remove('trek_draft_exists');
    await prefs.remove('trek_draft_name');
    await prefs.remove('trek_draft_distance_m');
    await prefs.remove('trek_draft_duration_s');
    await prefs.remove('trek_draft_route');
    await prefs.remove('trek_draft_paused');
    if (!mounted) return;
    setState(() {
      tracking = false;
      paused = false;
      lastAcceptedLocationTime = null;
      startTime = null;
      pauseStartedAt = null;
      elapsedBeforePause = Duration.zero;
    });
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Trek Completed 🎉'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.emoji_events, size: 55, color: Colors.orange),
            const SizedBox(height: 12),
            Text('Distance: ${(distance / 1000).toStringAsFixed(2)} km'),
            Text('Time: ${duration.inHours}h ${duration.inMinutes.remainder(60)}m'),
          ],
        ),
        actions: [
          FilledButton(onPressed: () => Navigator.pop(context), child: const Text('Done')),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final destinationPoint = LatLng(
      activeDestination.latitude,
      activeDestination.longitude,
    );

    final center = position == null
        ? destinationPoint
        : LatLng(
            position!.latitude,
            position!.longitude,
          );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Trek Map'),
        actions: [
          IconButton(
            onPressed: getLocation,
            tooltip: 'My Location',
            icon: const Icon(Icons.my_location),
          ),
          IconButton(
            onPressed: position == null
                ? null
                : () => getRoute(
                      position!.latitude,
                      position!.longitude,
                    ),
            tooltip: 'Refresh Route',
            icon: const Icon(Icons.alt_route),
          ),
        ],
      ),
      body: Stack(
        children: [
          FlutterMap(
            mapController: mapController,
            options: MapOptions(
              initialCenter: center,
              initialZoom: 13,
            ),
            children: [
              TileLayer(
                urlTemplate:
                    'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName:
                    'com.example.trekmate_ai',
              ),

              if (widget.trailMode && mappedTrailSegments.isNotEmpty)
                PolylineLayer(
                  polylines: mappedTrailSegments
                      .map((segment) => Polyline(
                            points: segment,
                            strokeWidth: 5,
                            color: Colors.deepOrange,
                          ))
                      .toList(),
                ),

              if (plannedRoute.length > 1)
                PolylineLayer(
                  polylines: [
                    Polyline(
                      points: plannedRoute,
                      strokeWidth: 6,
                      color: Colors.orange,
                    ),
                  ],
                ),

              if (route.length > 1)
                PolylineLayer(
                  polylines: [
                    Polyline(
                      points: route,
                      strokeWidth: 5,
                      color: Colors.teal,
                    ),
                  ],
                ),

              MarkerLayer(
                markers: [
                  Marker(
                    point: destinationPoint,
                    width: 55,
                    height: 55,
                    child: const Icon(
                      Icons.location_on,
                      color: Colors.red,
                      size: 48,
                    ),
                  ),

                  if (position != null)
                    Marker(
                      point: LatLng(
                        position!.latitude,
                        position!.longitude,
                      ),
                      width: 50,
                      height: 50,
                      child: const Icon(
                        Icons.my_location,
                        color: Colors.blue,
                        size: 32,
                      ),
                    ),
                ],
              ),

              RichAttributionWidget(
                attributions: [
                  TextSourceAttribution(
                    'OpenStreetMap contributors',
                    onTap: () {},
                  ),
                ],
              ),
            ],
          ),

          Positioned(
            left: 12,
            right: 12,
            bottom: 15,
            child: Column(
              children: [
                Card(
                  elevation: 4,
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      children: [
                        if (!widget.trailMode) TextField(
                          controller: fromController,
                          textInputAction: TextInputAction.search,
                          onSubmitted: (_) => searchFromLocation(),
                          decoration: InputDecoration(
                            labelText: 'From',
                            hintText: 'Current location or enter a place',
                            prefixIcon: const Icon(Icons.my_location),
                            suffixIcon: IconButton(
                              tooltip: 'Find route from this place',
                              onPressed: searchFromLocation,
                              icon: const Icon(Icons.search),
                            ),
                            isDense: true,
                          ),
                        ),
                        if (!widget.trailMode) ...[
                          const SizedBox(height: 8),
                          TextField(
                            controller: toController,
                            textInputAction: TextInputAction.search,
                            onSubmitted: (_) => searchToLocation(),
                            decoration: InputDecoration(
                              labelText: 'To',
                              hintText: 'Search destination',
                              prefixIcon: const Icon(Icons.flag, color: Colors.red),
                              suffixIcon: IconButton(
                                tooltip: 'Find destination',
                                onPressed: searchToLocation,
                                icon: const Icon(Icons.search),
                              ),
                              isDense: true,
                            ),
                          ),
                        ],
                        if (widget.trailMode) Row(
                          children: [
                            const Icon(Icons.flag, color: Colors.red),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                widget.trailMode
                                    ? 'Trek: ${widget.selectedTrek.name}'
                                    : 'To: ${activeDestination.name}',
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        if (widget.trailMode)
                          Align(
                            alignment: Alignment.centerLeft,
                            child: Text(
                              'Trail mode · ${widget.selectedTrek.distance} listing. Orange = provisional OpenStreetMap trail reference; teal = your GPS recording.',
                              style: const TextStyle(fontWeight: FontWeight.w600),
                            ),
                          ),
                        if (tracking || paused)
                          Align(
                            alignment: Alignment.centerRight,
                            child: Text(
                              '${paused ? 'Paused · ' : 'Tracked: '}${(distance / 1000).toStringAsFixed(2)} km'
                              '${widget.trailMode ? ' / ${widget.selectedTrek.distance} listed' : ''}'
                              '${(tracking || paused) ? ' · ${currentTrekDuration.inMinutes} min' : ''}',
                              style: const TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                        const SizedBox(height: 8),
                        if (loadingRoute)
                          const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              ),
                              SizedBox(width: 10),
                              Text('Finding route...'),
                            ],
                          )
                        else if (!widget.trailMode && plannedRoute.length > 1)
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.route, size: 18, color: Colors.orange),
                              const SizedBox(width: 6),
                              Text(
                                '${plannedDistanceKm?.toStringAsFixed(1) ?? '--'} km · '
                                '${((plannedDurationMinutes ?? 0) / 60).floor()}h '
                                '${((plannedDurationMinutes ?? 0).round() % 60)}m road estimate',
                                style: const TextStyle(fontWeight: FontWeight.w600),
                              ),
                            ],
                          )
                        else if (widget.trailMode)
                          Column(
                            children: [
                              if (loadingTrail) const LinearProgressIndicator(),
                              if (!trailUnavailable && trailStatus.isNotEmpty)
                                Text(trailStatus, textAlign: TextAlign.center),
                              if (!trailUnavailable) const SizedBox(height: 4),
                              const Text('Press Start Trek at the trailhead to record your actual walk.'),
                            ],
                          )
                        else
                          const Text('Route not available'),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                if (tracking || paused) ...[
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: tracking ? pauseTrek : () => startTrek(resume: true),
                          icon: Icon(tracking ? Icons.pause : Icons.play_arrow),
                          label: Text(tracking ? 'Pause Trek' : 'Resume Trek'),
                          style: FilledButton.styleFrom(padding: const EdgeInsets.all(15)),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: stopTrek,
                          icon: const Icon(Icons.flag),
                          label: const Text('End Trek'),
                          style: OutlinedButton.styleFrom(padding: const EdgeInsets.all(15)),
                        ),
                      ),
                    ],
                  ),
                ] else
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: widget.trailMode || plannedRoute.length > 1 ? startTrek : null,
                      icon: const Icon(Icons.directions_walk),
                      label: const Text('Start Trek'),
                      style: FilledButton.styleFrom(padding: const EdgeInsets.all(16)),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// AI ASSISTANT
// ============================================================

class AIAssistantPage extends StatefulWidget {
  const AIAssistantPage({super.key});

  @override
  State<AIAssistantPage> createState() =>
      _AIAssistantPageState();
}

class _AIAssistantPageState
    extends State<AIAssistantPage> {
  final TextEditingController controller =
      TextEditingController();

  final List<Map<String, dynamic>> messages = [
    {
      'text':
          'Hi! I am TrekMate AI 🤖\n\nAsk me about trekking, packing, safety, weather or Maharashtra treks.',
      'user': false,
    }
  ];

  String _lastTopic = '';
  String _selectedTrek = 'Sinhagad Fort';

  String _answerForTrek(String name) {
    final trek = treks.firstWhere(
      (t) => t.name.toLowerCase().contains(name.toLowerCase()),
      orElse: () => treks.first,
    );
    _selectedTrek = trek.name;
    return '${trek.name} is in ${trek.location}. TrekMate lists it as ${trek.difficulty}, ${trek.distance}, with an estimated duration of ${trek.duration}. These are trek-listing details, not the road distance from your home. Choose the correct village/approach before setting out, check current weather and access, and start early.';
  }

  String getAnswer(String question, {String previousQuestion = ''}) {
    final q = question.toLowerCase().trim();

    TrekData? namedTrek;
    final normalizedQuestion = q.replaceAll(RegExp(r'[^a-z0-9]'), '');
    for (final trek in treks) {
      final normalizedName =
          trek.name.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
      var matches = normalizedQuestion.contains(normalizedName);
      if (trek.name == 'Sinhagad Fort') {
        matches = matches ||
            normalizedQuestion.contains('sinhagad') ||
            normalizedQuestion.contains('sinhgad') ||
            normalizedQuestion.contains('sinhgarh');
      }
      if (trek.name == 'Harishchandragad') {
        matches = matches || normalizedQuestion.contains('harishchandra');
      }
      if (matches) {
        namedTrek = trek;
        break;
      }
    }

    if (namedTrek != null) {
      _selectedTrek = namedTrek.name;
      if (q.contains('route') || q.contains('map') || q.contains('trail')) {
        if (namedTrek.name == 'Sinhagad Fort') {
          _lastTopic = 'route';
          return 'For Sinhagad, use the Sinhagad Village/Atkarwadi approach described by Maharashtra Tourism: about 2.7 km one way (around 5.4 km return). Your TrekMate listing currently says 5.2 km, so treat that as an approximate listing value. The orange map line is OpenStreetMap route geometry and may differ from the chosen local approach; confirm the trailhead locally before starting.';
        }
        _lastTopic = 'route';
        return '${namedTrek.name} has more than one possible approach or its verified walking geometry is not loaded in TrekMate yet. Select the intended base village/trailhead first. I will not draw a made-up line or claim that a road route is a hiking trail.';
      }
      if (q.contains('pack') || q.contains('carry')) {
        _lastTopic = 'packing';
        return 'For ${namedTrek.name}, carry drinking water for the full outing, electrolytes, easy-to-eat snacks, grippy shoes, a rain layer, sun protection, first-aid basics, personal medicines, charged phone, power bank, torch, ID and a small waste bag. Increase food and water for longer routes; do not assume refill points are open.';
      }
      if (q.contains('difficulty') || q.contains('beginner') || q.contains('hard')) {
        _lastTopic = 'difficulty';
        return '${namedTrek.name} is listed as ${namedTrek.difficulty} in TrekMate. Difficulty also depends on ascent, surface, heat, rain, fitness and the chosen approach. If you are new to trekking, go with an experienced person and avoid attempting it in poor weather.';
      }
      _lastTopic = 'trek';
      return _answerForTrek(namedTrek.name);
    }

    if (q.contains('compare') || q.contains('difference') || q.contains('which trek')) {
      _lastTopic = 'comparison';
      return 'From the current TrekMate catalogue: Sinhagad is Moderate (5.2 km, 2–3 hrs); Rajmachi is Moderate (12 km, 5–6 hrs); Harishchandragad is Hard (14 km, 7–9 hrs); Lohagad is Easy (duration 2–3 hrs); Rajgad and Torna are Hard. For a first outing, Sinhagad or Lohagad may be more manageable, but verify the exact approach and current conditions.';
    }
    if (q.contains('beginner') || q.contains('first trek') || q.contains('easy')) {
      _lastTopic = 'beginner';
      return 'For a first trek, choose a clearly marked, shorter route and go with someone experienced. In the current TrekMate list, Lohagad is marked Easy and Sinhagad Moderate. Start early, check rain and heat, wear shoes with grip, carry water and turn back if conditions worsen.';
    }
    if (q.contains('pack') || q.contains('bag') || q.contains('carry')) {
      _lastTopic = 'packing';
      return 'Packing checklist: water and electrolytes; snacks and a meal for a longer outing; grippy shoes; spare socks; rain jacket/poncho; sun protection; basic first aid and personal medicines; charged phone and power bank; torch/headlamp; ID, cash and a waste bag. Pack according to route length and forecast.';
    }
    if (q.contains('safety') || q.contains('safe') || q.contains('emergency')) {
      _lastTopic = 'safety';
      return 'Trek safety plan: check the forecast and local access before leaving; share your route and return time; start early; stay with your group; use the established trail; carry water, first aid, torch and a charged phone. Avoid cliff edges, waterfalls and stream crossings in heavy rain. Turn back if visibility, weather or your condition deteriorates.';
    }
    if (q.contains('weather') || q.contains('rain') || q.contains('monsoon')) {
      _lastTopic = 'weather';
      return 'I cannot measure live mountain weather from this chat. Check a current forecast for both the base village and fort shortly before departure. During monsoon, wet rock, slippery steps, streams, low visibility and thunderstorms can make a familiar route dangerous. Postpone during warnings or heavy rain.';
    }
    if (q.contains('distance') || q.contains('duration') || q.contains('time') || q.contains('km')) {
      _lastTopic = 'distance';
      return 'There are three different measurements: (1) trail distance on the trek listing, (2) road distance to the trailhead, and (3) your actual GPS-recorded walking distance. They are not interchangeable. TrekMate records your GPS path after Start Trek; the result depends on GPS signal and where you begin/end.';
    }
    if (q.contains('water')) {
      _lastTopic = 'water';
      return 'Carry enough water for the whole route and do not rely on shops or refill points being open. Needs rise with heat, humidity, climb and walking time. Take regular small drinks and electrolytes on longer or hot outings.';
    }
    if (q.contains('more') || q.contains('explain') || q.contains('what about') ||
        q == 'it' || q == 'that' || q.contains('tell me more')) {
      switch (_lastTopic) {
        case 'packing':
          return 'For $_selectedTrek, pack water, electrolytes, snacks, grippy footwear, a rain layer, sun protection, first aid, personal medicines, a charged phone, power bank and torch. Carry enough for the full return journey.';
        case 'safety':
          return 'For $_selectedTrek, share your trailhead, route and expected return time with someone. Stay with your group, avoid shortcuts and exposed edges, and turn back if rain, fog or fatigue makes the route unsafe.';
        case 'weather':
          return 'For $_selectedTrek, check the forecast at the base village and summit immediately before departure. I do not have live weather data in this chat, so use the app Weather section or a trusted weather service.';
        case 'route':
          return 'For $_selectedTrek, the map route and the GPS track are different: the mapped line is a reference route; the GPS line is the path your device actually records. Start at the correct trailhead and follow local signs.';
        case 'distance':
          return 'For $_selectedTrek, the catalogue distance is an estimate. Your GPS total is measured from accepted location points and can be shorter or longer because of detours, GPS accuracy and the exact start/end point.';
        default:
          return _answerForTrek(_selectedTrek);
      }
    }
    if (q.contains('hello') || q == 'hi' || q.contains('hey')) {
      _lastTopic = 'hello';
      return 'Hello! I can help choose a Maharashtra trek, explain a specific fort route, compare difficulty and distance, or prepare a packing and safety plan. Which fort are you thinking about, and is this your first trek?';
    }
    _lastTopic = 'general';
    return 'I can help with Maharashtra treks, route choices, difficulty, distance, packing and safety. Try asking “Is Sinhagad good for beginners?”, “Show the Sinhagad route”, “Compare Sinhagad and Lohagad”, or “What should I pack?”';
  }

  void send() {
    final text = controller.text.trim();
    if (text.isEmpty) return;
    final history = messages
        .where((m) => m['user'] == true)
        .map((m) => m['text'] as String)
        .toList();
    final previousQuestion = history.isEmpty ? '' : history.last;
    final answer = getAnswer(text, previousQuestion: previousQuestion);
    setState(() {
      messages.add({'text': text, 'user': true});
      messages.add({'text': answer, 'user': false});
    });
    controller.clear();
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
        title:
            const Text('AI Trek Assistant'),
      ),

      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              padding:
                  const EdgeInsets.all(16),

              itemCount: messages.length,

              itemBuilder: (_, index) {
                final message =
                    messages[index];

                final isUser =
                    message['user'] as bool;

                return Align(
                  alignment: isUser
                      ? Alignment.centerRight
                      : Alignment.centerLeft,

                  child: Container(
                    constraints:
                        const BoxConstraints(
                      maxWidth: 330,
                    ),

                    margin:
                        const EdgeInsets.only(
                      bottom: 10,
                    ),

                    padding:
                        const EdgeInsets.all(14),

                    decoration: BoxDecoration(
                      color: isUser
                          ? Theme.of(context)
                              .colorScheme
                              .primary
                          : Theme.of(context)
                              .colorScheme
                              .surfaceContainerHighest,

                      borderRadius:
                          BorderRadius.circular(
                        16,
                      ),
                    ),

                    child: Text(
                      message['text'],
                      style: TextStyle(
                        color: isUser
                            ? Colors.white
                            : null,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),

          SafeArea(
            child: Padding(
              padding:
                  const EdgeInsets.all(10),

              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: controller,
                      onSubmitted: (_) => send(),

                      decoration:
                          InputDecoration(
                        hintText:
                            'Ask TrekMate AI...',
                        border:
                            OutlineInputBorder(
                          borderRadius:
                              BorderRadius
                                  .circular(25),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(width: 8),

                  IconButton.filled(
                    onPressed: send,
                    icon:
                        const Icon(Icons.send),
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
// JOURNAL
// ============================================================

class JournalMedia {
  final String path;
  final bool isVideo;

  const JournalMedia({
    required this.path,
    required this.isVideo,
  });

  Map<String, dynamic> toJson() => {
        'path': path,
        'isVideo': isVideo,
      };

  factory JournalMedia.fromJson(Map<String, dynamic> json) {
    return JournalMedia(
      path: json['path']?.toString() ?? '',
      isVideo: json['isVideo'] == true,
    );
  }
}

class JournalEntry {
  final String title;
  final String description;
  final DateTime date;
  final List<JournalMedia> media;

  const JournalEntry({
    required this.title,
    required this.description,
    required this.date,
    required this.media,
  });

  Map<String, dynamic> toJson() => {
        'title': title,
        'description': description,
        'date': date.toIso8601String(),
        'media': media.map((item) => item.toJson()).toList(),
      };

  factory JournalEntry.fromJson(Map<String, dynamic> json) {
    final rawMedia = json['media'];
    final media = <JournalMedia>[];

    if (rawMedia is List) {
      for (final item in rawMedia) {
        if (item is Map) {
          media.add(
            JournalMedia.fromJson(
              Map<String, dynamic>.from(item),
            ),
          );
        }
      }
    }

    return JournalEntry(
      title: json['title']?.toString() ?? 'My Trek',
      description: json['description']?.toString() ?? '',
      date: DateTime.tryParse(
            json['date']?.toString() ?? '',
          ) ??
          DateTime.now(),
      media: media,
    );
  }
}

class JournalPage extends StatefulWidget {
  const JournalPage({super.key});

  @override
  State<JournalPage> createState() => _JournalPageState();
}

class _JournalPageState extends State<JournalPage> {
  static const String storageKey = 'trekmate_journal_entries';

  final ImagePicker picker = ImagePicker();

  List<JournalEntry> entries = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    loadEntries();
  }

  Future<void> loadEntries() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getStringList(storageKey) ?? [];

      final loadedEntries = <JournalEntry>[];

      for (final item in saved) {
        try {
          final decoded = jsonDecode(item);

          if (decoded is Map) {
            loadedEntries.add(
              JournalEntry.fromJson(
                Map<String, dynamic>.from(decoded),
              ),
            );
          }
        } catch (_) {}
      }

      if (!mounted) return;

      setState(() {
        entries = loadedEntries;
        loading = false;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        loading = false;
      });
    }
  }

  Future<void> saveEntries() async {
    final prefs = await SharedPreferences.getInstance();

    final saved = entries
        .map((entry) => jsonEncode(entry.toJson()))
        .toList();

    await prefs.setStringList(storageKey, saved);
  }

  Future<String> copyMediaToAppStorage(XFile file) =>
      storeJournalMedia(file);

  Future<List<JournalMedia>> addPhotos(
    List<JournalMedia> current,
  ) async {
    try {
      final photos = await picker.pickMultiImage(
        imageQuality: 90,
      );

      if (photos.isEmpty) return current;

      final newMedia = <JournalMedia>[];

      for (final photo in photos) {
        final path = await copyMediaToAppStorage(photo);

        newMedia.add(
          JournalMedia(
            path: path,
            isVideo: false,
          ),
        );
      }

      return [...current, ...newMedia];
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Could not add photos: $e'),
          ),
        );
      }

      return current;
    }
  }

  Future<List<JournalMedia>> addVideo(
    List<JournalMedia> current,
  ) async {
    try {
      final video = await picker.pickVideo(
        source: ImageSource.gallery,
      );

      if (video == null) return current;

      final path = await copyMediaToAppStorage(video);

      return [
        ...current,
        JournalMedia(
          path: path,
          isVideo: true,
        ),
      ];
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Could not add video: $e'),
          ),
        );
      }

      return current;
    }
  }

  void showMediaOptions({
    required List<JournalMedia> current,
    required void Function(List<JournalMedia>) onChanged,
  }) {
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) {
        return SafeArea(
          child: Wrap(
            children: [
              ListTile(
                leading: const Icon(
                  Icons.photo_library_outlined,
                ),
                title: const Text('Add Photos'),
                subtitle: const Text(
                  'Select one or more photos',
                ),
                onTap: () async {
                  Navigator.pop(sheetContext);

                  final updated = await addPhotos(current);
                  onChanged(updated);
                },
              ),
              ListTile(
                leading: const Icon(
                  Icons.video_library_outlined,
                ),
                title: const Text('Add Video'),
                subtitle: const Text(
                  'Select a video from your phone',
                ),
                onTap: () async {
                  Navigator.pop(sheetContext);

                  final updated = await addVideo(current);
                  onChanged(updated);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> addEntry() async {
    final titleController = TextEditingController();
    final descriptionController = TextEditingController();

    List<JournalMedia> selectedMedia = [];

    final saved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (dialogContext, setDialogState) {
            return AlertDialog(
              title: const Text('New Trek Memory'),
              content: SizedBox(
                width: double.maxFinite,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextField(
                        controller: titleController,
                        textCapitalization:
                            TextCapitalization.sentences,
                        decoration: const InputDecoration(
                          labelText: 'Memory title',
                          hintText:
                              'Example: My Sinhagad Trek',
                          prefixIcon: Icon(Icons.title),
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        controller:
                            descriptionController,
                        minLines: 4,
                        maxLines: 7,
                        textCapitalization:
                            TextCapitalization.sentences,
                        decoration: const InputDecoration(
                          labelText: 'Your story',
                          hintText:
                              'Write about your trek...',
                          prefixIcon:
                              Icon(Icons.edit_note),
                          border: OutlineInputBorder(),
                          alignLabelWithHint: true,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          'Photos & Videos',
                          style: Theme.of(dialogContext)
                              .textTheme
                              .titleMedium
                              ?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      if (selectedMedia.isEmpty)
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            border: Border.all(
                              color: Theme.of(dialogContext)
                                  .colorScheme
                                  .outline,
                            ),
                            borderRadius:
                                BorderRadius.circular(12),
                          ),
                          child: const Column(
                            children: [
                              Icon(
                                Icons
                                    .photo_library_outlined,
                                size: 38,
                              ),
                              SizedBox(height: 8),
                              Text(
                                'Add photos or a video',
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        )
                      else
                        SizedBox(
                          height: 105,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            itemCount: selectedMedia.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(width: 8),
                            itemBuilder: (_, index) {
                              final media =
                                  selectedMedia[index];

                              return Stack(
                                children: [
                                  JournalMediaThumbnail(
                                    media: media,
                                    width: 105,
                                    height: 105,
                                  ),
                                  Positioned(
                                    top: 3,
                                    right: 3,
                                    child: InkWell(
                                      onTap: () {
                                        setDialogState(() {
                                          selectedMedia
                                              .removeAt(index);
                                        });
                                      },
                                      child: Container(
                                        decoration:
                                            const BoxDecoration(
                                          color: Colors.black54,
                                          shape:
                                              BoxShape.circle,
                                        ),
                                        padding:
                                            const EdgeInsets
                                                .all(4),
                                        child: const Icon(
                                          Icons.close,
                                          size: 17,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              );
                            },
                          ),
                        ),
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        onPressed: () {
                          showMediaOptions(
                            current: selectedMedia,
                            onChanged: (updated) {
                              setDialogState(() {
                                selectedMedia = updated;
                              });
                            },
                          );
                        },
                        icon: const Icon(
                          Icons.add_a_photo_outlined,
                        ),
                        label:
                            const Text('Add Photos / Video'),
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () =>
                      Navigator.pop(dialogContext, false),
                  child: const Text('Cancel'),
                ),
                FilledButton.icon(
                  onPressed: () =>
                      Navigator.pop(dialogContext, true),
                  icon: const Icon(Icons.save_outlined),
                  label: const Text('Save Memory'),
                ),
              ],
            );
          },
        );
      },
    );

    if (saved == true) {
      final title = titleController.text.trim();
      final description =
          descriptionController.text.trim();

      final entry = JournalEntry(
        title: title.isEmpty ? 'My Trek' : title,
        description: description,
        date: DateTime.now(),
        media: List<JournalMedia>.from(selectedMedia),
      );

      setState(() {
        entries.insert(0, entry);
      });

      await saveEntries();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Trek memory saved!'),
          ),
        );
      }
    }

    titleController.dispose();
    descriptionController.dispose();
  }

  Future<void> deleteEntry(int index) async {
    final entry = entries[index];

    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete Memory?'),
        content: const Text(
          'This memory and its saved media will be removed.',
        ),
        actions: [
          TextButton(
            onPressed: () =>
                Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (shouldDelete != true) return;

    for (final media in entry.media) {
      try {
        await deleteJournalMedia(media.path);
      } catch (_) {}
    }

    setState(() {
      entries.removeAt(index);
    });

    await saveEntries();
  }

  String formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month =
        date.month.toString().padLeft(2, '0');

    return '$day/$month/${date.year}';
  }

  void openEntry(JournalEntry entry) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => JournalDetailPage(
          entry: entry,
          formattedDate: formatDate(entry.date),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Trek Journal'),
      ),
      body: loading
          ? const Center(
              child: CircularProgressIndicator(),
            )
          : entries.isEmpty
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.menu_book_outlined,
                          size: 70,
                        ),
                        SizedBox(height: 14),
                        Text(
                          'No journal memories yet.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: 6),
                        Text(
                          'Tap + New Memory to save your trek photos, videos and story.',
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: entries.length,
                  itemBuilder: (_, index) {
                    final entry = entries[index];

                    return Card(
                      margin:
                          const EdgeInsets.only(bottom: 14),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: () => openEntry(entry),
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment:
                                CrossAxisAlignment.start,
                            children: [
                              if (entry.media.isNotEmpty)
                                SizedBox(
                                  height: 145,
                                  child: ListView.separated(
                                    scrollDirection:
                                        Axis.horizontal,
                                    itemCount:
                                        entry.media.length,
                                    separatorBuilder:
                                        (_, __) =>
                                            const SizedBox(
                                      width: 8,
                                    ),
                                    itemBuilder:
                                        (_, mediaIndex) {
                                      return JournalMediaThumbnail(
                                        media: entry.media[
                                            mediaIndex],
                                        width: 145,
                                        height: 145,
                                      );
                                    },
                                  ),
                                ),
                              if (entry.media.isNotEmpty)
                                const SizedBox(height: 12),
                              Row(
                                children: [
                                  const CircleAvatar(
                                    child:
                                        Icon(Icons.hiking),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment
                                              .start,
                                      children: [
                                        Text(
                                          entry.title,
                                          style:
                                              const TextStyle(
                                            fontSize: 17,
                                            fontWeight:
                                                FontWeight
                                                    .bold,
                                          ),
                                        ),
                                        const SizedBox(
                                          height: 3,
                                        ),
                                        Text(
                                          formatDate(
                                              entry.date),
                                          style: Theme.of(
                                            context,
                                          )
                                              .textTheme
                                              .bodySmall,
                                        ),
                                      ],
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: 'Delete',
                                    onPressed: () =>
                                        deleteEntry(index),
                                    icon: const Icon(
                                      Icons.delete_outline,
                                    ),
                                  ),
                                ],
                              ),
                              if (entry
                                  .description.isNotEmpty) ...[
                                const SizedBox(height: 10),
                                Text(
                                  entry.description,
                                  maxLines: 3,
                                  overflow:
                                      TextOverflow.ellipsis,
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
      floatingActionButton:
          FloatingActionButton.extended(
        onPressed: addEntry,
        icon: const Icon(Icons.add),
        label: const Text('New Memory'),
      ),
    );
  }
}

class JournalMediaThumbnail extends StatelessWidget {
  final JournalMedia media;
  final double width;
  final double height;

  const JournalMediaThumbnail({
    super.key,
    required this.media,
    required this.width,
    required this.height,
  });

  @override
  Widget build(BuildContext context) {
    if (media.isVideo) {
      return Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: Theme.of(context)
              .colorScheme
              .surfaceContainerHighest,
          borderRadius: BorderRadius.circular(12),
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          alignment: Alignment.center,
          children: [
            const Icon(
              Icons.video_library_outlined,
              size: 48,
            ),
            Container(
              decoration: const BoxDecoration(
                color: Colors.black54,
                shape: BoxShape.circle,
              ),
              padding: const EdgeInsets.all(9),
              child: const Icon(
                Icons.play_arrow,
                color: Colors.white,
                size: 30,
              ),
            ),
          ],
        ),
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Image(
        image: journalImageProvider(media.path),
        width: width,
        height: height,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) {
          return Container(
            width: width,
            height: height,
            color: Theme.of(context).colorScheme.surfaceContainerHighest,
            child: const Icon(Icons.broken_image_outlined, size: 40),
          );
        },
      ),
    );
  }
}

class JournalDetailPage extends StatelessWidget {
  final JournalEntry entry;
  final String formattedDate;

  const JournalDetailPage({
    super.key,
    required this.entry,
    required this.formattedDate,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Trek Memory'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            entry.title,
            style: Theme.of(context)
                .textTheme
                .headlineSmall
                ?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              const Icon(
                Icons.calendar_today_outlined,
                size: 17,
              ),
              const SizedBox(width: 6),
              Text(formattedDate),
            ],
          ),
          const SizedBox(height: 18),
          if (entry.media.isNotEmpty)
            GridView.builder(
              shrinkWrap: true,
              physics:
                  const NeverScrollableScrollPhysics(),
              itemCount: entry.media.length,
              gridDelegate:
                  const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                childAspectRatio: 1,
              ),
              itemBuilder: (_, index) {
                final media = entry.media[index];

                return InkWell(
                  borderRadius:
                      BorderRadius.circular(14),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            JournalMediaPage(
                          media: media,
                        ),
                      ),
                    );
                  },
                  child: JournalMediaThumbnail(
                    media: media,
                    width: double.infinity,
                    height: double.infinity,
                  ),
                );
              },
            ),
          if (entry.media.isNotEmpty &&
              entry.description.isNotEmpty)
            const SizedBox(height: 20),
          if (entry.description.isNotEmpty) ...[
            Text(
              'My Story',
              style: Theme.of(context)
                  .textTheme
                  .titleLarge
                  ?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 8),
            Text(
              entry.description,
              style: const TextStyle(
                fontSize: 16,
                height: 1.5,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class JournalMediaPage extends StatefulWidget {
  final JournalMedia media;

  const JournalMediaPage({
    super.key,
    required this.media,
  });

  @override
  State<JournalMediaPage> createState() =>
      _JournalMediaPageState();
}

class _JournalMediaPageState
    extends State<JournalMediaPage> {
  VideoPlayerController? videoController;
  bool videoLoading = false;

  @override
  void initState() {
    super.initState();

    if (widget.media.isVideo) {
      initializeVideo();
    }
  }

  Future<void> initializeVideo() async {
    setState(() {
      videoLoading = true;
    });

    final controller = journalVideoController(widget.media.path);

    try {
      await controller.initialize();

      if (!mounted) {
        await controller.dispose();
        return;
      }

      setState(() {
        videoController = controller;
        videoLoading = false;
      });
    } catch (_) {
      await controller.dispose();

      if (!mounted) return;

      setState(() {
        videoLoading = false;
      });
    }
  }

  @override
  void dispose() {
    videoController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.media.isVideo) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Photo'),
        ),
        body: Center(
          child: InteractiveViewer(
            child: Image(
              image: journalImageProvider(widget.media.path),
              fit: BoxFit.contain,
              errorBuilder: (_, __, ___) =>
                  const Icon(Icons.broken_image_outlined, size: 70),
            ),
          ),
        ),
      );
    }

    final controller = videoController;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Video'),
      ),
      body: Center(
        child: videoLoading
            ? const CircularProgressIndicator()
            : controller == null ||
                    !controller.value.isInitialized
                ? const Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.error_outline,
                        size: 60,
                      ),
                      SizedBox(height: 10),
                      Text(
                        'Unable to play this video.',
                      ),
                    ],
                  )
                : SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        AspectRatio(
                          aspectRatio:
                              controller.value.aspectRatio,
                          child:
                              VideoPlayer(controller),
                        ),
                        const SizedBox(height: 18),
                        IconButton.filled(
                          iconSize: 34,
                          onPressed: () {
                            setState(() {
                              if (controller.value
                                  .isPlaying) {
                                controller.pause();
                              } else {
                                controller.play();
                              }
                            });
                          },
                          icon: Icon(
                            controller.value.isPlaying
                                ? Icons.pause
                                : Icons.play_arrow,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Padding(
                          padding:
                              const EdgeInsets.symmetric(
                            horizontal: 20,
                          ),
                          child: VideoProgressIndicator(
                            controller,
                            allowScrubbing: true,
                          ),
                        ),
                      ],
                    ),
                  ),
      ),
    );
  }
}

// ============================================================
// PROFILE
// ============================================================

class ProfilePage extends StatefulWidget {
  final bool darkMode;
  final ValueChanged<bool> onDarkModeChanged;
  final VoidCallback onLogout;

  const ProfilePage({
    super.key,
    required this.darkMode,
    required this.onDarkModeChanged,
    required this.onLogout,
  });

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  Future<Map<String, num>> loadStats() async {
    final prefs = await SharedPreferences.getInstance();
    return {
      'completed': prefs.getInt('treks_completed') ?? 0,
      'distance': prefs.getDouble('total_trek_distance_km') ?? 0.0,
    };
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
      ),

      body: ListView(
        padding: const EdgeInsets.all(16),

        children: [
          const SizedBox(height: 15),

          const CircleAvatar(
            radius: 50,
            child: Icon(
              Icons.person,
              size: 55,
            ),
          ),

          const SizedBox(height: 12),

          Center(
            child: Text(
              FirebaseAuth.instance.currentUser?.displayName?.isNotEmpty == true
                  ? FirebaseAuth.instance.currentUser!.displayName!
                  : 'Trekker',
              style: const TextStyle(
                fontSize: 25,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),

          const SizedBox(height: 6),

          Center(
            child: Text(
              FirebaseAuth.instance.currentUser?.email ?? '',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),

          const SizedBox(height: 25),

          FutureBuilder<Map<String, num>>(
            future: loadStats(),
            builder: (context, snapshot) {
              final stats = snapshot.data ?? {'completed': 0, 'distance': 0.0};
              return Card(
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.flag),
                      title: const Text('Treks Completed'),
                      trailing: Text('${stats['completed'] ?? 0}'),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.directions_walk),
                      title: const Text('Total Distance'),
                      trailing: Text('${(stats['distance'] ?? 0).toStringAsFixed(2)} km'),
                    ),
                  ],
                ),
              );
            },
          ),

          const SizedBox(height: 12),

          Card(
            child: ListTile(
              leading: const Icon(Icons.history),
              title: const Text('Trek History'),
              subtitle: const Text('See where you trekked, by date, with your recorded GPS path'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const TrekHistoryPage()),
                );
              },
            ),
          ),

          const SizedBox(height: 12),

          Card(
            child: Column(
              children: [
                const ListTile(
                  leading: Icon(
                    Icons.notifications,
                  ),
                  title:
                      Text('Notifications'),
                ),

                const Divider(height: 1),

                SwitchListTile(
                  secondary: const Icon(
                    Icons.dark_mode,
                  ),
                  title:
                      const Text('Dark Mode'),
                  value: widget.darkMode,
                  onChanged:
                      widget.onDarkModeChanged,
                ),

                const Divider(height: 1),

                const ListTile(
                  leading: Icon(
                    Icons.info_outline,
                  ),
                  title:
                      Text('About TrekMate AI'),
                  subtitle: Text(
                    'Smart trekking companion',
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          FilledButton.icon(
            onPressed: () async {
              final shouldLogout = await showDialog<bool>(
                context: context,
                builder: (_) => AlertDialog(
                  title: const Text('Log out?'),
                  content: const Text('You can log in again with the same account anytime.'),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context, false),
                      child: const Text('Cancel'),
                    ),
                    FilledButton(
                      onPressed: () => Navigator.pop(context, true),
                      child: const Text('Log out'),
                    ),
                  ],
                ),
              );
              if (shouldLogout == true) widget.onLogout();
            },
            icon: const Icon(Icons.logout),
            label: const Text('Log Out'),
          ),
        ],
      ),
    );
  }
}

class TrekHistoryPage extends StatefulWidget {
  const TrekHistoryPage({super.key});

  @override
  State<TrekHistoryPage> createState() => _TrekHistoryPageState();
}

class _TrekHistoryPageState extends State<TrekHistoryPage> {
  bool loading = true;
  List<Map<String, dynamic>> records = [];

  @override
  void initState() {
    super.initState();
    loadHistory();
  }

  Future<void> loadHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getStringList('trekmate_trek_history') ?? <String>[];
    final loaded = <Map<String, dynamic>>[];
    for (final item in saved) {
      try {
        final decoded = jsonDecode(item);
        if (decoded is Map) loaded.add(Map<String, dynamic>.from(decoded));
      } catch (_) {}
    }
    if (!mounted) return;
    setState(() {
      records = loaded;
      loading = false;
    });
  }

  String formatDate(String? raw) {
    final date = DateTime.tryParse(raw ?? '')?.toLocal();
    if (date == null) return 'Date unavailable';
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    final hour = date.hour % 12 == 0 ? 12 : date.hour % 12;
    final minute = date.minute.toString().padLeft(2, '0');
    final period = date.hour >= 12 ? 'PM' : 'AM';
    return '${date.day} ${months[date.month - 1]} ${date.year} · $hour:$minute $period';
  }

  String formatDuration(int seconds) {
    final duration = Duration(seconds: seconds);
    final hours = duration.inHours;
    final minutes = duration.inMinutes.remainder(60);
    return hours > 0 ? '${hours}h ${minutes}m' : '${minutes}m';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Trek History')),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : records.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(28),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.route, size: 58, color: Colors.teal),
                        const SizedBox(height: 14),
                        Text('No trek history yet', style: Theme.of(context).textTheme.titleLarge),
                        const SizedBox(height: 8),
                        const Text('Start recording a trek and tap End Trek when you finish. Your date, distance, duration and GPS path will be saved on this device.', textAlign: TextAlign.center),
                      ],
                    ),
                  ),
                )
              : RefreshIndicator(
                  onRefresh: loadHistory,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(12),
                    itemCount: records.length,
                    itemBuilder: (context, index) {
                      final record = records[index];
                      final distanceKm = ((record['distanceMeters'] as num?)?.toDouble() ?? 0) / 1000;
                      final seconds = (record['durationSeconds'] as num?)?.toInt() ?? 0;
                      final points = record['points'] is List ? record['points'] as List : <dynamic>[];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 12),
                        child: ListTile(
                          leading: const CircleAvatar(child: Icon(Icons.hiking)),
                          title: Text(record['name']?.toString() ?? 'Trek'),
                          subtitle: Text('${formatDate(record['date']?.toString())}\n${distanceKm.toStringAsFixed(2)} km · ${formatDuration(seconds)} · ${points.length} GPS points'),
                          isThreeLine: true,
                          trailing: const Icon(Icons.map_outlined),
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => TrekHistoryDetailPage(record: record)),
                          ),
                        ),
                      );
                    },
                  ),
                ),
    );
  }
}

class TrekHistoryDetailPage extends StatelessWidget {
  final Map<String, dynamic> record;

  const TrekHistoryDetailPage({super.key, required this.record});

  @override
  Widget build(BuildContext context) {
    final rawPoints = record['points'] is List ? record['points'] as List : <dynamic>[];
    final points = <LatLng>[];
    for (final item in rawPoints) {
      if (item is List && item.length >= 2) {
        points.add(LatLng((item[0] as num).toDouble(), (item[1] as num).toDouble()));
      }
    }
    final distanceKm = ((record['distanceMeters'] as num?)?.toDouble() ?? 0) / 1000;
    final duration = Duration(seconds: (record['durationSeconds'] as num?)?.toInt() ?? 0);
    final center = points.isNotEmpty ? points[points.length ~/ 2] : const LatLng(18.5204, 73.8567);

    return Scaffold(
      appBar: AppBar(title: Text(record['name']?.toString() ?? 'Trek details')),
      body: Column(
        children: [
          Expanded(
            child: points.length >= 2
                ? FlutterMap(
                    options: MapOptions(initialCenter: center, initialZoom: 14),
                    children: [
                      TileLayer(
                        urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                        userAgentPackageName: 'com.trekmate.ai',
                      ),
                      PolylineLayer(polylines: [
                        Polyline(points: points, strokeWidth: 5, color: Colors.teal),
                      ]),
                      MarkerLayer(markers: [
                        Marker(point: points.first, width: 42, height: 42, child: const Icon(Icons.play_circle_fill, color: Colors.green, size: 36)),
                        Marker(point: points.last, width: 42, height: 42, child: const Icon(Icons.flag, color: Colors.red, size: 36)),
                      ]),
                    ],
                  )
                : const Center(child: Text('No GPS path was recorded for this trek.')),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  Column(mainAxisSize: MainAxisSize.min, children: [const Icon(Icons.route), Text('${distanceKm.toStringAsFixed(2)} km')]),
                  Column(mainAxisSize: MainAxisSize.min, children: [const Icon(Icons.timer_outlined), Text('${duration.inHours}h ${duration.inMinutes.remainder(60)}m')]),
                  Column(mainAxisSize: MainAxisSize.min, children: [const Icon(Icons.calendar_today), Text((DateTime.tryParse(record['date']?.toString() ?? '')?.toLocal().toString().split('.').first ?? 'Date unavailable'))]),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
