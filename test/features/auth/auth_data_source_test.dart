import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:mocktail/mocktail.dart';
import 'package:real_beauty_ai/features/auth/data/auth_data_source.dart';

class _Auth extends Mock implements FirebaseAuth {}

class _Google extends Mock implements GoogleSignIn {}

class _Account extends Mock implements GoogleSignInAccount {}

class _User extends Mock implements User {}

class _Credential extends Mock implements UserCredential {}

void main() {
  setUpAll(() => registerFallbackValue(AppleAuthProvider()));
  tearDown(() => debugDefaultTargetPlatformOverride = null);

  test('Apple cancellation does not create a session', () async {
    final auth = _Auth();
    when(
      () => auth.signInWithProvider(any()),
    ).thenThrow(FirebaseAuthException(code: 'canceled'));
    final source = FirebaseAuthDataSource(auth: auth, googleSignIn: _Google());
    expect(await source.signInWithApple(), isFalse);
  });

  test('Apple sign-in requests only email and name', () async {
    final auth = _Auth();
    when(() => auth.signInWithProvider(any())).thenAnswer((call) async {
      final provider = call.positionalArguments.single as AppleAuthProvider;
      expect(provider.scopes, ['email', 'name']);
      return _Credential();
    });
    expect(
      await FirebaseAuthDataSource(
        auth: auth,
        googleSignIn: _Google(),
      ).signInWithApple(),
      isTrue,
    );
  });

  for (final platform in [TargetPlatform.android, TargetPlatform.iOS]) {
    test(
      'Apple reauthentication revokes the correct token on $platform',
      () async {
        debugDefaultTargetPlatformOverride = platform;
        final auth = _Auth();
        final user = _User();
        final result = _Credential();
        when(() => auth.currentUser).thenReturn(user);
        when(
          () => user.reauthenticateWithProvider(any()),
        ).thenAnswer((_) async => result);
        when(() => result.additionalUserInfo).thenReturn(
          AdditionalUserInfo(isNewUser: false, authorizationCode: 'fresh-code'),
        );
        when(() => result.credential).thenReturn(
          OAuthProvider(
            'apple.com',
          ).credential(accessToken: 'fresh-access-token'),
        );
        when(() => auth.revokeAccessToken(any())).thenAnswer((_) async {});
        when(
          () => auth.revokeTokenWithAuthorizationCode(any()),
        ).thenAnswer((_) async {});
        final source = FirebaseAuthDataSource(
          auth: auth,
          googleSignIn: _Google(),
        );
        expect(await source.reauthenticateWithAppleAndRevoke(), isTrue);
        if (platform == TargetPlatform.android) {
          verify(() => auth.revokeAccessToken('fresh-access-token')).called(1);
          verifyNever(() => auth.revokeTokenWithAuthorizationCode(any()));
        } else {
          verify(
            () => auth.revokeTokenWithAuthorizationCode('fresh-code'),
          ).called(1);
          verifyNever(() => auth.revokeAccessToken(any()));
        }
      },
    );
  }

  test('Google cleanup failure still signs out the Firebase session', () async {
    final auth = _Auth();
    final google = _Google();
    when(google.signOut).thenThrow(StateError('Google unavailable'));
    when(auth.signOut).thenAnswer((_) async {});
    final source = FirebaseAuthDataSource(auth: auth, googleSignIn: google);
    await expectLater(source.signOut(), throwsStateError);
    verify(auth.signOut).called(1);
  });

  test('missing Google ID token is an error, not user cancellation', () async {
    final auth = _Auth();
    final google = _Google();
    final account = _Account();
    when(() => google.authenticate()).thenAnswer((_) async => account);
    when(
      () => account.authentication,
    ).thenReturn(const GoogleSignInAuthentication(idToken: null));
    final source = FirebaseAuthDataSource(auth: auth, googleSignIn: google);
    await expectLater(
      source.signInWithGoogle(),
      throwsA(
        isA<FirebaseAuthException>().having(
          (e) => e.code,
          'code',
          'invalid-credential',
        ),
      ),
    );
  });
}
