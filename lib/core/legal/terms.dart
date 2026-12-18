import '../../route/route_constants.dart';
import '../storage/local_store.dart';

/// The Terms & Conditions + Privacy Policy every account must accept once,
/// right after signing in (client flow: sign in → OTP → T&C → home).
abstract final class TermsConfig {
  /// Bump when the text in [asset] changes, so everyone is asked again.
  static const version = '2026-12-18';

  /// Same text as the website's /terms and /privacy pages.
  static const asset = 'assets/legal/terms.md';
}

/// Where a signed-in user goes next: home if this account already accepted
/// the current terms on this device, otherwise the terms screen (which also
/// checks the server, so a reinstall doesn't ask again).
String routeAfterSignIn(LocalStore store, String? uid) =>
    uid != null && store.termsVersionFor(uid) == TermsConfig.version
        ? entryPointScreenRoute
        : termsAcceptanceScreenRoute;
