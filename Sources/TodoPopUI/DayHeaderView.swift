import SwiftUI
import AppKit
import TodoPopKit

/// Header: ‹ · day title + date (with a "今天" jump pill when off-today) · › · overflow.
/// Swipe horizontally across the title to change days. ⌘[ / ⌘] also navigate.
struct DayHeaderView: View {
    @Binding var selectedDay: Date
    @Binding var forward: Bool
    let store: TodoStore

    private var isToday: Bool { store.dayKey(selectedDay) == store.today() }

    var body: some View {
        HStack(spacing: 4) {
            IconHoverButton(systemName: "chevron.left") { go(-1) }
                .keyboardShortcut("[", modifiers: .command)

            Spacer(minLength: 0)

            VStack(spacing: 2) {
                Text(store.relativeTitle(for: selectedDay))
                    .font(.system(size: 15, weight: .semibold))
                    .contentTransition(.numericText())

                HStack(spacing: 6) {
                    Text(store.subtitle(for: selectedDay))
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)

                    if !isToday {
                        Button(action: jumpToToday) {
                            Text("今天")
                                .font(.system(size: 10, weight: .semibold))
                                .padding(.horizontal, 6)
                                .padding(.vertical, 1)
                                .background(Capsule().fill(Theme.accent.opacity(0.18)))
                                .foregroundStyle(Theme.accent)
                        }
                        .buttonStyle(.plain)
                        .transition(.scale.combined(with: .opacity))
                        .help("回到今天 (⌘T)")
                    }
                }
            }
            .contentShape(Rectangle())
            .gesture(daySwipe)

            Spacer(minLength: 0)

            if store.syncEnabled {
                Image(systemName: "checkmark.icloud")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(Theme.accent)
                    .help("已开启 iCloud 同步")
                    .transition(.opacity)
            }

            IconHoverButton(systemName: "chevron.right") { go(1) }
                .keyboardShortcut("]", modifiers: .command)

            overflowMenu
        }
        .padding(.horizontal, 10)
        .padding(.top, 12)
        .padding(.bottom, 10)
        .animation(Theme.ease, value: store.syncEnabled)
    }

    /// Horizontal swipe to change days — scoped to the title area so it never steals taps
    /// from the chevron or overflow buttons.
    private var daySwipe: some Gesture {
        DragGesture(minimumDistance: 24)
            .onEnded { value in
                if value.translation.width > 36 { go(-1) }       // swipe right → older
                else if value.translation.width < -36 { go(1) }  // swipe left → newer
            }
    }

    private var overflowMenu: some View {
        Menu {
            // ⌘[ / ⌘] live on the chevrons; keep these as plain menu entries to avoid
            // registering the same shortcut on two controls.
            Button("前一天") { go(-1) }
            Button("后一天") { go(1) }
            Button("回到今天") { jumpToToday() }.keyboardShortcut("t", modifiers: .command)
            Divider()
            Button("按优先级排序") { store.sortPriority(selectedDay) }
            if isToday && store.unfinished(before: store.today()).count > 0 {
                Button("将未完成任务延期到今天") { _ = store.rollOver(into: store.today()) }
            }
            Button("清除当天已完成的任务") { store.clearCompleted(on: selectedDay) }
            Divider()
            if store.iCloudAvailable {
                Toggle("通过 iCloud 同步", isOn: Binding(
                    get: { store.syncEnabled },
                    set: { store.setSyncEnabled($0) }
                ))
            } else {
                Button("iCloud 云盘不可用") {}.disabled(true)
            }
            Divider()
            Button("退出 TodoPop") { NSApplication.shared.terminate(nil) }
                .keyboardShortcut("q", modifiers: .command)
        } label: {
            Image(systemName: "ellipsis")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(.secondary)
                .frame(width: 26, height: 26)
                .contentShape(Circle())
        }
        .menuStyle(.borderlessButton)
        .menuIndicator(.hidden)
        .fixedSize()
    }

    private func go(_ delta: Int) {
        withAnimation(Theme.nav) {
            forward = delta > 0
            selectedDay = store.addingDays(delta, to: selectedDay)
        }
    }

    private func jumpToToday() {
        let target = store.today()
        withAnimation(Theme.nav) {
            forward = store.dayKey(selectedDay) < target
            selectedDay = target
        }
    }
}
