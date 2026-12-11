/// OAuth 2.0 **Web client** (`client_type` 3) from `android/app/google-services.json`.
/// Required for [GoogleSignIn] to return an ID token for Firebase Auth on Android.
const String kFirebaseGoogleWebClientId =
    '261051361665-6kkb4vd38aqi72u6ri096fv6m2e0cnjp.apps.googleusercontent.com';

/// Optional override (e.g. another Firebase project):
/// `flutter run --dart-define=GOOGLE_WEB_CLIENT_ID=other-id.apps.googleusercontent.com`
const String kGoogleOAuthWebClientId = String.fromEnvironment(
  'GOOGLE_WEB_CLIENT_ID',
  defaultValue: '',
);

/// Prefer dart-define when set; otherwise use [kFirebaseGoogleWebClientId].
String get googleSignInServerClientId =>
    kGoogleOAuthWebClientId.isNotEmpty
        ? kGoogleOAuthWebClientId
        : kFirebaseGoogleWebClientId;
