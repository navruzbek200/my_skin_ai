import Flutter
import UIKit
import XCTest
import AuthenticationServices
@testable import firebase_auth

class RunnerTests: XCTestCase {

  func testExample() {
    // If you add code to the Runner application, consider adding tests here.
    // See https://developer.apple.com/documentation/xctest for more information about using XCTest.
  }

  func testCancelledAppleReauthenticationClearsModeForNextSignIn() {
    let engine = FlutterEngine(name: "apple-cancellation-regression")
    let plugin = FLTFirebaseAuthPlugin(messenger: engine.binaryMessenger)
    plugin.isReauthenticatingWithApple = true
    plugin.appleSignInRequestInFlight = true
    var receivedCancellation = false
    plugin.appleCompletion = { result in
      if case .failure = result { receivedCancellation = true }
    }
    plugin.authorizationController(
      controller: ASAuthorizationController(authorizationRequests: []),
      didCompleteWithError: NSError(
        domain: ASAuthorizationError.errorDomain,
        code: ASAuthorizationError.canceled.rawValue))
    XCTAssertTrue(receivedCancellation)
    XCTAssertFalse(plugin.appleSignInRequestInFlight)
    XCTAssertFalse(plugin.isReauthenticatingWithApple)
    XCTAssertNil(plugin.appleCompletion)
  }

}
