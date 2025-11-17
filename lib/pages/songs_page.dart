import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import 'dart:math' as math;
import 'audio_service_manager.dart'; // Import the audio service

class SongsPage extends StatefulWidget {
  const SongsPage({super.key});

  @override
  State<SongsPage> createState() => _SongsPageState();
}

class _SongsPageState extends State<SongsPage> {
  final DatabaseReference _databaseRef = FirebaseDatabase.instance.ref();
  final AudioServiceManager _audioService = AudioServiceManager();
  
  int _selectedIndex = 2;
  List<Song> _songs = [];
  List<Song> _filteredSongs = [];
  Set<String> _likedSongs = {};
  
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _audioService.initialize();
    _loadSongsFromFirebase();
    _loadUserPreferences();
    _searchController.addListener(_filterSongs);
  }

  Future<void> _loadSongsFromFirebase() async {
    try {
      _databaseRef.child('songs').onValue.listen((event) {
        if (event.snapshot.value != null) {
          final data = (event.snapshot.value ?? {}) as Map<dynamic, dynamic>;
          List<Song> loadedSongs = [];
          
          data.forEach((key, value) {
            loadedSongs.add(Song(
              id: key,
              title: value['title'] ?? 'Unknown',
              artist: value['artist'] ?? 'Unknown Artist',
              imageUrl: value['imageUrl'] ?? '',
              duration: value['duration'] ?? '0:00',
              url: value['url'] ?? '',
            ));
          });

          setState(() {
            _songs = loadedSongs;
            _filteredSongs = loadedSongs;
          });
          _audioService.setPlaylist(_songs);
        } else {
          _loadDefaultSongs();
        }
      });
    } catch (e) {
      debugPrint('Error loading songs: $e');
      _loadDefaultSongs();
    }
  }

  void _loadDefaultSongs() {
    setState(() {
      _songs = [
        Song(
          id: '1',
          title: "Guess I'll Never Know",
          artist: 'TrackTribe',
          imageUrl: 'https://via.placeholder.com/60',
          duration: '3:45',
          url: 'https://www.soundhelix.com/examples/mp3/SoundHelix-Song-1.mp3',
        ),
        Song(
          id: '2',
          title: 'Memories',
          artist: 'Unknown',
          imageUrl: '',
          duration: '4:12',
          url: 'https://www.soundhelix.com/examples/mp3/SoundHelix-Song-2.mp3',
        ),
        Song(
          id: '3',
          title: 'Anxiety',
          artist: 'NEFFEX',
          imageUrl: 'https://via.placeholder.com/60',
          duration: '2:58',
          url: 'https://www.soundhelix.com/examples/mp3/SoundHelix-Song-3.mp3',
        ),
        Song(
          id: '4',
          title: 'As You Fade Away',
          artist: 'NEFFEX',
          imageUrl: 'https://via.placeholder.com/60',
          duration: '3:22',
          url: 'https://www.soundhelix.com/examples/mp3/SoundHelix-Song-4.mp3',
        ),
        Song(
          id: '5',
          title: 'Cattle',
          artist: 'Telecast8d',
          imageUrl: 'https://via.placeholder.com/60',
          duration: '3:01',
          url: 'https://www.soundhelix.com/examples/mp3/SoundHelix-Song-5.mp3',
        ),
      ];
      _filteredSongs = _songs;
    });
    _audioService.setPlaylist(_songs);
  }

  Future<void> _loadUserPreferences() async {
    try {
      _databaseRef.child('userPreferences/likedSongs').onValue.listen((event) {
        if (event.snapshot.value != null) {
          final data = event.snapshot.value as List<dynamic>;
          setState(() {
            _likedSongs = data.map((e) => e.toString()).toSet();
          });
        }
      });
    } catch (e) {
      debugPrint('Error loading user preferences: $e');
    }
  }

  void _filterSongs() {
    final query = _searchController.text.toLowerCase();
    setState(() {
      _filteredSongs = _songs.where((song) {
        return song.title.toLowerCase().contains(query) ||
               song.artist.toLowerCase().contains(query);
      }).toList();
    });
  }

  Future<void> _toggleLike(Song song) async {
    setState(() {
      if (_likedSongs.contains(song.id)) {
        _likedSongs.remove(song.id);
      } else {
        _likedSongs.add(song.id);
      }
    });

    try {
      await _databaseRef.child('userPreferences/likedSongs').set(_likedSongs.toList());
      _showSnackBar(_likedSongs.contains(song.id) 
          ? 'Added to liked songs' 
          : 'Removed from liked songs');
    } catch (e) {
      debugPrint('Error updating liked songs: $e');
    }
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        duration: Duration(seconds: 2),
      ),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFF8F9FA), Colors.white],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              _buildHeader(),
              BluetoothStatusBar(),
              _buildSearchBar(),
              _buildActionButtons(),
              Expanded(child: _buildSongsList()),
              NowPlayingBar(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => FullPlayerPage(),
                    ),
                  );
                },
              ),
              _buildBottomNavigation(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF667eea), Color(0xFF764ba2)],
        ),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(30),
          bottomRight: Radius.circular(30),
        ),
        boxShadow: [
          BoxShadow(
            color: Color(0xFF667eea).withValues(alpha:0.3),
            blurRadius: 20,
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'My Music',
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              SizedBox(height: 5),
              Text(
                '${_songs.length} songs available',
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.white.withValues(alpha :0.8),
                ),
              ),
            ],
          ),
          Container(
            padding: EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha:0.2),
              borderRadius: BorderRadius.circular(15),
            ),
            child: Icon(Icons.library_music_rounded, color: Colors.white, size: 30),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.grey.withValues(alpha: 0.1),
              blurRadius: 10,
              offset: Offset(0, 5),
            ),
          ],
        ),
        child: Row(
          children: [
            Icon(Icons.search, color: Color(0xFF667eea), size: 24),
            const SizedBox(width: 12),
            Expanded(
              child: TextField(
                controller: _searchController,
                decoration: InputDecoration(
                  hintText: 'Search songs, artists...',
                  hintStyle: TextStyle(color: Colors.grey[400]),
                  border: InputBorder.none,
                ),
                style: TextStyle(fontSize: 16),
              ),
            ),
            if (_searchController.text.isNotEmpty)
              IconButton(
                onPressed: () => _searchController.clear(),
                icon: Icon(Icons.clear, color: Colors.grey[400]),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionButtons() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      child: Row(
        children: [
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFF667eea), Color(0xFF764ba2)],
                ),
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Color(0xFF667eea).withValues(alpha:0.3),
                    blurRadius: 10,
                    offset: Offset(0, 5),
                  ),
                ],
              ),
              child: ElevatedButton.icon(
                onPressed: () {
                  if (_filteredSongs.isNotEmpty) {
                    _audioService.setPlaylist(_filteredSongs);
                    _audioService.playSong(_filteredSongs[0], index: 0);
                  }
                },
                icon: Icon(Icons.play_arrow_rounded, size: 24),
                label: Text('Play All', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  foregroundColor: Colors.white,
                  padding: EdgeInsets.symmetric(vertical: 16),
                  elevation: 0,
                  shadowColor: Colors.transparent,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFFf093fb), Color(0xFFf5576c)],
                ),
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Color(0xFFf093fb).withValues(alpha: 0.3),
                    blurRadius: 10,
                    offset: Offset(0, 5),
                  ),
                ],
              ),
              child: ElevatedButton.icon(
                onPressed: () {
                  if (_filteredSongs.isNotEmpty) {
                    final random = math.Random();
                    final randomIndex = random.nextInt(_filteredSongs.length);
                    _audioService.setPlaylist(_filteredSongs);
                    _audioService.playSong(_filteredSongs[randomIndex], index: randomIndex);
                  }
                },
                icon: Icon(Icons.shuffle_rounded, size: 24),
                label: Text('Shuffle', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  foregroundColor: Colors.white,
                  padding: EdgeInsets.symmetric(vertical: 16),
                  elevation: 0,
                  shadowColor: Colors.transparent,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSongsList() {
    if (_filteredSongs.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.music_off_rounded, size: 80, color: Colors.grey[300]),
            SizedBox(height: 20),
            Text('No songs found', style: TextStyle(fontSize: 18, color: Colors.grey[600], fontWeight: FontWeight.w600)),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      itemCount: _filteredSongs.length,
      itemBuilder: (context, index) {
        return _buildSongItem(_filteredSongs[index], index);
      },
    );
  }

  Widget _buildSongItem(Song song, int index) {
    final isLiked = _likedSongs.contains(song.id);
    
    return Container(
      margin: EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withValues(alpha: 0.1),
            blurRadius: 8,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: InkWell(
        onTap: () {
          _audioService.setPlaylist(_filteredSongs);
          _audioService.playSong(song, index: index);
        },
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Hero(
                tag: 'song_${song.id}',
                child: Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    gradient: song.imageUrl.isEmpty
                        ? LinearGradient(colors: [Color(0xFF667eea), Color(0xFF764ba2)])
                        : null,
                    borderRadius: BorderRadius.circular(12),
                    image: song.imageUrl.isNotEmpty
                        ? DecorationImage(image: NetworkImage(song.imageUrl), fit: BoxFit.cover)
                        : null,
                  ),
                  child: song.imageUrl.isEmpty
                      ? Icon(Icons.music_note, color: Colors.white, size: 30)
                      : null,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      song.title,
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF2D3748)),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Text(song.artist, style: TextStyle(fontSize: 14, color: Colors.grey[600])),
                        if (song.duration.isNotEmpty) ...[
                          Text(' • ', style: TextStyle(color: Colors.grey[400])),
                          Text(song.duration, style: TextStyle(fontSize: 13, color: Colors.grey[500])),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: () => _toggleLike(song),
                icon: Icon(
                  isLiked ? Icons.favorite : Icons.favorite_border,
                  color: isLiked ? Colors.red : Colors.grey[600],
                  size: 24,
                ),
              ),
              IconButton(
                onPressed: () => _showSongOptions(song),
                icon: Icon(Icons.more_vert_rounded, color: Color(0xFF667eea)),
              ),
            ],
          ),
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
            blurRadius: 20,
            offset: Offset(0, -5),
          ),
        ],
      ),
      child: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: (index) {
          setState(() => _selectedIndex = index);
          if  (index == 0) 
          {
            Navigator.pushNamed(context, '/favorites');
          }
          else if (index == 1) 
          {
            Navigator.pushNamed(context, '/playlists');
          }
          else if (index == 3) 
          {
            Navigator.pushNamed(context, '/artists');
          }
        },
        type: BottomNavigationBarType.fixed,
        backgroundColor: Colors.white,
        selectedItemColor: Color(0xFF667eea),
        unselectedItemColor: Colors.grey[400],
        selectedLabelStyle: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
        unselectedLabelStyle: TextStyle(fontSize: 12),
        elevation: 0,
        items: [
          BottomNavigationBarItem(
            icon: Icon(Icons.favorite_outline_rounded, size: 26),
            activeIcon: Icon(Icons.favorite_rounded, size: 26),
            label: 'Favorites',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.playlist_play_rounded, size: 28),
            label: 'Playlists',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.music_note_rounded, size: 26),
            label: 'Songs',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_outline_rounded, size: 26),
            activeIcon: Icon(Icons.person_rounded, size: 26),
            label: 'Artists',
          ),
        ],
      ),
    );
  }

  void _showSongOptions(Song song) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
          ),
          padding: const EdgeInsets.symmetric(vertical: 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 20),
              ListTile(
                leading: Container(
                  padding: EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(colors: [Color(0xFF667eea), Color(0xFF764ba2)]),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(Icons.play_circle_outline_rounded, color: Colors.white),
                ),
                title: Text('Play Now', style: TextStyle(fontWeight: FontWeight.w600)),
                onTap: () {
                  Navigator.pop(context);
                  _audioService.playSong(song, index: _filteredSongs.indexOf(song));
                },
              ),
              ListTile(
                leading: Container(
                  padding: EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.red[50],
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    _likedSongs.contains(song.id) ? Icons.favorite : Icons.favorite_border,
                    color: Colors.red,
                  ),
                ),
                title: Text(
                  _likedSongs.contains(song.id) ? 'Unlike' : 'Like Song',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                onTap: () {
                  Navigator.pop(context);
                  _toggleLike(song);
                },
              ),
            ],
          ),
        );
      },
    );
  }
}

// Full Player Page
class FullPlayerPage extends StatelessWidget {
  const FullPlayerPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AnimatedBuilder(
        animation: AudioServiceManager(),
        builder: (context, child) {
          final audioService = AudioServiceManager();
          final currentSong = audioService.currentSong;
          
          if (currentSong == null) {
            return Center(child: Text('No song playing'));
          }

          return Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFF1a1a2e), Color(0xFF16213e), Color(0xFF0f3460)],
              ),
            ),
            child: SafeArea(
              child: Column(
                children: [
                  _buildAppBar(context, audioService),
                  Expanded(
                    child: SingleChildScrollView(
                      child: Column(
                        children: [
                          SizedBox(height: 40),
                          _buildAlbumArt(currentSong),
                          SizedBox(height: 40),
                          _buildSongInfo(currentSong),
                          SizedBox(height: 30),
                          _buildProgressBar(audioService),
                          SizedBox(height: 30),
                          _buildControls(audioService),
                          SizedBox(height: 40),
                        ],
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

  Widget _buildAppBar(BuildContext context, AudioServiceManager audioService) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          IconButton(
            onPressed: () => Navigator.pop(context),
            icon: Icon(Icons.keyboard_arrow_down, color: Colors.white, size: 32),
          ),
          if (audioService.connectedDevice != null)
            Row(
              children: [
                Icon(Icons.bluetooth_connected, color: Colors.greenAccent, size: 18),
                SizedBox(width: 5),
                Text(
                  audioService.connectedDevice!.name ?? "Unknown",
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                ),
              ],
            ),
          IconButton(
            onPressed: () {},
            icon: Icon(Icons.more_vert, color: Colors.white),
          ),
        ],
      ),
    );
  }

  Widget _buildAlbumArt(Song song) {
    return Hero(
      tag: 'song_${song.id}',
      child: Container(
        width: 300,
        height: 300,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.5),
              blurRadius: 30,
              spreadRadius: 5,
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: song.imageUrl.isNotEmpty
              ? Image.network(song.imageUrl, fit: BoxFit.cover)
              : Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(colors: [Color(0xFF667eea), Color(0xFF764ba2)]),
                  ),
                  child: Icon(Icons.music_note, size: 100, color: Colors.white),
                ),
        ),
      ),
    );
  }

  Widget _buildSongInfo(Song song) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 30),
      child: Column(
        children: [
          Text(
            song.title,
            style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.white),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: 10),
          Text(
            song.artist,
            style: TextStyle(fontSize: 18, color: Colors.white.withValues(alpha: 0.7)),
          ),
        ],
      ),
    );
  }

  Widget _buildProgressBar(AudioServiceManager audioService) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 30),
      child: Column(
        children: [
          SliderTheme(
            data: SliderThemeData(
              trackHeight: 4,
              thumbShape: RoundSliderThumbShape(enabledThumbRadius: 8),
              overlayShape: RoundSliderOverlayShape(overlayRadius: 16),
            ),
            child: Slider(
              value: audioService.position.inSeconds.toDouble(),
              min: 0,
              max: audioService.duration.inSeconds.toDouble(),
              activeColor: Colors.white,
              inactiveColor: Colors.white.withValues(alpha: 0.3),
              onChanged: (value) {
                audioService.seek(Duration(seconds: value.toInt()));
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  audioService.formatDuration(audioService.position),
                  style: TextStyle(color: Colors.white.withValues(alpha: 0.7)),
                ),
                Text(
                  audioService.formatDuration(audioService.duration),
                  style: TextStyle(color: Colors.white.withValues(alpha: 0.7)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildControls(AudioServiceManager audioService) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        IconButton(
          onPressed: () => audioService.playPrevious(),
          icon: Icon(Icons.skip_previous_rounded, size: 48),
          color: Colors.white,
        ),
        Container(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(colors: [Color(0xFF667eea), Color(0xFF764ba2)]),
            boxShadow: [
              BoxShadow(
                color: Color(0xFF667eea).withValues(alpha: 0.5),
                blurRadius: 20,
                spreadRadius: 2,
              ),
            ],
          ),
          child: IconButton(
            onPressed: () => audioService.togglePlayPause(),
            icon: Icon(
              audioService.isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
              size: 48,
            ),
            color: Colors.white,
            padding: EdgeInsets.all(20),
          ),
        ),
        IconButton(
          onPressed: () => audioService.playNext(),
          icon: Icon(Icons.skip_next_rounded, size: 48),
          color: Colors.white,
        ),
      ],
    );
  }
}