/// "12.3 s" below a minute, "1:05.2" from a minute on.
String formatDuration(num ms) {
  final tenths = (ms < 0 ? 0 : ms) ~/ 100;
  final seconds = tenths / 10;
  if (seconds < 60) return '${seconds.toStringAsFixed(1)} s';
  final minutes = seconds ~/ 60;
  return '$minutes:${(seconds - minutes * 60).toStringAsFixed(1).padLeft(4, '0')}';
}

/// "42%"
String percent(double share) => '${(share * 100).round()}%';

/// "1 card", "3 cards"
String plural(int count, String word) => '$count $word${count == 1 ? '' : 's'}';
