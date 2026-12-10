# Identity Pocket

[![CI](https://github.com/karmicDev/Identity-Pocket/actions/workflows/ci.yml/badge.svg)](https://github.com/karmicDev/Identity-Pocket/actions/workflows/ci.yml)

A native SwiftUI wallet that explores the European Digital Identity (EUDI) ecosystem on iOS: wallet attestation, credential issuance with OpenID4VCI, and privacy-preserving age verification with OpenID4VP.

It runs against the public EUDI reference services (wallet provider, PID issuer, verifier) using the official [EUDI iOS Wallet Kit](https://github.com/eu-digital-identity-wallet/eudi-lib-ios-wallet-kit). Protocols and cryptography come from the maintained EUDI libraries; this project owns the app architecture, the trust and consent flows, and the tests around them.

> This is an educational portfolio project, not a certified EUDI Wallet. It only ever handles fictional test identities from the reference issuer.

## What works today

- **Wallet setup as an explicit state machine.** `WalletSession` moves through `idle → loading → ready | failed`, so the UI cannot show a wallet and an error at the same time. Failures are logged with `os.Logger` and only error types are marked public.
- **Wallet attestation against the EU reference Wallet Provider.** `WalletProviderClient` implements the kit's `WalletAttestationsProvider` and fetches the Wallet Instance Attestation (`wallet-instance-attestation/jwk`) and key attestations (`key-attestation/jwk-set`). A debug inspector in Settings requests a real attestation and decodes it.
- **Credential list with honest states.** Loading, empty, error and content each have exactly one representation.
- **Swift 6 language mode** with default MainActor isolation. Protocol and networking code is explicitly `nonisolated`, and closure types carry their actor isolation.
- **Tests in Swift Testing**, including parameterised tests, run on every push by GitHub Actions.

## Roadmap

| Milestone | What it demonstrates | Status |
| --- | --- | --- |
| Foundation | iPhone-only Swift 6 project, EUDI Wallet Kit integrated, wallet session state machine | Done |
| Wallet trust | Wallet Instance Attestation and key attestation from the reference Wallet Provider, tested client | Done |
| PID issuance | OpenID4VCI authorization code flow with PAR, DPoP and attested keys; PID stored and listed | In progress |
| Credential details | Readable claims for mso_mdoc and SD-JWT VC; validity and issuer shown | Planned |
| Age sharing | OpenID4VP + DCQL request for `age_over_18`, relying party check, consent, Face ID | Planned |
| Proximity | ISO/IEC 18013-5 presentation via QR engagement and BLE | Planned |
| Lifecycle | Token Status List checks, transaction log in the Activity tab, deletion | Planned |
| Showcase | Threat model, accessibility pass, screenshots and a short video | Planned |

## How the trust chain fits together

```
Wallet Provider ──(Wallet Instance Attestation, key attestation)──▶ Identity Pocket
                                                                     │
PID Issuer ◀──(OpenID4VCI: WIA + PoP, attested credential keys)──────┘
                                                                     │
Verifier ◀──(OpenID4VP: only the requested claim, e.g. age_over_18)──┘
```

Every certificate chain is validated against the EUDI reference trusted lists (`TrustConfiguration(trustSource: .etsi(.eudiRef))`), never against roots that arrive inside a token.

## Run the project

1. Open `Identity-Pocket/Identity-Pocket.xcodeproj` in Xcode 26.2 or later.
2. Select the `Identity-Pocket` scheme.
3. Run on a physical iPhone for anything that touches keys. The Secure Enclave is not reliably available in the Simulator.
4. Run the unit tests with Command-U.

## Engineering principles

- Use maintained EUDI libraries for protocols and cryptography; never reimplement them.
- Introduce an abstraction only when a test or an integration needs it.
- Never commit real identity data, PINs, secrets or private keys, and never log credential contents.
- Keep preview data, received credentials, sent presentations and verifier acceptance clearly distinct in the UI.

## References

- [EUDI Architecture and Reference Framework](https://github.com/eu-digital-identity-wallet/eudi-doc-architecture-and-reference-framework)
- [EUDI iOS Wallet Kit](https://github.com/eu-digital-identity-wallet/eudi-lib-ios-wallet-kit)
- [EUDI iOS reference application](https://github.com/eu-digital-identity-wallet/eudi-app-ios-wallet-ui)
- [OpenID for Verifiable Credential Issuance 1.0](https://openid.net/specs/openid-4-verifiable-credential-issuance-1_0.html)
- [OpenID for Verifiable Presentations 1.0](https://openid.net/specs/openid-4-verifiable-presentations-1_0.html)
- [OAuth 2.0 Attestation-Based Client Authentication](https://datatracker.ietf.org/doc/draft-ietf-oauth-attestation-based-client-auth/)
- [AusweisApp SDK](https://www.ausweisapp.bund.de/software-development-kit-sdk)
