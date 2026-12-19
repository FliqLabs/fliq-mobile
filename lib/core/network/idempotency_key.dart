import 'dart:math';

/// A fresh Idempotency-Key: 32 random hex characters. Reuse one key for every retry of the same POST.
String newIdempotencyKey() {
  final random = Random.secure();
  return List.generate(32, (_) => random.nextInt(16).toRadixString(16)).join();
}
