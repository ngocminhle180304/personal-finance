import SwiftUI
import SwiftData

/// Create or edit a subject. Validation lives in `SubjectDraft`; persistence in the repository.
struct SubjectEditorView: View {
    enum Mode: Identifiable {
        case create
        case edit(Subject)

        var id: String {
            switch self {
            case .create: return "create"
            case .edit(let subject): return subject.id.uuidString
            }
        }
    }

    let mode: Mode

    @Environment(\.theme) private var theme
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    @State private var draft = SubjectDraft()
    @State private var customColor: Color = Color(hex: SubjectColorPalette.defaultHex)
    @State private var errorMessage: String?
    @State private var didLoad = false
    @FocusState private var nameFocused: Bool

    private var isCreating: Bool {
        if case .create = mode { return true }
        return false
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    HStack(spacing: Metrics.spacingM) {
                        SubjectIconView(iconName: draft.iconName, colorHex: draft.colorHex, size: 56)
                        TextField("Tên môn học", text: $draft.name)
                            .font(.title3)
                            .focused($nameFocused)
                            .submitLabel(.done)
                            .accessibilityIdentifier("subjectEditor.name")
                    }
                    TextField("Mô tả (không bắt buộc)", text: $draft.summary, axis: .vertical)
                        .lineLimit(2...5)
                        .accessibilityIdentifier("subjectEditor.summary")
                }

                Section("Màu") {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 52), spacing: Metrics.spacingS)], spacing: Metrics.spacingS) {
                        ForEach(SubjectColorPalette.swatches) { swatch in
                            colorButton(hex: swatch.hex, name: LocalizedStringKey(swatch.nameKey))
                        }
                    }
                    ColorPicker(selection: $customColor, supportsOpacity: false) {
                        Text("Màu tuỳ chỉnh")
                    }
                    .onChange(of: customColor) { _, newValue in
                        if let hex = newValue.hexString() { draft.colorHex = hex }
                    }
                }

                Section("Biểu tượng") {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 52), spacing: Metrics.spacingS)], spacing: Metrics.spacingS) {
                        ForEach(SubjectIconCatalog.icons, id: \.self) { icon in
                            iconButton(icon)
                        }
                    }
                }

                if let errorMessage {
                    Section {
                        Label(errorMessage, systemImage: "exclamationmark.triangle")
                            .foregroundStyle(theme.destructive)
                            .accessibilityIdentifier("subjectEditor.error")
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(theme.background)
            .navigationTitle(isCreating ? Text("Môn học mới") : Text("Sửa môn học"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Huỷ") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Lưu", action: save)
                        .disabled(draft.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                        .keyboardShortcut(.return, modifiers: .command)
                        .accessibilityIdentifier("subjectEditor.save")
                }
            }
            .onAppear(perform: loadIfNeeded)
        }
    }

    private func colorButton(hex: String, name: LocalizedStringKey) -> some View {
        let selected = draft.colorHex.caseInsensitiveCompare(hex) == .orderedSame
        return Button {
            draft.colorHex = hex
        } label: {
            Circle()
                .fill(Color(hex: hex))
                .frame(width: 40, height: 40)
                .overlay(Circle().strokeBorder(selected ? theme.foreground : theme.separator, lineWidth: selected ? 3 : 1))
                .overlay {
                    if selected {
                        Image(systemName: "checkmark").font(.footnote.weight(.bold)).foregroundStyle(theme.onAccent)
                    }
                }
                .frame(width: Metrics.minTouchTarget, height: Metrics.minTouchTarget)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(name))
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private func iconButton(_ icon: String) -> some View {
        let selected = draft.iconName == icon
        return Button {
            draft.iconName = icon
        } label: {
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(selected ? theme.onAccent : theme.foreground)
                .frame(width: Metrics.minTouchTarget, height: Metrics.minTouchTarget)
                .background(
                    RoundedRectangle(cornerRadius: Metrics.controlRadius, style: .continuous)
                        .fill(selected ? theme.accent : theme.surface)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: Metrics.controlRadius, style: .continuous)
                        .strokeBorder(selected ? theme.accentStrong : theme.separator, lineWidth: 1)
                )
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(verbatim: icon))
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private func loadIfNeeded() {
        guard !didLoad else { return }
        didLoad = true
        if case .edit(let subject) = mode {
            draft = SubjectDraft(name: subject.name, iconName: subject.iconName, colorHex: subject.colorHex, summary: subject.summary)
            customColor = Color(hex: subject.colorHex)
        } else {
            nameFocused = true
        }
    }

    private func save() {
        let repository = SwiftDataSubjectRepository(context: modelContext)
        do {
            switch mode {
            case .create:
                try repository.create(draft)
            case .edit(let subject):
                try repository.update(subject, with: draft)
            }
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
