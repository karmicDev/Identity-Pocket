//
//  WalletSession.swift
//  Identity-Pocket
//
//  Created by karmic on 11/8/26.
//

import Foundation
import EudiWalletKit
import Observation
import WalletStorage
import OSLog
import MdocDataModel18013
import MdocSecurity18013

@MainActor
@Observable
final class WalletSession {
  enum State {
    case idle
    case loading
    case ready(EudiWallet)
    case failed(message: String)
  }

  private(set) var state: State = .idle
  private(set) var documents: [WalletStorage.Document] = []
  private(set) var documentLoadError: String?
  private(set) var isLoadingDocuments = false
  private(set) var issuance: IssuanceStatus = .idle

  enum IssuanceStatus: Equatable {
    case idle
    case inProgress
    case failed(message: String)
  }

  private let logger = Logger(subsystem: "de.karmic.Identity-Pocket", category: "WalletSession")
  private let makeWallet: @MainActor () throws -> EudiWallet

  init(makeWallet: @escaping @MainActor () throws -> EudiWallet = WalletFactory.makeWallet) {
    self.makeWallet = makeWallet
  }

  var wallet: EudiWallet? {
    if case .ready(let wallet) = state { return wallet }
    return nil
  }

  func initialize() {
    switch state {
    case .ready, .loading: return
    case .idle, .failed: break
    }

    state = .loading

    do {
      state = .ready(try makeWallet())
    } catch {
      logger.error("Wallet setup failed: \(String(describing: error), privacy: .public)")
      state = .failed(message: "The wallet could not be set up.")
    }
  }

  func loadDocuments() async {
    guard let wallet, !isLoadingDocuments else { return }

    isLoadingDocuments = true
    documentLoadError = nil
    defer { isLoadingDocuments = false }

    do {
      documents = try await wallet.loadDocuments(status: .issued) ?? []
    } catch {
      logger.error("Loading documents failed: \(String(describing: error), privacy: .public)")
      documentLoadError = "Could not load stored credentials."
    }
  }

  /// Requests a PID from the reference issuer with OpenID4VCI.
  ///
  /// The kit runs the whole flow: wallet attestation, PAR, the authorization step
  /// in an `ASWebAuthenticationSession`, DPoP-bound token exchange, attested
  /// credential keys in the Secure Enclave, and storage of the issued credential.
  func issuePID() async {
    guard let wallet, issuance != .inProgress else { return }
    issuance = .inProgress

    do {
      let response = try await wallet.issueDocuments(
        issuerName: ReferenceEnvironment.pidIssuerName,
        docTypeIdentifiers: [.msoMdoc(docType: ReferenceEnvironment.pidDocType)],
        keyOptions: KeyOptions(secureAreaName: SecureEnclaveSecureArea.name)
      )

      for failure in response.failures {
        logger.error("PID issuance failed for \(failure.configurationIdentifier, privacy: .public): \(String(describing: failure.error), privacy: .public)")
      }

      if response.documents.isEmpty {
        issuance = .failed(message: "The issuer did not return a credential.")
      } else if response.documents.contains(where: { $0.status != .issued }) {
        issuance = .failed(message: "The issuer asked for a step Identity Pocket does not support yet.")
      } else {
        issuance = .idle
      }
    } catch {
      logger.error("PID issuance failed: \(String(describing: error), privacy: .public)")
      issuance = .failed(message: "The PID could not be issued.")
    }

    await loadDocuments()
  }

  func dismissIssuanceError() {
    issuance = .idle
  }
}
