import SwiftUI

struct TypeOnTVDrawer: View {
    @Bindable var session: SetupSession
    @Binding var isExpanded: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Button {
                withAnimation { isExpanded.toggle() }
            } label: {
                HStack {
                    Text("Type on TV")
                        .font(.headline)
                    Spacer()
                    Image(systemName: isExpanded ? "chevron.down" : "chevron.up")
                }
            }
            .buttonStyle(.plain)

            if isExpanded {
                Text("Use this if the TV asks for an email instead of a code.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                TextField("Email or text", text: $session.typeOnTVText)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .keyboardType(.emailAddress)
                    .textFieldStyle(.roundedBorder)
                HStack {
                    Button("Backspace") {
                        Task { await session.sendKey("Backspace") }
                    }
                    Button("Enter") {
                        Task { await session.sendKey("Enter") }
                    }
                    Spacer()
                    Button(session.isTypingOnTV ? "Typing…" : "Type on TV") {
                        Task { await session.typeOnTV() }
                    }
                    .disabled(session.typeOnTVText.isEmpty || session.isTypingOnTV)
                    .buttonStyle(.borderedProminent)
                }
            }
        }
        .padding(16)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .padding(.horizontal)
    }
}
