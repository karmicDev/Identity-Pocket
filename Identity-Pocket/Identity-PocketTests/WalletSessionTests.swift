//
//  WalletSessionTests.swift
//  Identity-PocketTests
//
//  Created by karmic on 11/8/26.
//

import Testing
@testable import Identity_Pocket

@MainActor
struct WalletSessionTests {
  private struct SetupFailure: Error {}

  @Test func failedSetupEndsInFailedState() {
    let session = WalletSession(makeWallet: { throw SetupFailure() })
    session.initialize()

    guard case .failed = session.state else {
      Issue.record("Expected .failed, got \(session.state)")
      return
    }
  }

  @Test func retryAfterFailureCallsFactoryAgain() {
    var calls = 0
    let session = WalletSession(makeWallet: { calls += 1; throw SetupFailure() })

    session.initialize()
    session.initialize()

    #expect(calls == 2)
  }
}

@MainActor
struct WalletSessionIssuanceTests {
  private struct SetupFailure: Error {}

  @Test func issuingWithoutWalletChangesNothing() async {
    let session = WalletSession(makeWallet: { throw SetupFailure() })
    session.initialize()

    await session.issuePID()

    #expect(session.issuance == .idle)
    #expect(session.documents.isEmpty)
  }
}
