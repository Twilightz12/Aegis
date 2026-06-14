import 'package:flutter/material.dart';
import '../config/aegis_config.dart';
import '../theme/aegis_theme.dart';

/// A working search screen for the decoy music app — filters the library live
/// as you type, with genre chips. Tapping a result just "plays" it.
class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _q = TextEditingController();
  String _query = "";

  static const _genres = [
    "Pop", "Lo-Fi", "Ambient", "Jazz", "Synthwave", "Indie", "Focus", "Chill"
  ];

  List<DecoySong> get _results {
    if (_query.trim().isEmpty) return const [];
    final q = _query.toLowerCase();
    return kDecoySongs
        .where((s) =>
            s.title.toLowerCase().contains(q) ||
            s.artist.toLowerCase().contains(q))
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final results = _results;
    return Scaffold(
      appBar: AppBar(
        title: const Text("Search"),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(64),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: TextField(
              controller: _q,
              autofocus: true,
              onChanged: (v) => setState(() => _query = v),
              decoration: InputDecoration(
                hintText: "Songs, artists, playlists",
                prefixIcon: const Icon(Icons.search, color: AegisColors.muted),
                suffixIcon: _query.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.close, color: AegisColors.muted),
                        onPressed: () => setState(() {
                          _q.clear();
                          _query = "";
                        }),
                      ),
              ),
            ),
          ),
        ),
      ),
      body: _query.isEmpty
          ? _browse()
          : results.isEmpty
              ? const Center(
                  child: Text("No results",
                      style: TextStyle(color: AegisColors.muted)))
              : ListView.builder(
                  itemCount: results.length,
                  itemBuilder: (_, i) => _resultTile(results[i]),
                ),
    );
  }

  Widget _browse() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text("Browse all",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          const SizedBox(height: 16),
          Expanded(
            child: GridView.count(
              crossAxisCount: 2,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.6,
              children: List.generate(_genres.length, (i) {
                final colors = [
                  const Color(0xFF2A6F6A),
                  const Color(0xFF3A4A6B),
                  const Color(0xFF6B3A5A),
                  const Color(0xFF5A6B3A),
                  const Color(0xFF6B4A3A),
                  const Color(0xFF3A5A6B),
                  const Color(0xFF4A3A6B),
                  const Color(0xFF6B5A3A),
                ];
                return Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: colors[i % colors.length],
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(_genres[i],
                      style: const TextStyle(
                          fontWeight: FontWeight.w700, fontSize: 16)),
                );
              }),
            ),
          ),
        ],
      ),
    );
  }

  Widget _resultTile(DecoySong s) => ListTile(
        leading: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
              color: AegisColors.surfaceHigh,
              borderRadius: BorderRadius.circular(8)),
          child: const Icon(Icons.music_note, color: AegisColors.muted),
        ),
        title: Text(s.title),
        subtitle: Text(s.artist,
            style: const TextStyle(color: AegisColors.muted)),
        trailing: Text(s.duration,
            style: const TextStyle(color: AegisColors.muted)),
        onTap: () => ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text("Playing ${s.title}"),
            duration: const Duration(milliseconds: 800))),
      );
}
