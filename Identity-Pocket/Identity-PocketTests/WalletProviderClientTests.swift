//
//  WalletProviderClientTests.swift
//  Identity-PocketTests
//
//  Created by karmic on 11/13/26.
//

import Foundation
import Testing
@testable import Identity_Pocket

struct WalletProviderClientTests {
  private let baseURL = URL(string: "https://provider.test")!

  @Test func postPublicKeyAndReturnsAttestation() async throws {
    let recorder = RequestRecorder()
    let client = WalletProviderClient(baseURL: baseURL) { request in
      await recorder.record(request)
      return (Data(#"{"walletInstanceAttestation":"h.p.s"}"#.utf8),
              HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!)
    }

    let token = try await client.requestWalletInstanceAttestation(
      publicJWK: ["kty": "EC", "crv": "P-256", "x": "x", "y": "y"])

    #expect(token == "h.p.s")
    let request = try #require(await recorder.last)
    #expect(request.httpMethod == "POST")
    #expect(request.url?.path() == "/wallet-instance-attestation/jwk")
    let body = try #require(request.httpBody)
    let json = try #require(try JSONSerialization.jsonObject(with: body) as? [String: [String: String]])
    #expect(json["jwk"]?["crv"] == "P-256")
  }

  @Test(arguments: [400, 401, 500, 503])
  func throwsOnUnexpectedStatus(status: Int) async {
    let client = WalletProviderClient(baseURL: baseURL) { request in
      (Data(), HTTPURLResponse(url: request.url!, statusCode: status, httpVersion: nil, headerFields: nil)!)
    }

    await #expect(throws: WalletProviderError.unexpectedStatus(status)) {
      try await client.requestWalletInstanceAttestation(publicJWK: [:])
    }
  }
}

private actor RequestRecorder {
  private(set) var last: URLRequest?
  func record(_ request: URLRequest) { last = request }
}
