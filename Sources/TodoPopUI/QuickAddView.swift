import SwiftUI
import TodoPopKit

/// Always-focused quick-add field, styled as a rounded input that highlights on focus.
/// Return commits a new task to the visible day.
struct QuickAddView: View {
    let day: Date
    let store: TodoStore

    @State private var text = ""
    @State private var priority = TodoItem.Priority.normal
    @State private var reminder: Date?
    @FocusState private var focused: Bool

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "plus")
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(focused ? AnyShapeStyle(Theme.accent) : AnyShapeStyle(.secondary))

            TextField("添加待办，回车保存…", text: $text)
                .textFieldStyle(.plain)
                .font(.system(size: 13))
                .focused($focused)
                .onSubmit(commit)
            TaskOptions(priority: priority, reminder: reminder, day: day) { level, date in
                priority = level
                reminder = date
                focused = true
            }
        }
        .padding(.horizontal, 11)
        .padding(.vertical, 8)
        .background(
            RoundedRectangle(cornerRadius: 9)
                .fill(focused ? Theme.fieldFillActive : Theme.fieldFill)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 9)
                .strokeBorder(Theme.accent.opacity(focused ? 0.55 : 0), lineWidth: 1)
        )
        .padding(.horizontal, Theme.hPadding)
        .animation(Theme.ease, value: focused)
        .onAppear { focused = true }
        .onChange(of: day) { reminder = nil }
    }

    private func commit() {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        withAnimation(Theme.pop) { var task = TodoItem(title: trimmed, day: store.dayKey(day), sortOrder: (store.items(on: day).last?.sortOrder ?? -1) + 1)
            task.priority = priority
            task.reminder = reminder
            store.put(task)
            priority = .normal
            reminder = nil }
        text = ""
        focused = true
    }
}
