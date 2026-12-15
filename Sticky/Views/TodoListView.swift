import SwiftUI

struct TodoListView: View {
    @Binding var sticky: StickyNote
    let colorScheme: ColorScheme
    let onTaskCompleted: (UUID) -> Void
    /// Reports (full content height, visible viewport height) so the parent can
    /// fit-to-content resize the window.
    var onMetrics: ((CGFloat, CGFloat) -> Void)? = nil

    @State private var focusToken: UUID?
    /// Only flips when tasks first slide under the title or come back out,
    /// so scrolling doesn't redraw the list on every frame
    @State private var canScrollUp = false
    /// Last measured height of all tasks; a plain box so storing it redraws nothing
    @State private var measured = MeasuredHeight()

    /// Hairline under the title once tasks have scrolled up beneath it
    private var scrollHintColor: Color {
        sticky.colorTheme.textColor(for: colorScheme).opacity(0.15)
    }

    var body: some View {
        GeometryReader { outer in
            let viewport = outer.size.height

            ScrollViewReader { proxy in
                ScrollView {
                    VStack(spacing: 0) {
                        ForEach(sticky.tasks) { task in
                            TodoRowView(
                                task: task,
                                colorTheme: sticky.colorTheme,
                                colorScheme: colorScheme,
                                isFocusTarget: focusToken == task.id,
                                onTextChange: { text in
                                    setTitle(of: task.id, to: text)
                                },
                                onToggle: {
                                    toggleTask(task.id)
                                },
                                onDelete: {
                                    deleteAndFocusPrevious(task.id, proxy: proxy)
                                },
                                onSubmit: {
                                    addNewTaskAfter(task.id, proxy: proxy)
                                },
                                onCmdEnter: {
                                    toggleTask(task.id)
                                },
                                onBackspaceEmpty: {
                                    deleteAndFocusPrevious(task.id, proxy: proxy)
                                },
                                onMoveUp: {
                                    focusPreviousTask(from: task.id, proxy: proxy)
                                },
                                onMoveDown: {
                                    focusNextTask(from: task.id, proxy: proxy)
                                },
                                onFocusGranted: {
                                    // Clear the token so it doesn't re-fire on every SwiftUI update
                                    focusToken = nil
                                }
                            )
                            // Rows whose task, colours and focus are unchanged aren't redrawn
                            .equatable()
                            .id(task.id)
                        }
                    }
                    .background(
                        GeometryReader { inner in
                            Color.clear.preference(
                                key: ScrollMetricsKey.self,
                                value: ScrollMetrics(
                                    contentHeight: inner.size.height,
                                    offset: -inner.frame(in: .named("stickyScroll")).minY
                                )
                            )
                        }
                    )
                }
                .coordinateSpace(name: "stickyScroll")
                .onPreferenceChange(ScrollMetricsKey.self) { metrics in
                    measured.height = metrics.contentHeight
                    let up = metrics.offset > 4
                    if up != canScrollUp { canScrollUp = up }
                    onMetrics?(metrics.contentHeight, viewport)
                }
                .onChange(of: viewport) { _, h in
                    onMetrics?(measured.height, h)
                }
            }
            // Scroll hint: a hairline under the title while tasks sit beneath it.
            // (The bottom of the list is the window's own edge, so it needs none.)
            .overlay(alignment: .top) {
                scrollHintColor
                    .frame(height: 1)
                    .allowsHitTesting(false)
                    .opacity(canScrollUp ? 1 : 0)
            }
        }
    }

    // MARK: - Toggle

    private func toggleTask(_ taskID: UUID) {
        let wasCompleted = sticky.tasks.first(where: { $0.id == taskID })?.isCompleted ?? false
        sticky.toggleTask(id: taskID)
        if !wasCompleted {
            onTaskCompleted(taskID)
        }
        // Only the sorting moves; the tick itself shows at once
        if sticky.autoSortCompleted {
            withAnimation(.easeInOut(duration: 0.2)) {
                sticky.applyAutoSort()
            }
        }
    }

    private func setTitle(of taskID: UUID, to text: String) {
        guard let index = sticky.tasks.firstIndex(where: { $0.id == taskID }),
              sticky.tasks[index].title != text else { return }
        sticky.tasks[index].title = text
    }

    // MARK: - Arrow Key Navigation

    private func focusPreviousTask(from currentID: UUID, proxy: ScrollViewProxy) {
        guard let index = sticky.tasks.firstIndex(where: { $0.id == currentID }) else { return }
        guard index > 0 else { return }
        let targetID = sticky.tasks[index - 1].id
        requestFocus(targetID, proxy: proxy, anchor: .center)
    }

    private func focusNextTask(from currentID: UUID, proxy: ScrollViewProxy) {
        guard let index = sticky.tasks.firstIndex(where: { $0.id == currentID }) else { return }
        guard index < sticky.tasks.count - 1 else { return }
        let targetID = sticky.tasks[index + 1].id
        requestFocus(targetID, proxy: proxy, anchor: .center)
    }

    // MARK: - Task Management

    private func addNewTaskAfter(_ afterID: UUID, proxy: ScrollViewProxy) {
        guard let index = sticky.tasks.firstIndex(where: { $0.id == afterID }) else { return }
        let sortOrder = sticky.tasks[index].sortOrder + 1
        for i in sticky.tasks.indices where sticky.tasks[i].sortOrder >= sortOrder {
            sticky.tasks[i].sortOrder += 1
        }
        let newTask = TodoItem(sortOrder: sortOrder)
        sticky.tasks.insert(newTask, at: index + 1)
        sticky.lastModifiedAt = Date()

        requestFocus(newTask.id, proxy: proxy, anchor: .center)
    }

    private func deleteAndFocusPrevious(_ taskID: UUID, proxy: ScrollViewProxy) {
        guard let index = sticky.tasks.firstIndex(where: { $0.id == taskID }) else { return }
        // Don't delete the very last task
        guard sticky.tasks.count > 1 else { return }

        // Find the task to focus after deletion (previous, or next if first)
        let focusID: UUID?
        if index > 0 {
            focusID = sticky.tasks[index - 1].id
        } else {
            focusID = sticky.tasks[1].id
        }

        // Gone at once; the caret moves to the task before it
        sticky.deleteTask(id: taskID)
        if let id = focusID {
            requestFocus(id, proxy: proxy, anchor: .center)
        }
    }

    private func requestFocus(_ taskID: UUID, proxy: ScrollViewProxy, anchor: UnitPoint) {
        // Clear first so if the same ID is requested again, it registers as a new token
        focusToken = nil
        DispatchQueue.main.async {
            focusToken = taskID
            withAnimation(.easeOut(duration: 0.1)) {
                proxy.scrollTo(taskID, anchor: anchor)
            }
        }
    }
}

// MARK: - Scroll metrics

final class MeasuredHeight {
    var height: CGFloat = 0
}

struct ScrollMetrics: Equatable {
    var contentHeight: CGFloat = 0
    var offset: CGFloat = 0
}

struct ScrollMetricsKey: PreferenceKey {
    static var defaultValue = ScrollMetrics()
    static func reduce(value: inout ScrollMetrics, nextValue: () -> ScrollMetrics) {
        // Views that measure nothing report the empty default; letting that
        // win wiped out the real measurement, so only a real one replaces it.
        let next = nextValue()
        if next.contentHeight > 0 { value = next }
    }
}
