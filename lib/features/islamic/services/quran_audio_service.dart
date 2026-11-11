import 'dart:async';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:rihla/data/models/surahmodel.dart';
import 'package:rihla/features/islamic/models/quran_audio_model.dart';
import 'package:rihla/features/islamic/models/reciter_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

class QuranAudioService extends ChangeNotifier {
  static final QuranAudioService _instance = QuranAudioService._internal();
  factory QuranAudioService() => _instance;
  QuranAudioService._internal() {
    _initAudioPlayer();
  }

  final AudioPlayer _audioPlayer = AudioPlayer();

  QuranAudioState _state = const QuranAudioState();
  QuranAudioState get state => _state;

  StreamSubscription? _durationSub;
  StreamSubscription? _positionSub;
  StreamSubscription? _stateSub;
  StreamSubscription? _completeSub;

  static const List<ReciterModel> availableReciters = [
    ReciterModel(
      id: 'alafasy',
      nameArabic: 'مشاري العفاسي',
      nameEnglish: 'Mishary Rashid Alafasy',
      rewayah: 'حفص عن عاصم',
      audioBaseUrl: 'https://server8.mp3quran.net/afs/',
      isPopular: true,
    ),
    ReciterModel(
      id: 'sudais',
      nameArabic: 'عبد الرحمن السديس',
      nameEnglish: 'Abdul Rahman Al-Sudais',
      rewayah: 'حفص عن عاصم',
      audioBaseUrl: 'https://server11.mp3quran.net/sds/',
      isPopular: true,
    ),
    ReciterModel(
      id: 'muaiqly',
      nameArabic: 'ماهر المعيقلي',
      nameEnglish: 'Maher Al-Muaiqly',
      rewayah: 'حفص عن عاصم',
      audioBaseUrl: 'https://server12.mp3quran.net/maher/',
      isPopular: true,
    ),
    ReciterModel(
      id: 'abdulbasit',
      nameArabic: 'عبد الباسط عبد الصمد',
      nameEnglish: 'Abdul Basit Abdul Samad',
      rewayah: 'المصحف المجود',
      audioBaseUrl: 'https://server7.mp3quran.net/basit/Almusshaf-Almojawwad/',
      isPopular: true,
    ),
    ReciterModel(
      id: 'minshawi',
      nameArabic: 'محمد صديق المنشاوي',
      nameEnglish: 'Mohamed Siddiq El-Minshawi',
      rewayah: 'المصحف المرتل',
      audioBaseUrl: 'https://server10.mp3quran.net/minsh/',
      isPopular: true,
    ),
    ReciterModel(
      id: 'husary',
      nameArabic: 'محمود خليل الحصري',
      nameEnglish: 'Mahmoud Khalil Al-Husary',
      rewayah: 'حفص عن عاصم',
      audioBaseUrl: 'https://server13.mp3quran.net/hssr/',
      isPopular: false,
    ),
    ReciterModel(
      id: 'shuraim',
      nameArabic: 'سعود الشريم',
      nameEnglish: 'Saud Al-Shuraim',
      rewayah: 'حفص عن عاصم',
      audioBaseUrl: 'https://server7.mp3quran.net/shur/',
      isPopular: false,
    ),
    ReciterModel(
      id: 'rifai',
      nameArabic: 'هاني الرفاعي',
      nameEnglish: 'Hani Ar-Rifai',
      rewayah: 'حفص عن عاصم',
      audioBaseUrl: 'https://server8.mp3quran.net/hani/',
      isPopular: false,
    ),
    ReciterModel(
      id: 'dosari',
      nameArabic: 'ياسر الدوسري',
      nameEnglish: 'Yasser Al-Dosari',
      rewayah: 'حفص عن عاصم',
      audioBaseUrl: 'https://server11.mp3quran.net/yasser/',
      isPopular: true,
    ),
    ReciterModel(
      id: 'abbad',
      nameArabic: 'فارس عباد',
      nameEnglish: 'Fares Abbad',
      rewayah: 'حفص عن عاصم',
      audioBaseUrl: 'https://server8.mp3quran.net/frs_a/',
      isPopular: false,
    ),
  ];

  void _initAudioPlayer() {
    _state = _state.copyWith(currentReciter: availableReciters.first);

    _durationSub = _audioPlayer.onDurationChanged.listen((dur) {
      _state = _state.copyWith(duration: dur);
      notifyListeners();
    });

    _positionSub = _audioPlayer.onPositionChanged.listen((pos) {
      _state = _state.copyWith(position: pos);
      notifyListeners();
    });

    _stateSub = _audioPlayer.onPlayerStateChanged.listen((pState) {
      AudioPlaybackStatus status;
      switch (pState) {
        case PlayerState.playing:
          status = AudioPlaybackStatus.playing;
          break;
        case PlayerState.paused:
          status = AudioPlaybackStatus.paused;
          break;
        case PlayerState.completed:
        case PlayerState.stopped:
          status = AudioPlaybackStatus.stopped;
          break;
        case PlayerState.disposed:
          status = AudioPlaybackStatus.stopped;
          break;
      }
      _state = _state.copyWith(status: status);
      notifyListeners();
    });

    _completeSub = _audioPlayer.onPlayerComplete.listen((_) {
      _onPlaybackCompleted();
    });
  }

  // ── PLAY SURAH ──────────────────────────────────────────────────────────
  Future<void> playSurah({
    required Surah surah,
    ReciterModel? reciter,
  }) async {
    final activeReciter = reciter ?? _state.currentReciter ?? availableReciters.first;

    _state = _state.copyWith(
      currentSurah: surah,
      currentReciter: activeReciter,
      status: AudioPlaybackStatus.loading,
      errorMessage: null,
      position: Duration.zero,
    );
    notifyListeners();

    try {
      final audioUrl = activeReciter.getSurahAudioUrl(surah.number);
      await _audioPlayer.stop();
      await _audioPlayer.setPlaybackRate(_state.playbackSpeed);
      await _audioPlayer.play(UrlSource(audioUrl));

      _saveLastListenedSurah(surah.number, activeReciter.id);
    } catch (e) {
      debugPrint('QuranAudioService playback error: $e');
      _state = _state.copyWith(
        status: AudioPlaybackStatus.error,
        errorMessage: 'تعذر تشغيل التلاوة. يرجى التحقق من اتصال الإنترنت.',
      );
      notifyListeners();
    }
  }

  // ── NEXT & PREVIOUS SURAH ────────────────────────────────────────────────
  Future<void> playNextSurah(List<Surah> allSurahs) async {
    if (_state.currentSurah == null || allSurahs.isEmpty) return;
    final currentNum = _state.currentSurah!.number;
    final nextNum = currentNum >= 114 ? 1 : currentNum + 1;
    final nextSurah = allSurahs.firstWhere(
      (s) => s.number == nextNum,
      orElse: () => allSurahs.first,
    );
    await playSurah(surah: nextSurah, reciter: _state.currentReciter);
  }

  Future<void> playPreviousSurah(List<Surah> allSurahs) async {
    if (_state.currentSurah == null || allSurahs.isEmpty) return;
    final currentNum = _state.currentSurah!.number;
    final prevNum = currentNum <= 1 ? 114 : currentNum - 1;
    final prevSurah = allSurahs.firstWhere(
      (s) => s.number == prevNum,
      orElse: () => allSurahs.first,
    );
    await playSurah(surah: prevSurah, reciter: _state.currentReciter);
  }

  // ── TOGGLE PLAY / PAUSE ─────────────────────────────────────────────────
  Future<void> togglePlayPause() async {
    if (_state.status == AudioPlaybackStatus.playing) {
      await _audioPlayer.pause();
    } else if (_state.status == AudioPlaybackStatus.paused) {
      await _audioPlayer.resume();
    } else if (_state.currentSurah != null) {
      await playSurah(surah: _state.currentSurah!);
    }
  }

  Future<void> pause() async => await _audioPlayer.pause();
  Future<void> resume() async => await _audioPlayer.resume();
  Future<void> stop() async {
    await _audioPlayer.stop();
    _state = QuranAudioState(
      currentSurah: null,
      currentReciter: _state.currentReciter,
      status: AudioPlaybackStatus.stopped,
      position: Duration.zero,
    );
    notifyListeners();
  }

  Future<void> seek(Duration position) async {
    await _audioPlayer.seek(position);
  }

  Future<void> setPlaybackSpeed(double speed) async {
    _state = _state.copyWith(playbackSpeed: speed);
    await _audioPlayer.setPlaybackRate(speed);
    notifyListeners();
  }

  Future<void> selectReciter(ReciterModel reciter) async {
    _state = _state.copyWith(currentReciter: reciter);
    notifyListeners();
    if (_state.currentSurah != null) {
      await playSurah(surah: _state.currentSurah!, reciter: reciter);
    }
  }

  void _onPlaybackCompleted() {
    _state = _state.copyWith(
      status: AudioPlaybackStatus.stopped,
      position: Duration.zero,
    );
    notifyListeners();
  }

  Future<void> _saveLastListenedSurah(int surahNumber, String reciterId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt('quran_last_listened_surah', surahNumber);
      await prefs.setString('quran_last_listened_reciter', reciterId);
    } catch (_) {}
  }

  @override
  void dispose() {
    _durationSub?.cancel();
    _positionSub?.cancel();
    _stateSub?.cancel();
    _completeSub?.cancel();
    _audioPlayer.dispose();
    super.dispose();
  }
}
