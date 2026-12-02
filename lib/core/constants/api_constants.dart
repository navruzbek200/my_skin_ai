/// Single source of truth for the hosted privacy policy — every in-app link
/// must point here so the URL can't drift out of sync between screens.
const String privacyPolicyUrl =
    'https://real-beauty-2b6b0.web.app/privacy_policy.html';

/// Production HTTPS origin supplied with --dart-define=SKIN_API_BASE_URL=….
const String skinApiBaseUrl = String.fromEnvironment('SKIN_API_BASE_URL');
