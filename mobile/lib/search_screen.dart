import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'api_service.dart';
import 'movie_detail_screen.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  List<String> _history = [
    'Megamind',
    'The Maze Runner',
    'aliens',
    'marvel',
    'the taking of Deborah',
    'deborah',
    'kidnapping of Deborah',
    'The Royals'
  ];

  final List<String> _trends = [
    'Avengers: doomsday',
    'Harry Potter',
    'Spongebob squarepants',
    'Law & Order: Special Victims Unit',
    'Doomsday',
    'Jumanji',
    'werwulf',
    'How I met your mother',
    'Dune',
    'Frisco king',
  ];

  void _removeHistory(String item) {
    setState(() {
      _history.remove(item);
    });
  }

  void _executeSearch(String term) {
    _searchController.text = term;
    setState(() {
      _query = term;
      if (!_history.contains(term)) {
        _history.insert(0, term);
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final api = context.watch<ApiService>();

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: Container(
          height: 44,
          decoration: BoxDecoration(
            color: const Color(0xFF161622),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: Colors.white12),
          ),
          child: TextField(
            controller: _searchController,
            autofocus: true,
            style: const TextStyle(color: Colors.white, fontSize: 14),
            onChanged: (val) => setState(() => _query = val),
            decoration: InputDecoration(
              hintText: 'Search For Your Private Cinema',
              hintStyle: TextStyle(color: Colors.grey[500], fontSize: 13),
              prefixIcon: const Icon(Icons.search, color: Color(0xFFE50914), size: 20),
              suffixIcon: _query.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear, color: Colors.grey, size: 18),
                      onPressed: () {
                        _searchController.clear();
                        setState(() => _query = '');
                      },
                    )
                  : null,
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(vertical: 10),
            ),
          ),
        ),
      ),
      body: _query.isNotEmpty
          ? _buildSearchResults(api)
          : ListView(
              padding: const EdgeInsets.all(20),
              children: [
                // History Section
                if (_history.isNotEmpty) ...[
                  const Text('History', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white70)),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: _history.map((item) {
                      return GestureDetector(
                        onTap: () => _executeSearch(item),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: const Color(0xFF14141B),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: Colors.white12),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(item, style: const TextStyle(color: Colors.white, fontSize: 13)),
                              const SizedBox(width: 8),
                              GestureDetector(
                                onTap: () => _removeHistory(item),
                                child: const Icon(Icons.close, size: 14, color: Colors.grey),
                              ),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 32),
                ],

                // Trends Section
                const Text('Trends', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white70)),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 16,
                  runSpacing: 14,
                  children: _trends.map((trend) {
                    return InkWell(
                      onTap: () => _executeSearch(trend),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Text(
                          trend,
                          style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w500),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
    );
  }

  Widget _buildSearchResults(ApiService api) {
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: api.getVideos(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator(color: Color(0xFFE50914)));
        }

        final filtered = snapshot.data!.where((v) {
          final title = (v['title'] ?? '').toString().toLowerCase();
          return title.contains(_query.toLowerCase());
        }).toList();

        if (filtered.isEmpty) {
          return const Center(
            child: Text('No results found', style: TextStyle(color: Colors.grey, fontSize: 16)),
          );
        }

        return GridView.builder(
          padding: const EdgeInsets.all(16),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            childAspectRatio: 0.65,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
          ),
          itemCount: filtered.length,
          itemBuilder: (context, index) {
            final video = filtered[index];
            return GestureDetector(
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => MovieDetailScreen(video: video)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Image.network(
                        video['poster'] ?? 'https://via.placeholder.com/150x225',
                        fit: BoxFit.cover,
                        width: double.infinity,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    video['title'] ?? 'Title',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}
