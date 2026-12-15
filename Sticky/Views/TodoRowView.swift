import SwiftUI

/// The left edge every row of a note shares: a narrow column for the mark (a
/// task's tick, the title's fold arrow), then the text.
enum NoteLayout {
    static let inset: CGFloat = 12
    static let markColumn: CGFloat = 18
    static let gap: CGFloat = 6
}

/// One task. It takes the task by value and only redraws when what it shows
/// changes (see `==`), so typing in one task doesn't redraw the others. Its
/// actions name the task by ID, never by position, so they stay right after
/// tasks are added, removed or sorted.
struct TodoRowView: View, Equatable {
    let task: TodoItem
    let colorTheme: StickyColorTheme
    let colorScheme: ColorScheme
    /// True while the list wants the caret put in this task
    let isFocusTarget: Bool
    let onTextChange: (String) -> Void
    let onToggle: () -> Void
    let onDelete: () -> Void
    let onSubmit: () -> Void
    let onCmdEnter: () -> Void
    let onBackspaceEmpty: () -> Void
    let onMoveUp: () -> Void
    let onMoveDown: () -> Void
    let onFocusGranted: () -> Void

    static func == (lhs: TodoRowView, rhs: TodoRowView) -> Bool {
        lhs.task == rhs.task
            && lhs.colorTheme == rhs.colorTheme
            && lhs.colorScheme == rhs.colorScheme
            && lhs.isFocusTarget == rhs.isFocusTarget
    }

    @State private var isHovering = false
    @State private var optionDown = false

    var body: some View {
        HStack(alignment: .top, spacing: NoteLayout.gap) {
            // Checkbox. While the pointer is on the row and ⌥ Option is held it
            // becomes the delete ×, so delete needs no space of its own and the
            // row never changes shape on hover.
            Button(action: {
                // Read the key at click time, so the action is right even if
                // the picture had not caught up yet.
                if NSEvent.modifierFlags.contains(.option) {
                    onDelete()
                } else {
                    onToggle()
                }
            }) {
                Image(systemName: checkboxSymbol)
                    .font(.system(size: 16))
                    .foregroundStyle(checkboxColor)
                    .frame(width: NoteLayout.markColumn)
                    // The tick shows the moment it's clicked, even while
                    // sorted tasks slide into place
                    .transaction { $0.animation = nil }
            }
            .buttonStyle(.plain)
            .help(showsDelete ? "Delete task" : "Hold ⌥ Option to delete")
            .accessibilityAction(named: "Delete task") { onDelete() }

            // Task text — custom text field that detects backspace on empty
            BackspaceTextField(
                text: task.title,
                onTextChange: onTextChange,
                placeholder: "New task...",
                font: .systemFont(ofSize: 13),
                textColor: NSColor(task.isCompleted
                    ? colorTheme.secondaryTextColor(for: colorScheme)
                    : colorTheme.textColor(for: colorScheme)),
                onBackspaceEmpty: {
                    DispatchQueue.main.async {
                        onBackspaceEmpty()
                    }
                },
                onSubmit: onSubmit,
                onCmdEnter: onCmdEnter,
                onMoveUp: onMoveUp,
                onMoveDown: onMoveDown,
                // Only this row's own ID, and only while it's the focus target.
                // Passing the list's token to every row made rows fight for focus.
                focusToken: isFocusTarget ? task.id : nil,
                onFocusGranted: onFocusGranted
            )
            .frame(maxWidth: .infinity, minHeight: 18)
        }
        .padding(.horizontal, NoteLayout.inset)
        .padding(.vertical, 3)
        .contentShape(Rectangle())
        .onHover { hovering in
            isHovering = hovering
        }
        // Watch ⌥ Option only while the pointer is on this row. Asking the
        // system directly works whether or not Sticky is the active app, which
        // a key event monitor would not for a floating sticky.
        .task(id: isHovering) {
            guard isHovering else {
                optionDown = false
                return
            }
            while !Task.isCancelled {
                let down = NSEvent.modifierFlags.contains(.option)
                if down != optionDown { optionDown = down }
                try? await Task.sleep(nanoseconds: 30_000_000)
            }
        }
    }

    /// The tick shows as a delete × while the row is hovered with ⌥ Option held.
    private var showsDelete: Bool { isHovering && optionDown }

    private var checkboxSymbol: String {
        if showsDelete { return "xmark.circle.fill" }
        return task.isCompleted ? "checkmark.circle.fill" : "circle"
    }

    private var checkboxColor: Color {
        if showsDelete { return Color.red.opacity(0.85) }
        return task.isCompleted
            ? Color.green.opacity(0.8)
            : colorTheme.checkboxColor(for: colorScheme)
    }
}
