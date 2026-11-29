/// Random helpers: shuffling and building multiple-choice options.
library;

import 'dart:math';

/// Returns a shuffled copy (Fisher–Yates).
List<T> shuffled<T>(Iterable<T> items, Random random) {
  final result = [...items];
  for (var i = result.length - 1; i > 0; i--) {
    final j = random.nextInt(i + 1);
    final swap = result[i];
    result[i] = result[j];
    result[j] = swap;
  }
  return result;
}

/// Builds up to [count] distinct shuffled choices containing [answer].
///
/// Wrong choices are taken from [preferred] first (in random order, only those in [pool]), then
/// from [pool], then from [fallback] when the pool has too few values. Values in [exclude] never
/// appear as wrong choices.
List<T> buildChoices<T>({
  required T answer,
  required List<T> preferred,
  required List<T> pool,
  required Random random,
  List<T> fallback = const [],
  List<T> exclude = const [],
  int count = 4,
}) {
  final banned = {answer, ...exclude};
  final ranked = [
    ...shuffled(preferred.where(pool.contains), random),
    ...shuffled(pool, random),
    ...shuffled(fallback, random),
  ];
  final wrong = {...ranked}.where((value) => !banned.contains(value)).take(count - 1);
  return shuffled([answer, ...wrong], random);
}
