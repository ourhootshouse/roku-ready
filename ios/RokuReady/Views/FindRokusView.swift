import SwiftUI

struct FindRokusView: View {
    @Bindable var session: SetupSession
    var pathObserver: PathObserver
    @State private var showManualIP = false

    var body: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 10) {
                    Text("Find your Roku")
                        .font(.largeTitle.bold())
                    Text("Stay on the same Wi-Fi as the TV. No remote needed.")
                        .foregroundStyle(.secondary)
                }
                .listRowInsets(EdgeInsets(top: 8, leading: 4, bottom: 8, trailing: 4))
                .listRowBackground(Color.clear)
            }

            Section {
                if session.isScanning {
                    VStack(alignment: .leading, spacing: 8) {
                        ProgressView(value: session.scanProgress.fraction)
                        Text("Scanning \(session.scanProgress.completed) of \(session.scanProgress.total)")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 4)
                } else {
                    Text(session.scanMessage)
                        .foregroundStyle(.secondary)
                }

                if !pathObserver.isSatisfied || !pathObserver.usesWiFi {
                    Text("Wi-Fi looks off. Connect to the same network as the Roku.")
                        .font(.footnote)
                        .foregroundStyle(.orange)
                }

                Button(session.isScanning ? "Scanning…" : "Scan again") {
                    Task { await session.scan() }
                }
                .disabled(session.isScanning)
            }

            if !session.devices.isEmpty {
                Section("On this Wi-Fi") {
                    ForEach(session.devices) { device in
                        deviceRow(device)
                    }
                }
            }

            Section {
                Button(showManualIP ? "Hide manual IP" : "Enter TV IP manually") {
                    showManualIP.toggle()
                }
                if showManualIP {
                    TextField("192.168.1.42", text: $session.manualIP)
                        .keyboardType(.decimalPad)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    Button("Find this IP") {
                        Task { await session.addManualIP() }
                    }
                }
            } footer: {
                Text("Allow Local Network if iOS asks. Roku Ready never asks for streaming passwords. Sign-in happens on each service’s official page.")
            }

            if let errorMessage = session.errorMessage {
                Section {
                    Text(errorMessage)
                        .foregroundStyle(.red)
                }
            }
        }
        .navigationTitle("Roku Ready")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            if session.devices.isEmpty && !session.isScanning {
                await session.scan()
            }
        }
    }

    @ViewBuilder
    private func deviceRow(_ device: RokuDevice) -> some View {
        let saved = session.record(for: device)
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(device.displayName)
                        .font(.headline)
                    Text(device.modelName.isEmpty ? device.ip : "\(device.modelName) · \(device.ip)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                if let saved, !saved.completedAppIDs.isEmpty {
                    Text("\(saved.completedAppIDs.count) signed in")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.green)
                }
            }

            Button("Set up this TV") {
                Task { await session.chooseTarget(device) }
            }
            .buttonStyle(.borderedProminent)

            if session.devices.count > 1 {
                if session.source?.id == device.id {
                    Text("Using this TV as the app match source")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                } else {
                    Button("Match apps from this TV") {
                        session.source = device
                    }
                    .font(.subheadline)
                }
            }
        }
        .padding(.vertical, 6)
    }
}
