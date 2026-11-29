/// Positions in a 52-card stack, independent of which memorized order is used.
library;

import 'dart:math';

const stackSize = 52;

/// Width of the classic study grid: 13 rows of 4 cards.
const gridColumns = 4;

/// Every position, 1..52.
final List<int> allPositions = List.unmodifiable([for (var p = 1; p <= stackSize; p++) p]);

bool isPosition(int value) => value >= 1 && value <= stackSize;

/// A run of consecutive positions, from..to inclusive.
class Range {
  const Range(this.from, this.to);

  final int from;
  final int to;

  static const full = Range(1, stackSize);

  bool get isFull => from == 1 && to == stackSize;

  int get length => to - from + 1;

  /// Positions from..to.
  List<int> get positions => [for (var p = from; p <= to; p++) p];

  @override
  bool operator ==(Object other) => other is Range && other.from == from && other.to == to;

  @override
  int get hashCode => Object.hash(from, to);

  @override
  String toString() => 'Range($from–$to)';
}

/// [size] consecutive positions within the range that contain [position], placed at a random
/// offset: the position may end up leftmost, rightmost or anywhere in between, except where the
/// range ends leave no room on one side.
List<int> neighbourhood(int position, Range range, int size, Random random) {
  final width = min(size, range.length);
  final firstStart = max(range.from, position - width + 1);
  final lastStart = min(position, range.to - width + 1);
  final start = firstStart + random.nextInt(lastStart - firstStart + 1);
  return [for (var offset = 0; offset < width; offset++) start + offset];
}

/// Parses a typed whole number within min..max, or null.
int? parseInteger(String input, int min, int max) {
  final trimmed = input.trim();
  if (!RegExp(r'^\d+$').hasMatch(trimmed)) return null;
  final value = int.tryParse(trimmed);
  return value != null && value >= min && value <= max ? value : null;
}

/// Parses a typed position ("7", " 52 "), or null if it is not 1..52.
int? parsePosition(String input) => parseInteger(input, 1, stackSize);
