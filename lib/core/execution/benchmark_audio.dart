enum BenchmarkMode {
  text,
  audioChat,
  transcriptions;

  bool get usesAudio => this != text;
  bool get streamsText => this != transcriptions;

  String get label => switch (this) {
    text => 'Text',
    audioChat => 'Audio chat',
    transcriptions => 'Transcriptions',
  };
}

/// A local recording selected for the benchmark. Only its name is saved.
class BenchmarkAudioInput {
  const BenchmarkAudioInput({required this.path, required this.name});

  final String path;
  final String name;

  static const _mimeTypes = {
    'aac': 'audio/aac',
    'flac': 'audio/flac',
    'm4a': 'audio/mp4',
    'mp3': 'audio/mpeg',
    'mp4': 'audio/mp4',
    'oga': 'audio/ogg',
    'ogg': 'audio/ogg',
    'opus': 'audio/ogg',
    'wav': 'audio/wav',
    'webm': 'audio/webm',
  };

  static Iterable<String> get extensions => _mimeTypes.keys;
  String? get mimeType => _mimeTypes[name.split('.').last.toLowerCase()];
}
