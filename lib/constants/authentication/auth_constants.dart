// Waiting time before another authentication email can be requested.
class AuthConstants {
  static const resendSeconds = 60;
  static const resendCooldown = Duration(seconds: resendSeconds);
}