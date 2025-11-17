import 'package:flutter/material.dart';
import 'audio_service_manager.dart';
import 'songs_page.dart';

class ArtistsPage extends StatefulWidget {
  const ArtistsPage({super.key});

  @override
  State<ArtistsPage> createState() => _ArtistsPageState();
}

class _ArtistsPageState extends State<ArtistsPage> {
  final AudioServiceManager _audioService = AudioServiceManager();
  int _selectedIndex = 3;

  final List<Artist> _artists = [
    Artist(name: 'NEFFEX', songCount: 45, imageUrl: ''),
    Artist(name: 'TrackTribe', songCount: 12, imageUrl: ''),
    Artist(name: 'Telecast8d', songCount: 8, imageUrl: ''),
    Artist(name: 'Vans in Japan', songCount: 15, imageUrl: ''),
    Artist(name: 'Unknown Artist', songCount: 23, imageUrl: ''),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            BluetoothStatusBar(),
            _buildSearchBar(),
            Expanded(child: _buildArtistsList()),
            NowPlayingBar(
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => FullPlayerPage()),
                );
              },
            ),
            _buildBottomNavigation(),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text('Artists', style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: Colors.black)),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(color: Color(0xFFF5F5F5), borderRadius: BorderRadius.circular(12)),
        child: Row(
          children: [
            Icon(Icons.search, color: Colors.grey[600], size: 22),
            const SizedBox(width: 12),
            Expanded(
              child: TextField(
                decoration: InputDecoration(
                  hintText: 'Find in artists',
                  hintStyle: TextStyle(color: Colors.grey[600]),
                  border: InputBorder.none,
                ),
                style: TextStyle(fontSize: 16),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildArtistsList() {
    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      itemCount: _artists.length,
      itemBuilder: (context, index) => _buildArtistItem(_artists[index]),
    );
  }

  Widget _buildArtistItem(Artist artist) {
    return InkWell(
      onTap: () => _showArtistDetails(artist),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: [
            CircleAvatar(
              radius: 30,
              backgroundColor: Colors.primaries[artist.name.hashCode % Colors.primaries.length],
              child: Text(
                artist.name[0].toUpperCase(),
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(artist.name, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Colors.black)),
                  const SizedBox(height: 4),
                  Text('${artist.songCount} songs', style: TextStyle(fontSize: 14, color: Colors.grey[600])),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: Colors.grey[400]),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomNavigation() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [BoxShadow(color: Colors.grey.withValues(alpha: 0.1), blurRadius: 10, offset: Offset(0, -5))],
      ),
      child: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: (index) {
          setState(() => _selectedIndex = index);
          if (index == 0) {
            Navigator.pushNamed(context, '/favorites');
          } else if (index == 1) {
            Navigator.pushNamed(context, '/artists');
          } else if (index == 2) {
            Navigator.pushNamed(context, '/songs');
          }
        },
        type: BottomNavigationBarType.fixed,
        backgroundColor: Colors.white,
        selectedItemColor: Colors.red,
        unselectedItemColor: Colors.grey[600],
        items: [
          BottomNavigationBarItem(
            icon: Icon(Icons.favorite_outline_rounded, size: 26),
            activeIcon: Icon(Icons.favorite_rounded, size: 26),
            label: 'Favorites',
          ),
          BottomNavigationBarItem(icon: Icon(Icons.playlist_play_rounded, size: 28), label: 'Playlists'),
          BottomNavigationBarItem(icon: Icon(Icons.music_note_rounded, size: 26), label: 'Songs'),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_outline_rounded, size: 26),
            activeIcon: Icon(Icons.person_rounded, size: 26),
            label: 'Artists',
          ),
        ],
      ),
    );
  }

  void _showArtistDetails(Artist artist) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      isScrollControlled: true,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.7,
        minChildSize: 0.5,
        maxChildSize: 0.9,
        expand: false,
        builder: (context, scrollController) => Container(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(2)),
              ),
              const SizedBox(height: 20),
              CircleAvatar(
                radius: 60,
                backgroundColor: Colors.primaries[artist.name.hashCode % Colors.primaries.length],
                child: Text(
                  artist.name[0].toUpperCase(),
                  style: TextStyle(fontSize: 48, fontWeight: FontWeight.bold, color: Colors.white),
                ),
              ),
              const SizedBox(height: 20),
              Text(artist.name, style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.black)),
              Text('${artist.songCount} songs', style: TextStyle(fontSize: 16, color: Colors.grey[600])),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  ElevatedButton.icon(
                    onPressed: () {
                      Navigator.pop(context);
                      final artistSongs = _audioService.playlist
                          .where((s) => s.artist == artist.name)
                          .toList();
                      if (artistSongs.isNotEmpty) {
                        _audioService.setPlaylist(artistSongs);
                        _audioService.playSong(artistSongs[0], index: 0);
                      }
                    },
                    icon: Icon(Icons.play_arrow_rounded),
                    label: Text('Play'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red,
                      padding: EdgeInsets.symmetric(horizontal: 32, vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed: () {
                      Navigator.pop(context);
                      final artistSongs = _audioService.playlist
                          .where((s) => s.artist == artist.name)
                          .toList();
                      if (artistSongs.isNotEmpty) {
                        artistSongs.shuffle();
                        _audioService.setPlaylist(artistSongs);
                        _audioService.playSong(artistSongs[0], index: 0);
                      }
                    },
                    icon: Icon(Icons.shuffle_rounded),
                    label: Text('Shuffle'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.black,
                      padding: EdgeInsets.symmetric(horizontal: 32, vertical: 12),
                      side: BorderSide(color: Colors.grey[400]!),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Models
class Playlist {
  final String name;
  final int songCount;
  final String imageUrl;
  final Color color;

  Playlist({
    required this.name,
    required this.songCount,
    required this.imageUrl,
    required this.color,
  });
}

class Artist {
  final String name;
  final int songCount;
  final String imageUrl;

  Artist({
    required this.name,
    required this.songCount,
    required this.imageUrl,
  });
}
