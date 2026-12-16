import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The time rules about waiting are counted from. Pages read it on every tick rather
/// than counting ticks themselves, so that time spent in the background counts too.
/// Tests move it.
final clockProvider = Provider<DateTime Function()>((_) => DateTime.now);
