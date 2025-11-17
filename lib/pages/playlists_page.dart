
import 'package:flutter/material.dart';
import 'audio_service_manager.dart';
import 'songs_page.dart';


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

class PlaylistsPage extends StatefulWidget {
  const PlaylistsPage({super.key});

  @override
  State<PlaylistsPage> createState() => _PlaylistsPageState();
}




class _PlaylistsPageState extends State<PlaylistsPage> {
  // ignore: unused_field
  final AudioServiceManager _audioService = AudioServiceManager();
  int _selectedIndex = 1;

  final List<Playlist> _playlists = [
    Playlist(name: 'My Favorites', songCount: 24, imageUrl: '', color: Colors.purple),
    Playlist(name: 'Workout Mix', songCount: 18, imageUrl: '', color: Colors.orange),
    Playlist(name: 'Chill Vibes', songCount: 32, imageUrl: '', color: Colors.blue),
    Playlist(name: 'Road Trip', songCount: 45, imageUrl: '', color: Colors.green),
    Playlist(name: 'Party Time', songCount: 28, imageUrl: '', color: Colors.pink),
    Playlist(name: 'Focus Music', songCount: 15, imageUrl: '', color: Colors.teal),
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
            Expanded(child: _buildPlaylistsGrid()),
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
      floatingActionButton: FloatingActionButton(
        onPressed: _showCreatePlaylistDialog,
        backgroundColor: Colors.red,
        child: Icon(Icons.add_rounded, size: 32),
      ),
    );
  }




  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text('Playlists', style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: Colors.black)),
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
                  hintText: 'Find in playlists',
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

  Widget _buildPlaylistsGrid() {
    return GridView.builder(
      padding: const EdgeInsets.all(20),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 16,
        mainAxisSpacing: 16,
        childAspectRatio: 0.85,
      ),
      itemCount: _playlists.length,
      itemBuilder: (context, index) => _buildPlaylistCard(_playlists[index]),
    );
  }

  Widget _buildPlaylistCard(Playlist playlist) {
    return InkWell(
      onTap: () => _showPlaylistDetails(playlist),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.grey.withValues(alpha: 0.15),
              blurRadius: 10,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [playlist.color, playlist.color.withValues(alpha: 0.7)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
                ),
                child: Center(
                  child: Icon(Icons.playlist_play_rounded, size: 60, color: Colors.white.withValues(alpha: 0.7)),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    playlist.name,
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text('${playlist.songCount} songs', style: TextStyle(fontSize: 13, color: Colors.grey[600])),
                ],
              ),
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
        boxShadow: [BoxShadow(color: Colors.grey.withValues(alpha: 0.1), blurRadius: 10, offset: Offset(0, -5))],
      ),
      child: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: (index) {
          setState(() => _selectedIndex = index);
          if (index == 0)
           {
            Navigator.pushNamed(context, '/favorites');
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

  void _showCreatePlaylistDialog() {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('Create Playlist', style: TextStyle(fontWeight: FontWeight.bold)),
        content: TextField(
          controller: controller,
          decoration: InputDecoration(
            hintText: 'Playlist name',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          ),
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel', style: TextStyle(color: Colors.grey[700])),
          ),
          ElevatedButton(
            onPressed: () {
              if (controller.text.isNotEmpty) {
                setState(() {
                  _playlists.add(
                    Playlist(
                      name: controller.text,
                      songCount: 0,
                      imageUrl: '',
                      color: Colors.primaries[_playlists.length % Colors.primaries.length],
                    ),
                  );
                });
                Navigator.pop(context);
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: Text('Create'),
          ),
        ],
      ),
    );
  }

  void _showPlaylistDetails(Playlist playlist) {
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
              Container(
                width: 150,
                height: 150,
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: [playlist.color, playlist.color.withValues(alpha: 0.7)]),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(Icons.playlist_play_rounded, size: 80, color: Colors.white.withValues(alpha:0.7)),
              ),
              const SizedBox(height: 20),
              Text(playlist.name, style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.black)),
              Text('${playlist.songCount} songs', style: TextStyle(fontSize: 16, color: Colors.grey[600])),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  ElevatedButton.icon(
                    onPressed: () {},
                    icon: Icon(Icons.play_arrow_rounded),
                    label: Text('Play'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red,
                      padding: EdgeInsets.symmetric(horizontal: 32, vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed: () {},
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
