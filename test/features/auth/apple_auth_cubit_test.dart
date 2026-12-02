import 'dart:async';
import 'package:bloc_test/bloc_test.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:real_beauty_ai/features/auth/data/auth_data_source.dart';
import 'package:real_beauty_ai/features/auth/presentation/bloc/auth_cubit.dart';

class _Source extends Mock implements AuthDataSource {}

void main() {
  late _Source source;
  setUp(() => source = _Source());

  for (final success in [true, false]) {
    blocTest<AuthCubit, AuthState>(
      'Apple sign-in success=$success',
      build: () {
        when(source.signInWithApple).thenAnswer((_) async => success);
        return AuthCubit(source);
      },
      act: (c) => c.signInWithApple(),
      expect: () => [
        isA<AuthLoading>(),
        success ? isA<AuthAuthenticated>() : isA<AuthInitial>(),
      ],
    );
  }

  blocTest<AuthCubit, AuthState>(
    'provider collision asks for the existing method',
    build: () {
      when(source.signInWithApple).thenThrow(
        FirebaseAuthException(code: 'account-exists-with-different-credential'),
      );
      return AuthCubit(source);
    },
    act: (c) => c.signInWithApple(),
    expect: () => [
      isA<AuthLoading>(),
      isA<AuthError>().having((e) => e.message, 'message', contains('mavjud')),
    ],
  );

  test(
    'in-flight Apple request blocks Google and duplicate Apple requests',
    () async {
      final pending = Completer<bool>();
      when(source.signInWithApple).thenAnswer((_) => pending.future);
      final cubit = AuthCubit(source);
      addTearDown(cubit.close);
      final first = cubit.signInWithApple();
      await cubit.signInWithApple();
      await cubit.signInWithGoogle();
      expect(cubit.state, isA<AuthLoading>());
      verify(source.signInWithApple).called(1);
      verifyNever(source.signInWithGoogle);
      pending.complete(false);
      await first;
      expect(cubit.state, isA<AuthInitial>());
    },
  );

  blocTest<AuthCubit, AuthState>(
    'Apple revocation completes before deletion',
    build: () {
      when(
        source.reauthenticateWithAppleAndRevoke,
      ).thenAnswer((_) async => true);
      when(source.deleteAccount).thenAnswer((_) async {});
      return AuthCubit(source);
    },
    act: (c) => c.reauthenticateWithAppleAndDelete(),
    expect: () => [isA<AuthLoading>(), isA<AuthDeleted>()],
    verify: (_) => verifyInOrder([
      source.reauthenticateWithAppleAndRevoke,
      source.deleteAccount,
    ]),
  );

  for (final code in [
    'user-mismatch',
    'missing-apple-access-token',
    'network-request-failed',
  ]) {
    blocTest<AuthCubit, AuthState>(
      'Apple $code prevents account deletion',
      build: () {
        when(
          source.reauthenticateWithAppleAndRevoke,
        ).thenThrow(FirebaseAuthException(code: code));
        return AuthCubit(source);
      },
      act: (c) => c.reauthenticateWithAppleAndDelete(),
      expect: () => [isA<AuthLoading>(), isA<AuthError>()],
      verify: (_) => verifyNever(source.deleteAccount),
    );
  }

  blocTest<AuthCubit, AuthState>(
    'cancelled Apple reauthentication never deletes',
    build: () {
      when(
        source.reauthenticateWithAppleAndRevoke,
      ).thenAnswer((_) async => false);
      return AuthCubit(source);
    },
    act: (c) => c.reauthenticateWithAppleAndDelete(),
    expect: () => [isA<AuthLoading>(), isA<AuthInitial>()],
    verify: (_) => verifyNever(source.deleteAccount),
  );
}
