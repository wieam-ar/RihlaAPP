import 'package:rihla/data/models/surahmodel.dart';
import 'package:rihla/features/islamic/models/reciter_model.dart';

enum AudioPlaybackStatus {
  stopped,
  loading,
  playing,
  paused,
  error,
}

/// State of the active Quran Audio Player session
class QuranAudioState {
  final Surah? currentSurah;
  final ReciterModel? currentReciter;
  final AudioPlaybackStatus status;
  final Duration position;
  final Duration duration;
  final double playbackSpeed;
  final String? errorMessage;
  final bool isLooping;

  const QuranAudioState({
    this.currentSurah,
    this.currentReciter,
    this.status = AudioPlaybackStatus.stopped,
    this.position = Duration.zero,
    this.duration = Duration.zero,
    this.playbackSpeed = 1.0,
    this.errorMessage,
    this.isLooping = false,
  });

  double get progressFraction {
    if (duration.inMilliseconds == 0) return 0.0;
    return (position.inMilliseconds / duration.inMilliseconds).clamp(0.0, 1.0);
  }

  bool get isPlaying => status == AudioPlaybackStatus.playing;
  bool get isLoading => status == AudioPlaybackStatus.loading;

  QuranAudioState copyWith({
    Surah? currentSurah,
    ReciterModel? currentReciter,
    AudioPlaybackStatus? status,
    Duration? position,
    Duration? duration,
    double? playbackSpeed,
    String? errorMessage,
    bool? isLooping,
  }) {
    return QuranAudioState(
      currentSurah: currentSurah ?? this.currentSurah,
      currentReciter: currentReciter ?? this.currentReciter,
      status: status ?? this.status,
      position: position ?? this.position,
      duration: duration ?? this.duration,
      playbackSpeed: playbackSpeed ?? this.playbackSpeed,
      errorMessage: errorMessage ?? this.errorMessage,
      isLooping: isLooping ?? this.isLooping,
    );
  }
}
