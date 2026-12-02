# Local patch to firebase_auth 7.0.1

The iOS Apple authorization error/cancellation delegate clears `isReauthenticatingWithApple`, `linkWithAppleUser`, and `signInWithAppleAuth` before completing the request. Upstream 7.0.1 leaves the reauthentication flag set when Apple confirmation is cancelled. After logout, the next Apple login would try to reauthenticate a missing user and never complete.

Regression: `ios/RunnerTests/RunnerTests.swift::testCancelledAppleReauthenticationClearsModeForNextSignIn` in the application. The test compiles; execution on this machine was blocked by the installed Xcode/iOS Simulator runtime failing to start the test host. Do not describe it as passing until executed on a working simulator/device.

Dart and Android implementations are unchanged. The package's `resolution: workspace` line was removed so the published package can be used as a local path dependency. License is preserved. Remove this override after an upstream version includes the same cancellation reset and passes the regression.
