import SwiftUI

struct CopyLineupSheet: View {
    @Bindable var session: SetupSession
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                if session.copySourceCandidates.isEmpty {
                    Text("Looking for other Roku TVs…")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(session.copySourceCandidates) { candidate in
                        Button {
                            Task {
                                await session.copyLineup(from: candidate)
                                if session.isMatchingLineup {
                                    dismiss()
                                }
                            }
                        } label: {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(candidate.displayName)
                                    .foregroundStyle(.primary)
                                Text(candidate.subtitle)
                                    .font(.footnote)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .disabled(session.isCopyingLineup)
                    }
                }

                if session.isCopyingLineup {
                    ProgressView("Reading apps…")
                }

                if let error = session.errorMessage {
                    Text(error)
                        .foregroundStyle(.red)
                }
            }
            .navigationTitle("Copy lineup")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
            .task {
                session.copySourceCandidates = session.copySources
                await session.prepareCopySources()
            }
        }
        .presentationDetents([.medium, .large])
    }
}
