import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:flutter_bluetooth_serial/flutter_bluetooth_serial.dart';

// Singleton Audio Service Manager
class AudioServiceManager extends ChangeNotifier {
  static final AudioServiceManager _instance = AudioServiceManager._internal();
  factory AudioServiceManager() => _instance;
  AudioServiceManager._internal();

  final AudioPlayer _audioPlayer = AudioPlayer();
  BluetoothDevice? _connectedDevice;
  
  bool _isPlaying = false;
  Duration _duration = Duration.zero;
  Duration _position = Duration.zero;
  int _currentSongIndex = 0;
  List<Song> _playlist = [];
  Song? _currentSong;

  // Getters
  AudioPlayer get audioPlayer => _audioPlayer;
  BluetoothDevice? get connectedDevice => _connectedDevice;
  bool get isPlaying => _isPlaying;
  Duration get duration => _duration;
  Duration get position => _position;
  int get currentSongIndex => _currentSongIndex;
  List<Song> get playlist => _playlist;
  Song? get currentSong => _currentSong;

  void initialize() {
    _audioPlayer.durationStream.listen((duration) {
      _duration = duration ?? Duration.zero;
      notifyListeners();
    });

    _audioPlayer.positionStream.listen((position) {
      _position = position;
      notifyListeners();
    });

    _audioPlayer.playerStateStream.listen((state) {
      _isPlaying = state.playing;
      notifyListeners();
      
      if (state.processingState == ProcessingState.completed) {
        playNext();
      }
    });
  }

  void setBluetoothDevice(BluetoothDevice? device) {
    _connectedDevice = device;
    notifyListeners();
  }

  void setPlaylist(List<Song> songs) {
    _playlist = songs;
    notifyListeners();
  }

  Future<void> playSong(Song song, {int? index}) async {
    try {
      if (song.url.isEmpty) {
        debugPrint('Song URL is empty');
        return;
      }
      
      await _audioPlayer.stop();
      await _audioPlayer.setUrl(song.url);
      await _audioPlayer.play();
      
      _currentSong = song;
      if (index != null) {
        _currentSongIndex = index;
      }
      notifyListeners();
    } catch (e) {
      debugPrint('Error playing song: $e');
    }
  }

  Future<void> togglePlayPause() async {
    if (_isPlaying) {
      await _audioPlayer.pause();
    } else {
      await _audioPlayer.play();
    }
  }

  Future<void> playNext() async {
    if (_playlist.isEmpty) return;
    
    final nextIndex = (_currentSongIndex + 1) % _playlist.length;
    await playSong(_playlist[nextIndex], index: nextIndex);
  }

  Future<void> playPrevious() async {
    if (_playlist.isEmpty) return;
    
    if (_position.inSeconds > 3) {
      await _audioPlayer.seek(Duration.zero);
    } else {
      final prevIndex = _currentSongIndex == 0 
          ? _playlist.length - 1 
          : _currentSongIndex - 1;
      await playSong(_playlist[prevIndex], index: prevIndex);
    }
  }

  Future<void> seek(Duration position) async {
    await _audioPlayer.seek(position);
  }

  String formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    final minutes = twoDigits(duration.inMinutes.remainder(60));
    final seconds = twoDigits(duration.inSeconds.remainder(60));
    return '$minutes:$seconds';
  }
@override
@mustCallSuper
void dispose() {
  _audioPlayer.dispose();  // dispose your player
  super.dispose();          // call super last
}

}

// Song Model
class Song {
  final String id;
  final String title;
  final String artist;
  final String imageUrl;
  final String duration;
  final String url;

  Song({
    required this.id,
    required this.title,
    required this.artist,
    required this.imageUrl,
    this.duration = '',
    this.url = '',
  });
}

// Now Playing Bar Widget (Reusable)
class NowPlayingBar extends StatelessWidget {
  final VoidCallback onTap;

  const NowPlayingBar({super.key, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: AudioServiceManager(),
      builder: (context, child) {
        final audioService = AudioServiceManager();
        final currentSong = audioService.currentSong;
        
        if (currentSong == null || !audioService.isPlaying) {
          return SizedBox.shrink();
        }

        return GestureDetector(
          onTap: onTap,
          child: Container(
            margin: EdgeInsets.all(15),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF2D2D2D), Color(0xFF1A1A1A)],
              ),
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha:0.3),
                  blurRadius: 20,
                  offset: Offset(0, 10),
                ),
              ],
            ),
            child: Row(
              children: [
                // Album Art
                Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    gradient: currentSong.imageUrl.isEmpty
                        ? LinearGradient(
                            colors: [Color(0xFF667eea), Color(0xFF764ba2)],
                          )
                        : null,
                    borderRadius: BorderRadius.circular(12),
                    image: currentSong.imageUrl.isNotEmpty
                        ? DecorationImage(
                            image: NetworkImage(currentSong.imageUrl),
                            fit: BoxFit.cover,
                          )
                        : null,
                  ),
                  child: currentSong.imageUrl.isEmpty
                      ? Icon(Icons.music_note, color: Colors.white, size: 24)
                      : null,
                ),
                const SizedBox(width: 12),
                // Song Info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        currentSong.title,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        currentSong.artist,
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.grey[400],
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                // Controls
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: IconButton(
                    onPressed: () => audioService.togglePlayPause(),
                    icon: Icon(
                      audioService.isPlaying 
                          ? Icons.pause_rounded 
                          : Icons.play_arrow_rounded,
                      color: Colors.white,
                      size: 28,
                    ),
                  ),
                ),
                SizedBox(width: 8),
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: IconButton(
                    onPressed: () => audioService.playNext(),
                    icon: Icon(Icons.skip_next_rounded, color: Colors.white, size: 28),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

// Bluetooth Status Widget (Reusable)
class BluetoothStatusBar extends StatelessWidget {
  const BluetoothStatusBar({super.key});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: AudioServiceManager(),
      builder: (context, child) {
        final device = AudioServiceManager().connectedDevice;
        
        if (device == null) return SizedBox.shrink();

        return Container(
          margin: EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF667eea).withValues(alpha: 0.1), Color(0xFF764ba2).withValues(alpha: 0.1)],
            ),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Color(0xFF667eea).withValues(alpha: 0.3)),
          ),
          child: Row(
            children: [
              Icon(Icons.bluetooth_connected, color: Colors.green, size: 20),
              SizedBox(width: 10),
              // Expanded(
              //   child: Text(
              //     'Connected to ${device.platformName.isNotEmpty ? device.platformName : "Smart Helmet"}',
              //     style: TextStyle(
              //       fontSize: 14,
              //       fontWeight: FontWeight.w600,
              //       color: Color(0xFF667eea),
              //     ),
              //     maxLines: 1,
              //     overflow: TextOverflow.ellipsis,
              //   ),
              // ),
            ],
          ),
        );
      },
    );
  }
}