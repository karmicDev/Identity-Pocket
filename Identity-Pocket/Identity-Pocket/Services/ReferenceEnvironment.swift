//
//  ReferenceEnvironment.swift
//  Identity-Pocket
//

import Foundation

/// Endpoints and identifiers of the public EUDI reference services.
///
/// - `clientID` is the `sub` of the Wallet Instance Attestation that the reference
///   Wallet Provider issues. With attestation-based client authentication the
///   issuer's authorization server expects exactly this value as `client_id`.
/// - `authorizationRedirectURI` is the redirect URI registered for that client at
///   the reference issuer. `ASWebAuthenticationSession` captures it directly, so
///   the app does not need to claim the URL scheme in its Info.plist.
nonisolated enum ReferenceEnvironment {
  static let walletProviderURL = URL(string: "https://wallet-provider.eudiw.dev")!
  static let pidIssuerURL = "https://issuer.eudiw.dev"
  static let clientID = "eudiw-abca"
  static let authorizationRedirectURI = URL(string: "eu.europa.ec.euidi://authorization")!

  /// Key under which the PID issuer is registered with the wallet.
  static let pidIssuerName = "eudi_pid_issuer"
  /// ISO mdoc document type of the EU Person Identification Data.
  static let pidDocType = "eu.europa.ec.eudi.pid.1"
}
