import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/dictation_service.dart';

final dictationServiceProvider = Provider<DictationService>(
  (ref) => SpeechDictationService(),
);
