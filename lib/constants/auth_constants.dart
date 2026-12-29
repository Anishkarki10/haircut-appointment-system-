// Used by Customer, barber and admin · Login and Forgot Password.
// Shares the email resend delay so each countdown uses the same wait.
// Waiting time before another authentication email can be requested.
// The waiting time used by the email resend screens.
class AuthConstants {
  // Keep the same one-minute wait for reset and verification requests.
  static const resendSeconds = 60;
  static const resendCooldown = Duration(seconds: resendSeconds);
}