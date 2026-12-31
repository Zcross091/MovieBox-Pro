import 'dart:ui';
import 'package:flutter/material.dart';
import 'video_player_screen.dart';

class MovieDetailScreen extends StatelessWidget {
  final Map<String, dynamic> video;

  const MovieDetailScreen({super.key, required this.video});

  @override
  Widget build(BuildContext context) {
    final title = video['title'] ?? 'Home Alone 2 Lost in New York';
    final year = video['year'] ?? 1992;
    final rating = video['rating'] ?? 6.9;
    final poster = video['poster'] ?? 'https://images.unsplash.com/photo-1534447677768-be436bb09401?w=500&q=80';
    final backdrop = video['backdrop'] ?? poster;
    final description = video['description'] ??
        'One year after Kevin was left home alone and had to defeat a pair of bumbling burglars, he accidentally finds himself in New York City, and the same criminals are not far behind.';

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // Blurred Backdrop Image
          Positioned.fill(
            child: Stack(
              children: [
                Image.network(
                  backdrop,
                  fit: BoxFit.cover,
                  width: double.infinity,
                  height: double.infinity,
                ),
                BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 30, sigmaY: 30),
                  child: Container(
                    color: Colors.black.withOpacity(0.75),
                  ),
                ),
              ],
            ),
          ),

          // Content Scroll
          SafeArea(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              children: [
                // Navigation Top Row
                Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
                      onPressed: () => Navigator.pop(context),
                    ),
                    const Spacer(),
                    IconButton(
                      icon: const Icon(Icons.search, color: Colors.white, size: 26),
                      onPressed: () {},
                    ),
                    IconButton(
                      icon: const Icon(Icons.menu, color: Colors.white, size: 26),
                      onPressed: () {},
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                // Main Info Section (Poster + Title + Details)
                LayoutBuilder(
                  builder: (context, constraints) {
                    final isDesktop = constraints.maxWidth > 700;
                    return Flex(
                      direction: isDesktop ? Axis.horizontal : Axis.vertical,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (!isDesktop) ...[
                          // Title Header on Mobile
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.baseline,
                            textBaseline: TextBaseline.alphabetic,
                            children: [
                              Expanded(
                                child: Text(
                                  title,
                                  style: const TextStyle(
                                    fontSize: 28,
                                    fontWeight: FontWeight.w900,
                                    color: Colors.white,
                                    height: 1.1,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                '$year',
                                style: const TextStyle(fontSize: 18, color: Colors.white60),
                              ),
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF00A2FF),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: const Text(
                                  'en',
                                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.white),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 20),
                        ],

                        // Poster Image
                        ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: Image.network(
                            poster,
                            width: isDesktop ? 260 : double.infinity,
                            height: isDesktop ? 390 : 380,
                            fit: BoxFit.cover,
                          ),
                        ),

                        if (isDesktop) const SizedBox(width: 32) else const SizedBox(height: 24),

                        // Title & Details Block
                        Expanded(
                          flex: isDesktop ? 1 : 0,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (isDesktop) ...[
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.baseline,
                                  textBaseline: TextBaseline.alphabetic,
                                  children: [
                                    Expanded(
                                      child: Text(
                                        title,
                                        style: const TextStyle(
                                          fontSize: 36,
                                          fontWeight: FontWeight.w900,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Text(
                                      '$year',
                                      style: const TextStyle(fontSize: 22, color: Colors.white60),
                                    ),
                                    const SizedBox(width: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFF00A2FF),
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      child: const Text('en', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white)),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 20),
                              ],

                              // Red Action Button: CONTINUE / PLAY
                              Row(
                                children: [
                                  Expanded(
                                    child: ElevatedButton.icon(
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: const Color(0xFFE50914),
                                        foregroundColor: Colors.white,
                                        padding: const EdgeInsets.symmetric(vertical: 16),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(30),
                                        ),
                                      ),
                                      icon: const Icon(Icons.play_arrow, size: 28),
                                      label: const Text(
                                        'CONTINUE 49:24',
                                        style: TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w900,
                                          letterSpacing: 0.5,
                                        ),
                                      ),
                                      onPressed: () {
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (_) => VideoPlayerScreen(
                                              videoId: video['id'],
                                              title: title,
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Container(
                                    decoration: const BoxDecoration(
                                      color: Colors.white12,
                                      shape: BoxShape.circle,
                                    ),
                                    child: IconButton(
                                      icon: const Icon(Icons.access_time, color: Colors.white),
                                      onPressed: () {},
                                    ),
                                  ),
                                ],
                              ),

                              const SizedBox(height: 20),

                              // Format Badges Row (4K HDR, 4K UHD, Blu-ray, ENG)
                              Row(
                                children: [
                                  _buildFormatBadge('4K HDR'),
                                  const SizedBox(width: 8),
                                  _buildFormatBadge('4K UHD'),
                                  const SizedBox(width: 8),
                                  _buildFormatBadge('Blu-ray'),
                                  const SizedBox(width: 8),
                                  _buildFormatBadge('ENG))'),
                                ],
                              ),

                              const SizedBox(height: 24),

                              // Ratings Row (IMDb, Tomatometer, Audience Score)
                              Row(
                                children: [
                                  _buildRatingBox(
                                    icon: Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFF5C518),
                                        borderRadius: BorderRadius.circular(3),
                                      ),
                                      child: const Text('IMDb', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.black)),
                                    ),
                                    score: '$rating',
                                    label: 'IMDb Rating',
                                  ),
                                  const SizedBox(width: 24),
                                  _buildRatingBox(
                                    icon: const Text('🍅', style: TextStyle(fontSize: 18)),
                                    score: '35%',
                                    label: 'TOMATOMETER\n57 Reviews',
                                  ),
                                  const SizedBox(width: 24),
                                  _buildRatingBox(
                                    icon: const Text('🍿', style: TextStyle(fontSize: 18)),
                                    score: '63%',
                                    label: 'AUDIENCE SCORE\n0 Reviews',
                                  ),
                                ],
                              ),

                              const SizedBox(height: 20),

                              // Metadata
                              const Text('120 minutes', style: TextStyle(color: Colors.white70, fontSize: 14)),
                              const SizedBox(height: 4),
                              const Text('PG', style: TextStyle(color: Colors.white70, fontSize: 14)),
                              const SizedBox(height: 4),
                              const Text(
                                'ADVENTURE, CHRISTMAS, COMEDY, CRIME',
                                style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold),
                              ),

                              const SizedBox(height: 16),

                              // Description
                              Text(
                                description,
                                style: const TextStyle(color: Colors.white70, fontSize: 14, height: 1.5),
                              ),
                            ],
                          ),
                        ),
                      ],
                    );
                  },
                ),

                const SizedBox(height: 32),

                // Action Bar Row (Like, Dislike, Favorite, List, Download, Comments)
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  decoration: const BoxDecoration(
                    border: Border(
                      top: BorderSide(color: Colors.white12),
                      bottom: BorderSide(color: Colors.white12),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _buildActionButton(Icons.thumb_up_outlined, '2114'),
                      _buildActionButton(Icons.thumb_down_outlined, '159'),
                      _buildActionButton(Icons.favorite_border, 'Favorite'),
                      _buildActionButton(Icons.playlist_add, 'List'),
                      _buildActionButton(Icons.download_outlined, 'Download'),
                      _buildActionButton(Icons.chat_bubble_outline, '35'),
                    ],
                  ),
                ),

                const SizedBox(height: 32),

                // Cast & Crew Row
                const Text('Cast & Directors', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
                const SizedBox(height: 16),
                SizedBox(
                  height: 110,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      _buildCastAvatar('Andrew Adamson', 'director'),
                      _buildCastAvatar('Vicky Jenson', 'director'),
                      _buildCastAvatar('William Steig', 'writer'),
                      _buildCastAvatar('Ted Elliott', 'writer'),
                      _buildCastAvatar('Terry Rossio', 'writer'),
                    ],
                  ),
                ),

                const SizedBox(height: 32),

                // Trailers Row
                const Text('Trailers', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
                const SizedBox(height: 16),
                SizedBox(
                  height: 120,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount: 3,
                    itemBuilder: (context, index) {
                      return Container(
                        width: 180,
                        margin: const EdgeInsets.only(right: 16),
                        decoration: BoxDecoration(
                          color: const Color(0xFF181824),
                          borderRadius: BorderRadius.circular(10),
                          image: DecorationImage(
                            image: NetworkImage(backdrop),
                            fit: BoxFit.cover,
                            colorFilter: ColorFilter.mode(Colors.black.withOpacity(0.4), BlendMode.darken),
                          ),
                        ),
                        child: const Center(
                          child: Icon(Icons.play_circle_outline, size: 44, color: Colors.white),
                        ),
                      );
                    },
                  ),
                ),

                const SizedBox(height: 40),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFormatBadge(String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white12,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: Colors.white24),
      ),
      child: Text(
        label,
        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.white),
      ),
    );
  }

  Widget _buildRatingBox({required Widget icon, required String score, required String label}) {
    return Row(
      children: [
        icon,
        const SizedBox(width: 8),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(score, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
            Text(label, style: const TextStyle(fontSize: 9, color: Colors.white54, height: 1.1)),
          ],
        ),
      ],
    );
  }

  Widget _buildActionButton(IconData icon, String label) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: Colors.white70, size: 22),
        const SizedBox(height: 4),
        Text(label, style: const TextStyle(fontSize: 11, color: Colors.white60)),
      ],
    );
  }

  Widget _buildCastAvatar(String name, String role) {
    final initials = name.split(' ').map((e) => e.isNotEmpty ? e[0] : '').take(2).join();

    return Container(
      margin: const EdgeInsets.only(right: 20),
      child: Column(
        children: [
          CircleAvatar(
            radius: 30,
            backgroundColor: const Color(0xFF222230),
            child: Text(initials, style: const TextStyle(color: Colors.white70, fontWeight: FontWeight.bold)),
          ),
          const SizedBox(height: 6),
          Text(name, style: const TextStyle(fontSize: 12, color: Colors.white)),
          Text(role, style: const TextStyle(fontSize: 10, color: Colors.white54)),
        ],
      ),
    );
  }
}
