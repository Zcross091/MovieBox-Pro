import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'api_service.dart';
import 'movie_detail_screen.dart';
import 'search_screen.dart';
import 'video_player_screen.dart';
import 'auth_provider.dart';
import 'dashboard_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<Map<String, dynamic>> _videos = [];
  bool _isLoading = true;
  int _selectedTopTab = 0; // 0: Featured, 1: Movies, 2: TV shows, 3: MovieLists

  final List<String> _topTabs = ['Featured', 'Movies', 'TV shows', 'MovieLists'];

  // Waiting to watch row data matching screenshot
  final List<Map<String, dynamic>> _waitingToWatch = [
    {
      'id': 'megamind',
      'title': 'Megamind',
      'poster': 'https://images.unsplash.com/photo-1534447677768-be436bb09401?w=500&q=80',
      'timestamp': '00:33:08',
      'progress': 0.35,
      'badge': 'Blu-ray',
    },
    {
      'id': 'shrek',
      'title': 'Shrek',
      'poster': 'https://images.unsplash.com/photo-1518709268805-4e9042af9f23?w=500&q=80',
      'timestamp': '00:49:24',
      'progress': 0.55,
      'badge': '4K UHD',
    },
    {
      'id': 'maze_runner',
      'title': 'The Maze Runner',
      'poster': 'https://images.unsplash.com/photo-1451187580459-43490279c0fa?w=500&q=80',
      'timestamp': '01:46:32',
      'progress': 0.90,
      'badge': '4K UHD',
    },
    {
      'id': 'home_alone_2',
      'title': 'Home Alone 2 Lost in New York',
      'poster': 'https://images.unsplash.com/photo-1506703719100-a0f3a48c0f86?w=500&q=80',
      'timestamp': '00:00:10',
      'progress': 0.05,
      'badge': 'Blu-ray',
    },
    {
      'id': 'taking_of_deborah',
      'title': 'The Taking of Deborah Logan',
      'poster': 'https://images.unsplash.com/photo-1578632767115-351597cf2477?w=500&q=80',
      'timestamp': '00:32:01',
      'progress': 0.40,
      'badge': 'Blu-ray',
    },
  ];

  @override
  void initState() {
    super.initState();
    _loadVideos();
  }

  Future<void> _loadVideos() async {
    try {
      final api = context.read<ApiService>();
      final videos = await api.getVideos();
      if (mounted) {
        setState(() {
          _videos = videos;
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Column(
          children: [
            // Top Navigation Bar matching Screenshots 3 & 4
            _buildTopNavigationBar(),

            // Body Content
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator(color: Color(0xFFFFB800)))
                  : RefreshIndicator(
                      onRefresh: _loadVideos,
                      color: const Color(0xFFFFB800),
                      child: ListView(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        children: [
                          // Featured Landscape Cards Carousel
                          _buildFeaturedLandscapeCarousel(),

                          const SizedBox(height: 28),

                          // "Waiting to Watch" Row
                          _buildWaitingToWatchRow(),

                          const SizedBox(height: 28),

                          // "Today's Hot Movies" Row
                          _buildSectionRow(
                            title: "Today's Hot Movies",
                            items: _videos,
                          ),

                          const SizedBox(height: 28),

                          // "Movies You Might Like" Row
                          _buildSectionRow(
                            title: "Movies You Might Like",
                            items: _videos.reversed.toList(),
                          ),

                          const SizedBox(height: 24),
                        ],
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  /// Official MovieBox Pro Header Bar
  Widget _buildTopNavigationBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      color: Colors.black,
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Logo: Three Yellow Chevrons >>> MOVIEBOX PRO
              GestureDetector(
                onTap: () => setState(() => _selectedTopTab = 0),
                child: Row(
                  children: [
                    const Text(
                      '>>> ',
                      style: TextStyle(
                        color: Color(0xFFFFB800),
                        fontWeight: FontWeight.w900,
                        fontSize: 20,
                        letterSpacing: -2,
                      ),
                    ),
                    const Text(
                      'MOVIE',
                      style: TextStyle(fontWeight: FontWeight.w900, fontSize: 17, color: Colors.white),
                    ),
                    const Text(
                      'BOX ',
                      style: TextStyle(fontWeight: FontWeight.w900, fontSize: 17, color: Colors.white),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFB800),
                        borderRadius: BorderRadius.circular(3),
                      ),
                      child: const Text(
                        'PRO',
                        style: TextStyle(fontWeight: FontWeight.w900, fontSize: 11, color: Colors.black),
                      ),
                    ),
                  ],
                ),
              ),

              // Action Buttons
              Row(
                children: [
                  // Download App Pill Button
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFB800),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.get_app_rounded, size: 12, color: Colors.black),
                        SizedBox(width: 3),
                        Text(
                          'DOWNLOAD APP',
                          style: TextStyle(fontSize: 9, fontWeight: FontWeight.w900, color: Colors.black),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(width: 4),

                  // Search Button
                  IconButton(
                    constraints: const BoxConstraints(),
                    padding: const EdgeInsets.all(6),
                    icon: const Icon(Icons.search, color: Colors.white, size: 20),
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const SearchScreen()),
                    ),
                  ),

                  // Settings & Dashboard
                  IconButton(
                    constraints: const BoxConstraints(),
                    padding: const EdgeInsets.all(6),
                    icon: const Icon(Icons.tune, color: Colors.white, size: 20),
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const DashboardScreen()),
                    ),
                  ),
                ],
              ),
            ],
          ),

          const SizedBox(height: 8),

          // Navigation Links: Featured | Movies | TV shows | MovieLists
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: List.generate(_topTabs.length, (idx) {
              final isSel = _selectedTopTab == idx;
              return GestureDetector(
                onTap: () => setState(() => _selectedTopTab = idx),
                child: Column(
                  children: [
                    Text(
                      _topTabs[idx],
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: isSel ? FontWeight.bold : FontWeight.normal,
                        color: isSel ? Colors.white : Colors.white60,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Container(
                      height: 2,
                      width: 24,
                      color: isSel ? const Color(0xFFFFB800) : Colors.transparent,
                    ),
                  ],
                ),
              );
            }),
          ),
        ],
      ),
    );
  }

  /// Top Featured Landscape Cards Carousel
  Widget _buildFeaturedLandscapeCarousel() {
    return SizedBox(
      height: 160,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: _videos.length,
        itemBuilder: (context, idx) {
          final video = _videos[idx];
          return GestureDetector(
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => MovieDetailScreen(video: video)),
            ),
            child: Container(
              width: 260,
              margin: const EdgeInsets.only(right: 14),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                image: DecorationImage(
                  image: NetworkImage(video['backdrop'] ?? video['poster'] ?? ''),
                  fit: BoxFit.cover,
                ),
              ),
              child: Stack(
                children: [
                  Positioned(
                    top: 8,
                    right: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE50914),
                        borderRadius: BorderRadius.circular(3),
                      ),
                      child: Text(
                        idx % 2 == 0 ? 'FHD' : 'NEW',
                        style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w900, color: Colors.white),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  /// "Waiting to Watch" Row with centered play icon & bottom progress bar
  Widget _buildWaitingToWatchRow() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Waiting to Watch',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white),
              ),
              TextButton(
                onPressed: () {},
                child: const Text('More', style: TextStyle(color: Color(0xFF00A2FF), fontSize: 13)),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 230,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: _waitingToWatch.length,
            itemBuilder: (context, idx) {
              final item = _waitingToWatch[idx];
              return GestureDetector(
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => VideoPlayerScreen(
                      videoId: item['id'],
                      title: item['title'],
                    ),
                  ),
                ),
                child: Container(
                  width: 145,
                  margin: const EdgeInsets.only(right: 14),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    image: DecorationImage(
                      image: NetworkImage(item['poster']),
                      fit: BoxFit.cover,
                    ),
                  ),
                  child: Stack(
                    children: [
                      // Gradient overlay
                      Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(10),
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.black.withOpacity(0.2),
                              Colors.black.withOpacity(0.8),
                            ],
                          ),
                        ),
                      ),

                      // Format Badge at top left
                      Positioned(
                        top: 8,
                        left: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.7),
                            borderRadius: BorderRadius.circular(3),
                          ),
                          child: Text(
                            item['badge'],
                            style: const TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: Colors.white),
                          ),
                        ),
                      ),

                      // Centered White Circular Play Button
                      Center(
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white.withOpacity(0.25),
                            border: Border.all(color: Colors.white, width: 1.5),
                          ),
                          child: const Icon(Icons.play_arrow_rounded, size: 28, color: Colors.white),
                        ),
                      ),

                      // Info Icon & Timestamp at bottom
                      Positioned(
                        bottom: 12,
                        left: 8,
                        right: 8,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(Icons.info_outline, size: 14, color: Colors.white70),
                                const SizedBox(width: 6),
                                Text(
                                  item['timestamp'],
                                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.white),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            // Progress bar
                            ClipRRect(
                              borderRadius: BorderRadius.circular(2),
                              child: LinearProgressIndicator(
                                value: item['progress'],
                                backgroundColor: Colors.white24,
                                valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
                                minHeight: 3,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  /// "Today's Hot Movies" Row with star rating & Tomatometer score
  Widget _buildSectionRow({required String title, required List<Map<String, dynamic>> items}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title,
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white),
              ),
              TextButton(
                onPressed: () {},
                child: const Text('More', style: TextStyle(color: Color(0xFF00A2FF), fontSize: 13)),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 245,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: items.length,
            itemBuilder: (context, idx) {
              final item = items[idx];
              return Container(
                width: 140,
                margin: const EdgeInsets.only(right: 14),
                child: GestureDetector(
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => MovieDetailScreen(video: item)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Stack(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: Image.network(
                              item['poster'] ?? 'https://via.placeholder.com/140x200',
                              height: 195,
                              width: 140,
                              fit: BoxFit.cover,
                            ),
                          ),
                          Positioned(
                            top: 6,
                            left: 6,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                              decoration: BoxDecoration(
                                color: Colors.black.withOpacity(0.75),
                                borderRadius: BorderRadius.circular(3),
                              ),
                              child: Text(
                                idx % 2 == 0 ? '4K UHD' : 'Blu-ray',
                                style: const TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: Colors.white),
                              ),
                            ),
                          ),
                          // Star & Tomatometer score at bottom of poster
                          Positioned(
                            bottom: 6,
                            left: 6,
                            child: Row(
                              children: [
                                const Icon(Icons.star, size: 12, color: Colors.amber),
                                const SizedBox(width: 2),
                                Text(
                                  '${item['rating'] ?? 7.6}',
                                  style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.white),
                                ),
                                const SizedBox(width: 6),
                                const Text('🍅', style: TextStyle(fontSize: 10)),
                                const SizedBox(width: 2),
                                Text(
                                  '${(idx * 15 + 40) % 100}%',
                                  style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.white),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        item['title'] ?? 'Title',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.white),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
