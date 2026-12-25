import SwiftUI

struct AppLineupView: View {
    @Bindable var session: SetupSession
    @State private var showCopySheet = false

    var body: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 6) {
                    Text(session.target?.displayName ?? "This TV")
                        .font(.title2.bold())
                    Text("Turn on the apps you want to sign in. Installed apps are marked.")
                        .foregroundStyle(.secondary)
                }
                .listRowBackground(Color.clear)
            }

            if let sourceName = session.matchedSourceName {
                Section {
                    Button {
                        session.clearLineupMatch()
                    } label: {
                        Text(LineupClone.matchingPillTitle(sourceName: sourceName))
                            .font(.footnote.weight(.semibold))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(.thinMaterial, in: Capsule())
                    }
                    .buttonStyle(.plain)
                    .listRowBackground(Color.clear)
                }
            }

            if session.isLoadingLineup {
                Section {
                    ProgressView("Reading apps from the Roku…")
                }
            }

            if session.isMatchingLineup, !session.missingMatchedApps.isEmpty {
                Section("Missing from this TV") {
                    ForEach(session.missingMatchedApps) { item in
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(item.app.name)
                                    .font(.headline)
                                Text("On \(session.matchedSourceName ?? "the other TV")")
                                    .font(.footnote)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Button("Install on TV") {
                                Task { await session.openStore(for: item) }
                            }
                            .font(.subheadline)
                        }
                    }
                }
            }

            Section("Apps") {
                ForEach(session.visibleLineup) { item in
                    lineupRow(item)
                }
            }

            if session.canCopyLineup {
                Section {
                    Button("Copy lineup from another TV") {
                        showCopySheet = true
                    }
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }

            if let status = session.statusMessage {
                Section {
                    Text(status).foregroundStyle(.secondary)
                }
            }
            if let error = session.errorMessage {
                Section {
                    Text(error).foregroundStyle(.red)
                }
            }
        }
        .navigationTitle("App lineup")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if session.canCopyLineup {
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        Button("Copy lineup from another TV") {
                            showCopySheet = true
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                    }
                    .accessibilityLabel("More")
                }
            }
        }
        .safeAreaInset(edge: .bottom) {
            Button(continueTitle) {
                session.startRelay()
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .disabled(session.selectedItems.isEmpty || session.isLoadingLineup)
            .padding()
            .frame(maxWidth: .infinity)
            .background(.bar)
        }
        .sheet(isPresented: $showCopySheet) {
            CopyLineupSheet(session: session)
        }
        .task {
            if session.lineup.isEmpty {
                await session.loadLineup()
            }
        }
    }

    private var continueTitle: String {
        let count = session.selectedItems.count
        if count == 0 { return "Pick at least one app" }
        if count == 1 { return "Sign in to 1 app" }
        return "Sign in to \(count) apps"
    }

    @ViewBuilder
    private func lineupRow(_ item: LineupItem) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Toggle(isOn: Binding(
                get: { item.selected },
                set: { _ in session.toggle(item) }
            )) {
                VStack(alignment: .leading, spacing: 2) {
                    HStack {
                        Text(item.app.name)
                            .font(.headline)
                        if item.completed {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundStyle(.green)
                        }
                    }
                    Text(statusText(for: item))
                        .font(.footnote)
                        .foregroundStyle(item.installedOnTarget ? .green : .secondary)
                }
            }

            HStack {
                if item.missingFromTarget {
                    Button("Install on TV") {
                        Task { await session.openStore(for: item) }
                    }
                    .font(.subheadline)
                }
                if item.completed {
                    Button("Re-sign in") {
                        if !item.selected {
                            session.toggle(item)
                        }
                        session.startRelay(at: item.id)
                    }
                    .font(.subheadline.weight(.semibold))
                }
            }
        }
        .padding(.vertical, 4)
    }

    private func statusText(for item: LineupItem) -> String {
        if item.installedOnTarget {
            return "Already on this TV"
        }
        if item.onSourceOnly, let sourceName = session.matchedSourceName {
            return "On \(sourceName), missing here"
        }
        return "Not installed on this TV"
    }
}
