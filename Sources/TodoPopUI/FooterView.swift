import SwiftUI
import TodoPopKit

/// Footer: progress text for the visible day ("2 of 5 done" / "全部完成"), plus a roll-over
/// action on Today when unfinished tasks remain on earlier days.
struct FooterView: View {
    @Binding var selectedDay: Date
    let store: TodoStore

    var body: some View {
        let items = store.items(on: selectedDay)
        let done = items.filter(\.isCompleted).count
        let total = items.count
        let isToday = store.dayKey(selectedDay) == store.today()
        let backlog = store.unfinished(before: store.today()).count
        let allDone = total > 0 && done == total

        HStack(spacing: 8) {
            status(done: done, total: total, allDone: allDone)
                .font(.system(size: 11, weight: .medium))

            Spacer()

            if isToday && backlog > 0 {
                Button {
                    withAnimation(Theme.nav) { _ = store.rollOver(into: store.today()) }
                } label: {
                    Label("延期 \(backlog) 项", systemImage: "arrow.uturn.down")
                        .font(.system(size: 11, weight: .semibold))
                }
                .buttonStyle(CapsuleButtonStyle())
                .help("将之前未完成的 \(backlog) 项延期到今天，并显示延期图标")
                .transition(.scale.combined(with: .opacity))
            }
        }
        .padding(.horizontal, Theme.hPadding)
        .padding(.vertical, 9)
    }

    @ViewBuilder
    private func status(done: Int, total: Int, allDone: Bool) -> some View {
        if total == 0 {
            Text("暂无待办").foregroundStyle(.secondary)
        } else if allDone {
            Label("全部完成", systemImage: "checkmark.seal.fill")
                .foregroundStyle(Theme.accent)
        } else {
            Text("已完成 \(done) / \(total)").foregroundStyle(.secondary)
        }
    }
}
