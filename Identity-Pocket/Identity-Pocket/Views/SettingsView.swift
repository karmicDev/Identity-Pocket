//
//  SettingsView.swift
//  Identity-Pocket
//
//  Created by karmic on 11/8/26.
//

import SwiftUI
import CryptoKit

struct SettingsView: View {
  @State private var attestationOutput: String?
  @State private var isRequesting = false

  var body: some View {
    NavigationStack {
      Form {
        #if DEBUG
        Section("Developer") {
          Button("Request wallet instance attestation") {
            Task { await requestAttestation() }
          }
          .disabled(isRequesting)

          if let attestationOutput {
            Text(attestationOutput)
              .font(.system(.caption, design: .monospaced))
              .textSelection(.enabled)
          }
        }
        #endif
      }
      .navigationTitle("Settings")
    }
  }

  #if DEBUG
  private func requestAttestation() async {
    isRequesting = true
    defer { isRequesting = false }

    // Software-Schlüssel nur für das Experiment; die echte Wallet nutzt die Secure Enclave
    let raw = P256.Signing.PrivateKey().publicKey.x963Representation.dropFirst() // 0x04 || X || Y
    let jwk = ["kty": "EC", "crv": "P-256",
               "x": raw.prefix(32).base64URLEncoded, "y": raw.suffix(32).base64URLEncoded]
    let client = WalletProviderClient(baseURL: URL(string: "https://wallet-provider.eudiw.dev")!)

    do {
      let jwt = try await client.requestWalletInstanceAttestation(publicJWK: jwk)
      attestationOutput = JWTInspector.describe(jwt)
    } catch {
      attestationOutput = "Error: \(error)"
    }
  }
  #endif
}

#if DEBUG
private extension DataProtocol {
  var base64URLEncoded: String {
    Data(self).base64EncodedString()
      .replacingOccurrences(of: "+", with: "-")
      .replacingOccurrences(of: "/", with: "_")
      .replacingOccurrences(of: "=", with: "")
  }
}

enum JWTInspector {
  static func describe(_ jwt: String) -> String {
    let parts = jwt.split(separator: ".")
    guard parts.count == 3 else { return "Not a JWT" }
    return "HEADER\n\(prettyJSON(parts[0]))\n\nPAYLOAD\n\(prettyJSON(parts[1]))"
  }

  private static func prettyJSON(_ segment: Substring) -> String {
    var base64 = segment.replacingOccurrences(of: "-", with: "+").replacingOccurrences(of: "_", with: "/")
    base64 += String(repeating: "=", count: (4 - base64.count % 4) % 4)
    guard let data = Data(base64Encoded: base64),
          let object = try? JSONSerialization.jsonObject(with: data),
          let pretty = try? JSONSerialization.data(withJSONObject: object, options: [.prettyPrinted, .sortedKeys])
    else { return "<undecodable>" }
    return String(decoding: pretty, as: UTF8.self)
  }
}
#endif

#Preview {
  SettingsView()
}
