//
//  WalletView.swift
//  Identity-Pocket
//
//  Created by karmic on 11/8/26.
//

import SwiftUI
import WalletStorage

struct WalletView: View {
  @Environment(WalletSession.self) private var walletSession

  var body: some View {
    NavigationStack {
      Group {
        if let error = walletSession.documentLoadError {
          ContentUnavailableView {
            Label("Credentials unavailable", systemImage: "exclamationmark.triangle")
          } description: {
            Text(error)
          } actions: {
            Button("Retry") { Task { await walletSession.loadDocuments() } }
          }
        } else if walletSession.documents.isEmpty {
          if walletSession.isLoadingDocuments {
            ProgressView("Loading credentials…")
          } else {
            ContentUnavailableView {
              Label("No credentials yet", systemImage: "wallet.bifold")
            } description: {
              Text("Add a test PID from the EU reference issuer. It uses fictional identity data.")
            } actions: {
              Button("Add test PID") { Task { await walletSession.issuePID() } }
                .buttonStyle(.borderedProminent)
                .disabled(isIssuing)
            }
          }
        } else {
          List(walletSession.documents) { document in
            VStack(alignment: .leading) {
              Text(document.displayName ?? document.docType)
              Text(String(describing: document.docDataFormat))
                .font(.subheadline)
                .foregroundStyle(.secondary)
            }
          }
        }
      }
      .navigationTitle("Your wallet")
      .toolbar {
        ToolbarItem(placement: .primaryAction) {
          Button("Add test PID", systemImage: "plus") {
            Task { await walletSession.issuePID() }
          }
          .disabled(isIssuing)
        }
      }
      .overlay {
        if isIssuing {
          ProgressView("Requesting PID…")
            .padding()
            .background(.regularMaterial, in: .rect(cornerRadius: 12))
        }
      }
      .alert("PID not issued", isPresented: issuanceFailed) {
        Button("OK", role: .cancel) {}
      } message: {
        if case .failed(let message) = walletSession.issuance {
          Text(message)
        }
      }
    }
    .task { await walletSession.loadDocuments() }
  }
}

private extension WalletView {
  var isIssuing: Bool {
    walletSession.issuance == .inProgress
  }

  var issuanceFailed: Binding<Bool> {
    Binding(
      get: {
        if case .failed = walletSession.issuance { return true }
        return false
      },
      set: { isPresented in
        if !isPresented { walletSession.dismissIssuanceError() }
      }
    )
  }
}

#Preview {
  WalletView()
    .environment(WalletSession())
}
