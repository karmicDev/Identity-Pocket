import Foundation
import EudiWalletKit
import JOSESwift
import OpenID4VCI

nonisolated enum WalletProviderError: Error, Equatable {
  case invalidKey
  case unexpectedStatus(Int)
}

nonisolated struct WalletProviderClient: WalletAttestationsProvider {
  typealias Send = @Sendable (URLRequest) async throws -> (Data, URLResponse)

  let baseURL: URL
  private let send: Send

  init(baseURL: URL, send: @escaping Send = { try await URLSession.shared.data(for: $0) }) {
    self.baseURL = baseURL
    self.send = send
  }

  // MARK: WalletAttestationsProvider

  func getWalletAttestation(signingKey: SigningKeyProxy) async throws -> String {
    let jwk = try signingKey.getPublicJWK()
    guard let publicJWK = try jsonObject(jwk) as? [String: String] else {
      throw WalletProviderError.invalidKey
    }
    return try await requestWalletInstanceAttestation(publicJWK: publicJWK)
  }

  func getKeysAttestation(keys: [any JWK], nonce: String?) async throws -> String {
    var body: [String: Any] = ["jwkSet": ["keys": try keys.map(jsonObject)]]
    if let nonce { body["nonce"] = nonce }
    let response: KeyAttestationResponse = try await post("key-attestation/jwk-set", body: body)
    return response.keyAttestation
  }

  // MARK: Internals

  func requestWalletInstanceAttestation(publicJWK: [String: String]) async throws -> String {
    let response: WalletInstanceAttestationResponse =
      try await post("wallet-instance-attestation/jwk", body: ["jwk": publicJWK])
    return response.walletInstanceAttestation
  }

  private func post<Response: Decodable>(_ path: String, body: [String: Any]) async throws -> Response {
    var request = URLRequest(url: baseURL.appending(path: path))
    request.httpMethod = "POST"
    request.setValue("application/json", forHTTPHeaderField: "Content-Type")
    request.httpBody = try JSONSerialization.data(withJSONObject: body)

    let (data, response) = try await send(request)
    let status = (response as? HTTPURLResponse)?.statusCode ?? -1
    guard (200..<300).contains(status) else { throw WalletProviderError.unexpectedStatus(status) }
    return try JSONDecoder().decode(Response.self, from: data)
  }

  private func jsonObject(_ jwk: any JWK) throws -> [String: Any] {
    guard let data = jwk.jsonData(),
          let object = try JSONSerialization.jsonObject(with: data) as? [String: Any]
    else { throw WalletProviderError.invalidKey }
    return object
  }
}

private nonisolated struct WalletInstanceAttestationResponse: Decodable {
  let walletInstanceAttestation: String
}

private nonisolated struct KeyAttestationResponse: Decodable {
  let keyAttestation: String
}
