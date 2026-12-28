// Keeps track of the resend deadline for each email address.
import 'dart:async';

import '../../constants/authentication/auth_constants.dart';

// Each screen keeps its own countdown for each email address.
class AuthCooldown {
  final _deadlines = <String, DateTime>{};
  Timer? _timer;

  // Stores the resend deadline for this email.
  void start(String email) {
    _deadlines[email.trim().toLowerCase()] =
        DateTime.now().add(AuthConstants.resendCooldown);
  }

  // Calculates the seconds left from the saved deadline.
  int remaining(String email) {
    final deadline = _deadlines[email.trim().toLowerCase()];
    if (deadline == null) return 0;

    final milliseconds = deadline.difference(DateTime.now()).inMilliseconds;
    return (milliseconds / 1000)
        .ceil()
        .clamp(0, AuthConstants.resendSeconds)
        .toInt();
  }

  // Refresh the visible countdown until it reaches zero.
  void watch(String Function() email, void Function() onTick) {
    _timer?.cancel();
    if (remaining(email()) == 0) return;

    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      onTick();
      if (remaining(email()) == 0) timer.cancel();
    });
  }

  void dispose() {
    _timer?.cancel();
  }
}