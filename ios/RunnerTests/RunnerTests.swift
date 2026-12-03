import Flutter
import UIKit
import XCTest
import AuthenticationServices
import ImageIO
import UniformTypeIdentifiers
@testable import Runner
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

  func testProductLabelRecognitionCorrectsPhotoOrientation() throws {
    let size = CGSize(width: 1000, height: 420)
    let format = UIGraphicsImageRendererFormat()
    format.scale = 1
    let label = UIGraphicsImageRenderer(size: size, format: format).image { context in
      UIColor.white.setFill()
      context.fill(CGRect(origin: .zero, size: size))
      let attributes: [NSAttributedString.Key: Any] = [
        .font: UIFont.boldSystemFont(ofSize: 60),
        .foregroundColor: UIColor.black,
      ]
      ("INGREDIENTS: AQUA, GLYCERIN" as NSString)
        .draw(at: CGPoint(x: 45, y: 85), withAttributes: attributes)
      ("NIACINAMIDE, PANTHENOL" as NSString)
        .draw(at: CGPoint(x: 45, y: 210), withAttributes: attributes)
    }
    let rotated = UIGraphicsImageRenderer(
      size: CGSize(width: size.height, height: size.width), format: format
    ).image { context in
      context.cgContext.translateBy(x: size.height, y: 0)
      context.cgContext.rotate(by: .pi / 2)
      label.draw(in: CGRect(origin: .zero, size: size))
    }
    let image = try XCTUnwrap(rotated.cgImage)
    let url = FileManager.default.temporaryDirectory
      .appendingPathComponent(UUID().uuidString).appendingPathExtension("jpg")
    defer { try? FileManager.default.removeItem(at: url) }
    let destination = try XCTUnwrap(
      CGImageDestinationCreateWithURL(url as CFURL, UTType.jpeg.identifier as CFString, 1, nil))
    CGImageDestinationAddImage(destination, image, [kCGImagePropertyOrientation: 8] as CFDictionary)
    XCTAssertTrue(CGImageDestinationFinalize(destination))

    let lines = try ProductLabelOCR.recognize(at: url).uppercased()
      .split(separator: "\n").map(String.init)
    XCTAssertTrue(lines.contains { $0.contains("AQUA") && $0.contains("GLYCERIN") })
    XCTAssertTrue(lines.contains { $0.contains("NIACINAMIDE") && $0.contains("PANTHENOL") })
  }

}
