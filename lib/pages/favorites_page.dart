import 'package:flutter/material.dart';
import 'audio_service_manager.dart';
import 'songs_page.dart';

// ========== FAVORITES PAGE ==========
class FavoritesPage extends StatefulWidget {
  const FavoritesPage({super.key});

  @override
  State<FavoritesPage> createState() => _FavoritesPageState();
}


class _FavoritesPageState extends State<FavoritesPage> {
  final AudioServiceManager _audioService = AudioServiceManager();
  int _selectedIndex = 0;

  final List<Song> _favoriteSongs = [
    Song(
      id: '1',
      title: "Guess I'll Never Know",
      artist: 'TrackTribe',
      imageUrl: 'https://via.placeholder.com/60',
      url: 'https://www.soundhelix.com/examples/mp3/SoundHelix-Song-1.mp3',
    ),
    Song(
      id: '2',
      title: 'Anxiety',
      artist: 'NEFFEX',
      imageUrl: 'https://via.placeholder.com/60',
      url: 'https://www.soundhelix.com/examples/mp3/SoundHelix-Song-2.mp3',
    ),
    Song(
      id: '3',
      title: 'As You Fade Away',
      artist: 'NEFFEX',
      imageUrl: 'https://via.placeholder.com/60',
      url: 'https://www.soundhelix.com/examples/mp3/SoundHelix-Song-3.mp3',
    ),
    Song(
      id: '4',
      title: 'Cattle',
      artist: 'Telecast8d',
      imageUrl: 'https://via.placeholder.com/60',
      url: 'https://www.soundhelix.com/examples/mp3/SoundHelix-Song-4.mp3',
    ),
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
            Expanded(
              child: _favoriteSongs.isEmpty
                  ? _buildEmptyState()
                  : _buildFavoritesList(),
            ),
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
          Text(
            'Favorites',
            style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: Colors.black),
          ),
          IconButton(
            onPressed: () {
              if (_favoriteSongs.isNotEmpty) {
                _audioService.setPlaylist(_favoriteSongs);
                _audioService.playSong(_favoriteSongs[0], index: 0);
              }
            },
            icon: Icon(Icons.play_circle_filled, color: Colors.red, size: 36),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: Color(0xFFF5F5F5),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Icon(Icons.search, color: Colors.grey[600], size: 22),
            const SizedBox(width: 12),
            Expanded(
              child: TextField(
                decoration: InputDecoration(
                  hintText: 'Find in favorites',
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

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.favorite_outline_rounded, size: 100, color: Colors.grey[300]),
          const SizedBox(height: 20),
          Text('No Favorite Songs', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.black)),
          const SizedBox(height: 8),
          Text('Songs you favorite will appear here', style: TextStyle(fontSize: 16, color: Colors.grey[600])),
        ],
      ),
    );
  }

  Widget _buildFavoritesList() {
    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      itemCount: _favoriteSongs.length,
      itemBuilder: (context, index) {
        return _buildSongItem(_favoriteSongs[index], index);
      },
    );
  }
  
  Widget _buildSongItem(Song song, int index) {
    return InkWell(
      onTap: () {
        _audioService.setPlaylist(_favoriteSongs);
        _audioService.playSong(song, index: index);
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                color: song.imageUrl.isEmpty ? Colors.grey[300] : null,
                borderRadius: BorderRadius.circular(8),
                image: song.imageUrl.isNotEmpty
                    ? DecorationImage(image: NetworkImage(song.imageUrl), fit: BoxFit.cover)
                    : null,
              ),
              child: song.imageUrl.isEmpty
                  ? Icon(Icons.music_note, color: Colors.grey[600], size: 30)
                  : null,
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    song.title,
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Colors.black),
                  ),
                  const SizedBox(height: 4),
                  Text(song.artist, style: TextStyle(fontSize: 14, color: Colors.grey[600])),
                ],
              ),
            ),
            IconButton(
              onPressed: () {
                setState(() => _favoriteSongs.remove(song));
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Removed from favorites'),
                    backgroundColor: Colors.red,
                    behavior: SnackBarBehavior.floating,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                );
              },
              icon: Icon(Icons.favorite, color: Colors.red),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomNavigation() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withValues(alpha: 0.1),
            blurRadius: 10,
            offset: Offset(0, -5),
          ),
        ],
      ),
      child: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: (index) {
          setState(() => _selectedIndex = index);
          if (index == 1) 
          {
            Navigator.pushNamed(context, '/playlists');
          }
          else if (index == 2) 
          {
            Navigator.pushNamed(context, '/songs');
          }
          else if (index == 3) 
          {
            Navigator.pushNamed(context, '/artists');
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
}
