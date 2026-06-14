import 'package:flutter/material.dart';

import '../config/aegis_config.dart';
import '../services/secret_store.dart';
import '../services/voice_trigger_service.dart';
import '../theme/aegis_theme.dart';
import 'decoy_settings_screen.dart';
import 'hidden_command_center.dart';
import 'pattern_activation_screen.dart';
import 'search_screen.dart';

/// The DECOY surface — a polished, working dark music app branded "Aegis".
/// Covert triggers hidden inside it:
///  • tap your chosen song the chosen number of times → command center
///  • long-press the "Aegis" title → covert pattern pad (silent activation)
///  • say your secret phrase → silent activation (voice service, always on)
class MusicHomeScreen extends StatefulWidget {
  const MusicHomeScreen({super.key});

  @override
  State<MusicHomeScreen> createState() => _MusicHomeScreenState();
}

class _MusicHomeScreenState extends State<MusicHomeScreen> {
  int _tapCount = 0;
  DateTime? _firstTap;
  int _triggerSong = 0;
  int _tapsNeeded = AegisConfig.tapsToReveal;
  int? _nowPlaying;

  @override
  void initState() {
    super.initState();
    _loadConfig();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      VoiceTriggerService.instance.start();
    });
  }

  Future<void> _loadConfig() async {
    final song = await SecretStore.instance.getTriggerSongIndex();
    final taps = await SecretStore.instance.getTapsToReveal();
    if (!mounted) return;
    setState(() {
      _triggerSong = song;
      _tapsNeeded = taps;
    });
  }

  void _play(int index) => setState(() => _nowPlaying = index);

  void _onSongTap(int index) {
    _play(index);
    if (index != _triggerSong) {
      _tapCount = 0;
      _firstTap = null;
      return;
    }
    final now = DateTime.now();
    if (_firstTap == null ||
        now.difference(_firstTap!).inMilliseconds > AegisConfig.tapWindowMs) {
      _firstTap = now;
      _tapCount = 1;
    } else {
      _tapCount++;
    }
    if (_tapCount >= _tapsNeeded) {
      _tapCount = 0;
      _firstTap = null;
      Navigator.push(context,
          MaterialPageRoute(builder: (_) => const HiddenCommandCenter()));
    }
  }

  void _open(Widget screen) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => screen));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(child: _header()),
            SliverToBoxAdapter(child: _searchBar()),
            SliverToBoxAdapter(child: _featured()),
            SliverToBoxAdapter(child: _recommended()),
            const SliverPadding(
              padding: EdgeInsets.fromLTRB(20, 24, 20, 8),
              sliver: SliverToBoxAdapter(
                child: Text("Recently played",
                    style:
                        TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
              ),
            ),
            SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, i) => _songTile(i),
                childCount: kDecoySongs.length,
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 100)),
          ],
        ),
      ),
      bottomNavigationBar: _nowPlayingBar(),
    );
  }

  Widget _header() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
      child: Row(
        children: [
          // Long-press the wordmark for the covert pattern pad.
          GestureDetector(
            onLongPress: () => _open(const PatternActivationScreen()),
            child: const Text("Aegis",
                style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1)),
          ),
          const Spacer(),
          _circleIcon(Icons.search, () => _open(const SearchScreen())),
          const SizedBox(width: 10),
          _circleIcon(Icons.settings_outlined,
              () => _open(const DecoySettingsScreen())),
        ],
      ),
    );
  }

  Widget _circleIcon(IconData i, VoidCallback onTap) => GestureDetector(
        onTap: onTap,
        child: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: AegisColors.surfaceHigh,
            shape: BoxShape.circle,
            border: Border.all(color: AegisColors.stroke),
          ),
          child: Icon(i, size: 20, color: AegisColors.platinum),
        ),
      );

  Widget _searchBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
      child: GestureDetector(
        onTap: () => _open(const SearchScreen()),
        child: Container(
          height: 46,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: AegisColors.surfaceHigh,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AegisColors.stroke),
          ),
          child: Row(
            children: const [
              Icon(Icons.search, color: AegisColors.muted, size: 20),
              SizedBox(width: 10),
              Text("What do you want to listen to?",
                  style: TextStyle(color: AegisColors.muted)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _featured() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      child: Container(
        height: 160,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF1E3A36), Color(0xFF101319)],
          ),
          border: Border.all(color: AegisColors.stroke),
        ),
        child: Stack(
          children: [
            Positioned(
              right: -10,
              bottom: -10,
              child: Icon(Icons.graphic_eq,
                  size: 140,
                  color: AegisColors.accent.withValues(alpha: 0.08)),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                        color: AegisColors.accent.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(20)),
                    child: const Text("DAILY MIX",
                        style: TextStyle(
                            color: AegisColors.accent,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1)),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text("Made for tonight",
                                style: TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.w700)),
                            SizedBox(height: 4),
                            Text("A calm blend to wind down",
                                style: TextStyle(color: AegisColors.muted)),
                          ],
                        ),
                      ),
                      GestureDetector(
                        onTap: () => _play(0),
                        child: Container(
                          width: 48,
                          height: 48,
                          decoration: const BoxDecoration(
                              color: AegisColors.accent,
                              shape: BoxShape.circle),
                          child: const Icon(Icons.play_arrow,
                              color: Color(0xFF03100E), size: 28),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _recommended() {
    final colors = [
      const Color(0xFF2A6F6A),
      const Color(0xFF3A4A6B),
      const Color(0xFF6B3A5A),
      const Color(0xFF5A6B3A),
      const Color(0xFF6B4A3A),
    ];
    final picks = [
      ("Chill Vibes", "Curated"),
      ("Deep Focus", "For work"),
      ("Evening Calm", "Unwind"),
      ("Top 50", "Global"),
      ("Fresh Finds", "New"),
    ];
    return Padding(
      padding: const EdgeInsets.only(top: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 20),
            child: Text("Recommended for you",
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 168,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              itemCount: picks.length,
              itemBuilder: (_, i) {
                return GestureDetector(
                  onTap: () => _play(i % kDecoySongs.length),
                  child: Container(
                    width: 130,
                    margin: const EdgeInsets.only(right: 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 130,
                          height: 120,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                colors[i % colors.length],
                                colors[i % colors.length]
                                    .withValues(alpha: 0.45),
                              ],
                            ),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Align(
                            alignment: Alignment.bottomRight,
                            child: Padding(
                              padding: EdgeInsets.all(8),
                              child: Icon(Icons.play_circle_fill,
                                  color: Colors.white70, size: 30),
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(picks[i].$1,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style:
                                const TextStyle(fontWeight: FontWeight.w600)),
                        Text(picks[i].$2,
                            style: const TextStyle(
                                color: AegisColors.muted, fontSize: 12)),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _songTile(int i) {
    final song = kDecoySongs[i];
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
    final playing = _nowPlaying == i;
    return InkWell(
      onTap: () => _onSongTap(i),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        child: Row(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    colors[i % colors.length],
                    colors[i % colors.length].withValues(alpha: 0.5)
                  ],
                ),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(playing ? Icons.equalizer : Icons.music_note,
                  color: Colors.white, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(song.title,
                      style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: playing
                              ? AegisColors.accent
                              : AegisColors.platinum)),
                  const SizedBox(height: 2),
                  Text(song.artist,
                      style: const TextStyle(
                          color: AegisColors.muted, fontSize: 13)),
                ],
              ),
            ),
            Text(song.duration,
                style: const TextStyle(color: AegisColors.muted, fontSize: 13)),
            IconButton(
              icon: const Icon(Icons.more_vert,
                  color: AegisColors.muted, size: 20),
              onPressed: () => _songSheet(song),
            ),
          ],
        ),
      ),
    );
  }

  void _songSheet(DecoySong song) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AegisColors.surface,
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.play_arrow),
              title: Text("Play ${song.title}"),
              onTap: () => Navigator.pop(context),
            ),
            const ListTile(
                leading: Icon(Icons.queue_music), title: Text("Add to queue")),
            const ListTile(
                leading: Icon(Icons.favorite_border),
                title: Text("Like")),
            const ListTile(
                leading: Icon(Icons.playlist_add),
                title: Text("Add to playlist")),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  Widget _nowPlayingBar() {
    final song = _nowPlaying == null ? null : kDecoySongs[_nowPlaying!];
    return Container(
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AegisColors.stroke)),
        color: AegisColors.surface,
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (song != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
                child: Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                          color: AegisColors.accentDim,
                          borderRadius: BorderRadius.circular(8)),
                      child: const Icon(Icons.equalizer,
                          color: Colors.white, size: 18),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(song.title,
                              style: const TextStyle(
                                  fontWeight: FontWeight.w600, fontSize: 13)),
                          Text(song.artist,
                              style: const TextStyle(
                                  color: AegisColors.muted, fontSize: 11)),
                        ],
                      ),
                    ),
                    const Icon(Icons.skip_previous, color: AegisColors.muted),
                    const SizedBox(width: 12),
                    const Icon(Icons.pause, color: AegisColors.platinum),
                    const SizedBox(width: 12),
                    const Icon(Icons.skip_next, color: AegisColors.muted),
                  ],
                ),
              ),
            _navBar(),
          ],
        ),
      ),
    );
  }

  Widget _navBar() {
    Widget item(IconData i, String l, bool active, VoidCallback onTap) =>
        GestureDetector(
          onTap: onTap,
          behavior: HitTestBehavior.opaque,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(i,
                  size: 22,
                  color: active ? AegisColors.accent : AegisColors.muted),
              const SizedBox(height: 3),
              Text(l,
                  style: TextStyle(
                      fontSize: 10,
                      color: active ? AegisColors.accent : AegisColors.muted)),
            ],
          ),
        );
    return Padding(
      padding: const EdgeInsets.fromLTRB(30, 8, 30, 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          item(Icons.home, "Home", true, () {}),
          item(Icons.search, "Search", false,
              () => _open(const SearchScreen())),
          item(Icons.library_music, "Library", false,
              () => _open(const SearchScreen())),
        ],
      ),
    );
  }
}
