//
//  WalletFactory.swift
//  Identity-Pocket
//
//  Created by karmic on 11/8/26.
//

import Foundation
import EudiWalletKit
import MdocDataModel18013
import MdocSecurity18013

enum WalletFactory {
  static func makeWallet() throws -> EudiWallet {
    let configuration = EudiWalletConfiguration(
      serviceName: "de.karmic.Identity-Pocket.wallet",
      userAuthenticationRequired: true
    )
    let trustConfiguration = TrustConfiguration(
      trustSource: .etsi(.eudiRef)
    )

    return try EudiWallet(
      eudiWalletConfig: configuration,
      trustConfig: trustConfiguration,
      openID4VciConfigurations: [
        ReferenceEnvironment.pidIssuerName: pidIssuerConfiguration()
      ]
    )
  }

  /// OpenID4VCI settings for the reference PID issuer.
  ///
  /// The library defaults already follow HAIP: PAR is required, DPoP is required
  /// and only attested proofs are accepted. The wallet provider client supplies
  /// the Wallet Instance Attestation and the key attestations those defaults need.
  static func pidIssuerConfiguration() -> OpenId4VciConfiguration {
    OpenId4VciConfiguration(
      credentialIssuerURL: ReferenceEnvironment.pidIssuerURL,
      clientId: ReferenceEnvironment.clientID,
      keyAttestationsConfig: KeyAttestationConfiguration(
        walletAttestationsProvider: WalletProviderClient(
          baseURL: ReferenceEnvironment.walletProviderURL
        ),
        popKeyOptions: KeyOptions(secureAreaName: SecureEnclaveSecureArea.name)
      ),
      authFlowRedirectionURI: ReferenceEnvironment.authorizationRedirectURI
    )
  }
}
