import SwiftUI

struct AppLineupView: View {
    @Bindable var session: SetupSession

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

            if session.devices.count > 1 {
                Section("Match apps from") {
                    Picker("Source Roku", selection: sourceBinding) {
                        Text("None").tag(Optional<String>.none)
                        ForEach(session.devices.filter { $0.id != session.target?.id }) { device in
                            Text(device.displayName).tag(Optional(device.id))
                        }
                    }
                }
            }

            if session.isLoadingLineup {
                Section {
                    ProgressView("Reading apps from the Roku…")
                }
            }

            Section("Apps") {
                ForEach(session.lineup) { item in
                    lineupRow(item)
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

    private var sourceBinding: Binding<String?> {
        Binding(
            get: { session.source?.id },
            set: { newValue in
                let device = session.devices.first { $0.id == newValue }
                Task { await session.chooseSource(device) }
            }
        )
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
                    Button("Add from Roku Store") {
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
        if item.onSourceOnly, let source = session.source {
            return "On \(source.displayName), missing here"
        }
        return "Not installed on this TV"
    }
}
