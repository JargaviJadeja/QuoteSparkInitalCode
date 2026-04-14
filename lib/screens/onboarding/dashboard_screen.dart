import 'dart:math';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:share_plus/share_plus.dart';

import 'categories_screen.dart';
import 'favorites_screen.dart';
import 'explore_screen.dart';
import 'settings_screen.dart';

class DashboardScreen extends StatefulWidget {
  final String userId;
  const DashboardScreen({super.key, required this.userId});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  final List<Color> cardColors = [
    const Color(0xFF8B5CF6),
    const Color(0xFFF472B6),
    const Color(0xFF60A5FA),
    const Color(0xFF34D399),
    const Color(0xFFF59E0B),
    const Color(0xFFFB7185),
  ];

  String userName = "";
  List<String> selectedTopics = [];
  Map<String, dynamic>? dailyQuote;

  List<DocumentSnapshot> _cachedQuotes = [];
  bool _isQuotesLoading = true;
  int currentIndex = 0;

  @override
  void initState() {
    super.initState();
    _setupDashboard();
  }

  // ═══════════════════════════════════════════
  // ✅ INITIAL SETUP
  // ═══════════════════════════════════════════
  Future<void> _setupDashboard() async {
    await loadLocalData(); // 1. Show entered name instantly
    loadUserData();        // 2. Sync Firestore in background
    loadDailyQuote();      // 3. Get daily card
    loadQuotesOnce();      // 4. Load the list once
  }

  // ═══════════════════════════════════════════
  // ✅ PULL TO REFRESH (ONLY TIME IT SHUFFLES)
  // ═══════════════════════════════════════════
  Future<void> _handleRefresh() async {
    setState(() {
      _cachedQuotes = []; // Clear current list to allow new fetch
      _isQuotesLoading = true;
    });
    await _setupDashboard();
  }

  Future<void> loadLocalData() async {
    final prefs = await SharedPreferences.getInstance();
    String? enteredName = prefs.getString('userName');
    List<String>? savedTopics = prefs.getStringList('selectedTopics');

    if (mounted) {
      setState(() {
        userName = (enteredName != null && enteredName.isNotEmpty) ? enteredName : "QuoteSeeker";
        selectedTopics = savedTopics ?? [];
      });
    }
  }

  Future<void> loadUserData() async {
    if (widget.userId == 'userId' || widget.userId.isEmpty) return;
    try {
      final doc = await _firestore.collection('users').doc(widget.userId).get();
      if (doc.exists && doc.data() != null) {
        final data = doc.data()!;
        if (mounted) {
          setState(() {
            userName = data['name'] ?? userName;
            selectedTopics = List<String>.from(data['selectedTopics'] ?? []);
          });
        }
      }
    } catch (e) {
      debugPrint("Sync error: $e");
    }
  }

  // ═══════════════════════════════════════════
  // ✅ FETCH QUOTES (STRICTLY ONCE)
  // ═══════════════════════════════════════════
  Future<void> loadQuotesOnce() async {
    // 🔥 CRITICAL: If we already have quotes, don't fetch/shuffle again!
    if (_cachedQuotes.isNotEmpty) return;

    try {
      Query query = _firestore.collection('quotes');
      if (selectedTopics.isNotEmpty) {
        query = query.where('topic', whereIn: selectedTopics);
      }

      final snapshot = await query.get(const GetOptions(source: Source.serverAndCache));

      if (!mounted) return;

      // 🔥 SEED based on Date: Shuffle is identical all day long
      final now = DateTime.now();
      final seed = now.year * 10000 + now.month * 100 + now.day;

      List<DocumentSnapshot> fetchedDocs = snapshot.docs;
      fetchedDocs.shuffle(Random(seed));

      setState(() {
        _cachedQuotes = fetchedDocs;
        _isQuotesLoading = false;
      });
    } catch (e) {
      if (mounted) setState(() => _isQuotesLoading = false);
    }
  }

  Future<void> loadDailyQuote() async {
    try {
      final snapshot = await _firestore.collection('quotes').get();
      if (snapshot.docs.isEmpty) return;
      final now = DateTime.now();
      final seed = now.year * 10000 + now.month * 100 + now.day;
      final index = seed % snapshot.docs.length;
      if (mounted) setState(() => dailyQuote = snapshot.docs[index].data());
    } catch (e) {}
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: SafeArea(
        child: IndexedStack(
          index: currentIndex,
          children: [
            _buildHome(),
            const Center(child: Text("Explore", style: TextStyle(fontSize: 18))),
            const Center(child: Text("Categories", style: TextStyle(fontSize: 18))),
            const SizedBox.shrink(),
            const Center(child: Text("Settings", style: TextStyle(fontSize: 18))),
          ],
        ),
      ),
      bottomNavigationBar: _buildBottomNav(),
    );
  }

  Widget _buildBottomNav() {
    return BottomNavigationBar(
      currentIndex: currentIndex,
      selectedItemColor: const Color(0xFF8B5CF6),
      unselectedItemColor: Colors.grey,
      type: BottomNavigationBarType.fixed,
      onTap: (index) {
        if (index == 1) { Navigator.push(context, MaterialPageRoute(builder: (_) => ExploreScreen(userId: widget.userId))); return; }
        if (index == 2) { Navigator.push(context, MaterialPageRoute(builder: (_) => const CategoriesScreen())); return; }
        if (index == 3) { Navigator.push(context, MaterialPageRoute(builder: (_) => FavoritesScreen(userId: widget.userId))); return; }
        if (index == 4) { Navigator.push(context, MaterialPageRoute(builder: (_) => SettingsScreen(userId: widget.userId))); return; }
        setState(() => currentIndex = index);
      },
      items: const [
        BottomNavigationBarItem(icon: Icon(Icons.home_outlined), label: "Home"),
        BottomNavigationBarItem(icon: Icon(Icons.explore_outlined), label: "Explore"),
        BottomNavigationBarItem(icon: Icon(Icons.grid_view_rounded), label: "Categories"),
        BottomNavigationBarItem(icon: Icon(Icons.favorite_border), label: "Favorites"),
        BottomNavigationBarItem(icon: Icon(Icons.settings_outlined), label: "Settings"),
      ],
    );
  }

  Widget _buildHome() {
    return RefreshIndicator(
      color: const Color(0xFF8B5CF6),
      onRefresh: _handleRefresh,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        physics: const AlwaysScrollableScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(),
            const SizedBox(height: 25),
            _buildDailyQuoteCard(),
            const SizedBox(height: 30),
            const Text("Quotes for You",
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF1F2937))),
            const SizedBox(height: 15),
            _buildQuotesListView(),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(userName.isEmpty ? "Hello! 👋" : "Hello, $userName 👋",
            style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: Color(0xFF1F2937))),
        const SizedBox(height: 6),
        const Text("Your daily dose of inspiration", style: TextStyle(color: Colors.grey)),
      ],
    );
  }

  Widget _buildDailyQuoteCard() {
    if (dailyQuote == null) return const SizedBox(height: 150, child: Center(child: CircularProgressIndicator(color: Color(0xFF8B5CF6))));
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [Color(0xFF8B5CF6), Color(0xFFF472B6)]),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [BoxShadow(color: const Color(0xFF8B5CF6).withOpacity(0.3), blurRadius: 10, offset: const Offset(0, 5))]
      ),
      child: Column(
        children: [
          const Icon(Icons.auto_awesome, color: Colors.white, size: 30),
          const SizedBox(height: 12),
          Text(dailyQuote!['text'] ?? '', textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white, fontSize: 18, height: 1.5)),
          const SizedBox(height: 10),
          Text("- ${dailyQuote!['author'] ?? 'Unknown'}", style: const TextStyle(color: Colors.white70)),
        ],
      ),
    );
  }

  Widget _buildQuotesListView() {
    if (_isQuotesLoading) {
      return const Center(child: Padding(
        padding: EdgeInsets.all(40.0),
        child: CircularProgressIndicator(color: Color(0xFF8B5CF6)),
      ));
    }
    if (_cachedQuotes.isEmpty) {
      return const Center(child: Padding(
        padding: EdgeInsets.all(20.0),
        child: Text("No quotes found for your selected topics.", style: TextStyle(color: Colors.grey)),
      ));
    }
    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: _cachedQuotes.length,
      itemBuilder: (context, index) {
        final quote = _cachedQuotes[index].data() as Map<String, dynamic>;
        final quoteId = _cachedQuotes[index].id;
        final cardColor = cardColors[index % cardColors.length];
        return Container(
          margin: const EdgeInsets.only(bottom: 15),
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: cardColor.withOpacity(0.1),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: cardColor.withOpacity(0.2)),
          ),
          child: Column(
            children: [
              Text(quote['text'] ?? '', textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w500, color: cardColor.withOpacity(0.9))),
              const SizedBox(height: 10),
              Text("- ${quote['author'] ?? 'Unknown'}", style: TextStyle(fontSize: 13, color: cardColor.withOpacity(0.7))),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  _buildFavButton(quoteId, quote),
                  IconButton(
                    icon: const Icon(Icons.share_outlined, color: Colors.grey, size: 20),
                    onPressed: () => Share.share('“${quote['text']}”\n— ${quote['author']}\nShared via QuoteSpark'),
                  ),
                ],
              )
            ],
          ),
        );
      },
    );
  }

  Widget _buildFavButton(String quoteId, Map<String, dynamic> quote) {
    return StreamBuilder<DocumentSnapshot>(
      stream: _firestore.collection('users').doc(widget.userId).collection('favorites').doc(quoteId).snapshots(),
      builder: (context, snapshot) {
        final isFav = snapshot.hasData && snapshot.data!.exists;
        return IconButton(
          icon: Icon(isFav ? Icons.favorite : Icons.favorite_border,
              color: isFav ? const Color(0xFF8B5CF6) : Colors.grey, size: 20),
          onPressed: () async {
            final ref = _firestore.collection('users').doc(widget.userId).collection('favorites').doc(quoteId);
            if (isFav) { await ref.delete(); }
            else { await ref.set({'text': quote['text'], 'author': quote['author'], 'topic': quote['topic'], 'timestamp': FieldValue.serverTimestamp()}); }
          },
        );
      },
    );
  }
}