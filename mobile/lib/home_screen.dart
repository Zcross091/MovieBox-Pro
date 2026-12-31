import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'api_service.dart';
import 'video_player_screen.dart';
import 'auth_provider.dart';
import 'dashboard_screen.dart';
import 'update_service.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<Map<String, dynamic>> _videos = [];
  bool _isLoading = true;
  int _currentNavIndex = 0;
  String _selectedGenre = 'All';
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();

  final List<String> _genres = ['All', 'Action', 'Sci-Fi', 'Drama', 'Comedy', 'VIP Only'];

  @override
  void initState() {
    super.initState();
    _loadVideos();
    _checkForUpdate();
  }

  Future<void> _checkForUpdate() async {
    await Future.delayed(const Duration(seconds: 2));
    if (!mounted) return;
    final update = await UpdateService().checkForUpdate();
    if (update != null && mounted) {
      showUpdateSheet(context, update);
    }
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
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  List<Map<String, dynamic>> get _filteredVideos {
    return _videos.where((v) {
      final matchesQuery = _searchQuery.isEmpty ||
          (v['title'] ?? '').toString().toLowerCase().contains(_searchQuery.toLowerCase());
      if (_selectedGenre == 'VIP Only') {
        return matchesQuery && (v['isVip'] == true);
      }
      return matchesQuery;
    }).toList();
  }

  List<Map<String, dynamic>> get _trendingVideos =>
      _videos.take(5).toList();

  List<Map<String, dynamic>> get _movieList =>
      _videos.where((v) => (v['type'] ?? 'movie') == 'movie').toList();

  List<Map<String, dynamic>> get _tvShowList =>
      _videos.where((v) => v['type'] == 'tv').toList();

  void _showSeasonEpisodePicker(Map<String, dynamic> show) {
    int selectedSeason = 1;
    int selectedEpisode = 1;

    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF14141D),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.network(
                          show['poster'] ?? 'https://via.placeholder.com/100x150',
                          width: 50,
                          height: 75,
                          fit: BoxFit.cover,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              show['title'] ?? 'TV Show',
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Select Season & Episode',
                              style: TextStyle(fontSize: 13, color: Colors.grey[400]),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  const Text('Season', style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Row(
                    children: List.generate(3, (i) {
                      final seasonNum = i + 1;
                      final isSel = selectedSeason == seasonNum;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text('Season $seasonNum'),
                          selected: isSel,
                          selectedColor: const Color(0xFFE50914),
                          onSelected: (_) => setModalState(() => selectedSeason = seasonNum),
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 16),
                  const Text('Episode', style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 50,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      itemCount: 10,
                      itemBuilder: (context, idx) {
                        final epNum = idx + 1;
                        final isSel = selectedEpisode == epNum;
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text('EP $epNum'),
                            selected: isSel,
                            selectedColor: const Color(0xFFE50914),
                            onSelected: (_) => setModalState(() => selectedEpisode = epNum),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFE50914),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      icon: const Icon(Icons.play_arrow, color: Colors.white),
                      label: Text(
                        'Play S$selectedSeason:E$selectedEpisode Now',
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                      ),
                      onPressed: () {
                        Navigator.pop(context);
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => VideoPlayerScreen(
                              videoId: '${show['id']}_s${selectedSeason}_e$selectedEpisode',
                              title: '${show['title']} - S$selectedSeason:E$selectedEpisode',
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final isVip = auth.user?['isVip'] == true;

    return Scaffold(
      backgroundColor: const Color(0xFF0B0B0E),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0B0B0E),
        elevation: 0,
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: const Color(0xFFE50914),
                borderRadius: BorderRadius.circular(6),
              ),
              child: const Icon(Icons.movie_filter, color: Colors.white, size: 20),
            ),
            const SizedBox(width: 10),
            const Text(
              'MovieBox',
              style: TextStyle(fontWeight: FontWeight.w900, fontSize: 20),
            ),
            const Text(
              ' PRO',
              style: TextStyle(fontWeight: FontWeight.w900, fontSize: 20, color: Color(0xFFE50914)),
            ),
          ],
        ),
        actions: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            margin: const EdgeInsets.only(right: 12),
            decoration: BoxDecoration(
              color: isVip ? const Color(0xFFFFB800).withOpacity(0.2) : Colors.grey.withOpacity(0.2),
              border: Border.all(
                color: isVip ? const Color(0xFFFFB800) : Colors.grey,
                width: 1,
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  isVip ? Icons.star : Icons.person,
                  size: 14,
                  color: isVip ? const Color(0xFFFFB800) : Colors.grey,
                ),
                const SizedBox(width: 4),
                Text(
                  isVip ? 'VIP ACTIVE' : 'FREE USER',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: isVip ? const Color(0xFFFFB800) : Colors.grey,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () => Navigator.pushNamed(context, '/dashboard'),
            tooltip: 'Settings & Dashboard',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFFE50914)))
          : IndexedStack(
              index: _currentNavIndex,
              children: [
                _buildHomeTab(),
                _buildCatalogTab(title: 'Movies', list: _movieList.isEmpty ? _videos : _movieList),
                _buildCatalogTab(title: 'TV Shows', list: _tvShowList.isEmpty ? _videos : _tvShowList, isTv: true),
                const DashboardScreen(),
              ],
            ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentNavIndex,
        onTap: (index) => setState(() => _currentNavIndex = index),
        selectedItemColor: const Color(0xFFE50914),
        unselectedItemColor: Colors.grey[600],
        backgroundColor: const Color(0xFF121217),
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home_filled), label: 'Home'),
          BottomNavigationBarItem(icon: Icon(Icons.local_movies), label: 'Movies'),
          BottomNavigationBarItem(icon: Icon(Icons.tv), label: 'TV Shows'),
          BottomNavigationBarItem(icon: Icon(Icons.tune), label: 'Settings'),
        ],
      ),
    );
  }

  Widget _buildHomeTab() {
    final featured = _videos.isNotEmpty ? _videos.first : null;

    return RefreshIndicator(
      onRefresh: _loadVideos,
      color: const Color(0xFFE50914),
      child: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          if (featured != null) _buildHeroBanner(featured),
          const SizedBox(height: 20),
          _buildSearchBar(),
          const SizedBox(height: 16),
          _buildGenreFilterChips(),
          const SizedBox(height: 24),
          _buildHorizontalRow(title: '🌟 Trending Movies & Shows', items: _trendingVideos),
          const SizedBox(height: 24),
          _buildHorizontalRow(title: '🎬 Recommended Movies', items: _movieList.isEmpty ? _videos : _movieList),
          const SizedBox(height: 24),
          _buildHorizontalRow(title: '📺 Binge-Worthy TV Shows', items: _tvShowList.isEmpty ? _videos : _tvShowList, isTv: true),
        ],
      ),
    );
  }

  Widget _buildHeroBanner(Map<String, dynamic> video) {
    return Stack(
      children: [
        Container(
          height: 320,
          width: double.infinity,
          decoration: BoxDecoration(
            image: DecorationImage(
              image: NetworkImage(video['backdrop'] ?? video['poster'] ?? 'https://via.placeholder.com/800x450'),
              fit: BoxFit.cover,
            ),
          ),
        ),
        Container(
          height: 320,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Colors.black.withOpacity(0.3),
                const Color(0xFF0B0B0E).withOpacity(0.7),
                const Color(0xFF0B0B0E),
              ],
            ),
          ),
        ),
        Positioned(
          bottom: 20,
          left: 20,
          right: 20,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE50914),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: const Text('FEATURED', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.amber.withOpacity(0.2),
                      border: Border.all(color: Colors.amber),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.star, size: 12, color: Colors.amber),
                        SizedBox(width: 4),
                        Text('8.8 IMDb', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.amber)),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                video['title'] ?? 'Featured Title',
                style: const TextStyle(fontSize: 26, fontWeight: FontWeight.black, color: Colors.white),
              ),
              const SizedBox(height: 6),
              Text(
                video['description'] ?? 'Stream in Full HD / 4K with signed token stream URLs.',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 13, color: Colors.white70),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFE50914),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    icon: const Icon(Icons.play_arrow_rounded, size: 24),
                    label: const Text('Play Now', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => VideoPlayerScreen(videoId: video['id'], title: video['title']),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: const BorderSide(color: Colors.white38),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    icon: const Icon(Icons.add),
                    label: const Text('My List'),
                    onPressed: () {},
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: TextField(
        controller: _searchController,
        style: const TextStyle(color: Colors.white),
        onChanged: (val) => setState(() => _searchQuery = val),
        decoration: InputDecoration(
          hintText: 'Search movies, TV shows, genres...',
          hintStyle: TextStyle(color: Colors.grey[500]),
          prefixIcon: const Icon(Icons.search, color: Color(0xFFE50914)),
          suffixIcon: _searchQuery.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.clear, color: Colors.grey),
                  onPressed: () {
                    _searchController.clear();
                    setState(() => _searchQuery = '');
                  },
                )
              : null,
          filled: true,
          fillColor: const Color(0xFF161622),
          contentPadding: const EdgeInsets.symmetric(vertical: 0),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
        ),
      ),
    );
  }

  Widget _buildGenreFilterChips() {
    return SizedBox(
      height: 38,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: _genres.length,
        itemBuilder: (context, index) {
          final genre = _genres[index];
          final isSel = _selectedGenre == genre;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: FilterChip(
              label: Text(genre),
              selected: isSel,
              onSelected: (_) => setState(() => _selectedGenre = genre),
              backgroundColor: const Color(0xFF161622),
              selectedColor: const Color(0xFFE50914),
              labelStyle: TextStyle(
                color: isSel ? Colors.white : Colors.grey[400],
                fontWeight: isSel ? FontWeight.bold : FontWeight.normal,
              ),
              checkmarkColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              side: BorderSide.none,
            ),
          );
        },
      ),
    );
  }

  Widget _buildHorizontalRow({
    required String title,
    required List<Map<String, dynamic>> items,
    bool isTv = false,
  }) {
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
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
              ),
              TextButton(
                onPressed: () {},
                child: const Text('See All', style: TextStyle(color: Color(0xFFE50914))),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 220,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: items.length,
            itemBuilder: (context, index) {
              final video = items[index];
              return Container(
                width: 135,
                margin: const EdgeInsets.only(right: 12),
                child: GestureDetector(
                  onTap: () {
                    if (isTv) {
                      _showSeasonEpisodePicker(video);
                    } else {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => VideoPlayerScreen(videoId: video['id'], title: video['title']),
                        ),
                      );
                    }
                  },
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Stack(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: Image.network(
                              video['poster'] ?? 'https://via.placeholder.com/135x190',
                              height: 175,
                              width: 135,
                              fit: BoxFit.cover,
                            ),
                          ),
                          Positioned(
                            top: 6,
                            right: 6,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: Colors.black.withOpacity(0.75),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: const Text(
                                '1080p',
                                style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: Colors.white),
                              ),
                            ),
                          ),
                          if (video['isVip'] == true)
                            Positioned(
                              top: 6,
                              left: 6,
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: Colors.amber.withOpacity(0.9),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: const Text(
                                  'VIP',
                                  style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: Colors.black),
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        video['title'] ?? 'Title',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.white),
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

  Widget _buildCatalogTab({required String title, required List<Map<String, dynamic>> list, bool isTv = false}) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: GridView.builder(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                childAspectRatio: 0.65,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
              ),
              itemCount: list.length,
              itemBuilder: (context, index) {
                final video = list[index];
                return GestureDetector(
                  onTap: () {
                    if (isTv) {
                      _showSeasonEpisodePicker(video);
                    } else {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => VideoPlayerScreen(videoId: video['id'], title: video['title']),
                        ),
                      );
                    }
                  },
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: Image.network(
                            video['poster'] ?? 'https://via.placeholder.com/150x225',
                            width: double.infinity,
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        video['title'] ?? 'Title',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.white),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
