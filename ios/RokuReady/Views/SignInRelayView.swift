import SwiftUI

struct SignInRelayView: View {
    @Bindable var session: SetupSession
    @State private var showKeyboard = false

    var body: some View {
        VStack(spacing: 20) {
            if let item = session.currentRelayItem {
                ProgressView(value: Double(session.relayIndex + 1), total: Double(max(session.selectedItems.count, 1)))
                    .padding(.horizontal)

                Text("\(session.relayIndex + 1) of \(session.selectedItems.count)")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.secondary)

                VStack(alignment: .leading, spacing: 12) {
                    Text(item.app.name)
                        .font(.largeTitle.bold())
                    Text(item.app.hint)
                        .foregroundStyle(.secondary)
                    if let status = session.statusMessage {
                        Text(status)
                            .font(.footnote)
                    }
                    if let error = session.errorMessage {
                        Text(error)
                            .font(.footnote)
                            .foregroundStyle(.red)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(20)
                .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
                .padding(.horizontal)

                Button("Open on TV & Sign In") {
                    Task { await session.openOnTVAndSignIn() }
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .padding(.horizontal)

                HStack(spacing: 12) {
                    Button("Skip") { session.skip() }
                        .buttonStyle(.bordered)
                        .controlSize(.large)
                    Button("Done") { session.markDone() }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.large)
                }
                .padding(.horizontal)

                TypeOnTVDrawer(session: session, isExpanded: $showKeyboard)

                Spacer()
            } else {
                ContentUnavailableView("All set", systemImage: "checkmark.circle", description: Text("You can come back later to re-sign in."))
            }
        }
        .padding(.top, 12)
        .navigationTitle("Sign in")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: safariPresented) {
            if let url = session.safariURL {
                SafariView(url: url)
                    .ignoresSafeArea()
            }
        }
    }

    private var safariPresented: Binding<Bool> {
        Binding(
            get: { session.safariURL != nil },
            set: { presented in
                if !presented { session.safariURL = nil }
            }
        )
    }
}
