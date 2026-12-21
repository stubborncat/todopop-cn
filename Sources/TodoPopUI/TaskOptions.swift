import AppKit
import SwiftUI
import TodoPopKit

private extension TodoItem.Priority {
    var tagColor: NSColor {
        switch self {
        case .high: .systemRed
        case .normal: .systemOrange
        case .low: .systemBlue
        }
    }

    // A non-template image keeps the tag color in native macOS menus.
    var tagImage: NSImage {
        let color = tagColor
        let image = NSImage(size: NSSize(width: 16, height: 16), flipped: false) { rect in
            color.setFill()
            NSBezierPath(ovalIn: rect.insetBy(dx: 2.5, dy: 2.5)).fill()
            return true
        }
        image.isTemplate = false
        return image
    }
}

struct TaskOptions: View {
    let priority: TodoItem.Priority
    let reminder: Date?
    let day: Date
    let save: (TodoItem.Priority, Date?) -> Void
    @State private var showing = false
    @State private var draft = Date()
    var body: some View {
        Menu {
            Picker("优先级", selection: Binding(
                get: { priority },
                set: { save($0, reminder) }
            )) {
                ForEach(TodoItem.Priority.allCases, id: \.self) { level in
                    Label {
                        Text(level.rawValue)
                    } icon: {
                        Image(nsImage: level.tagImage).renderingMode(.original)
                    }.tag(level)
                }
            }.pickerStyle(.inline).labelsHidden()
        } label: {
            Image(nsImage: priority.tagImage).renderingMode(.original)
                .frame(width: 20, height: 22)
                .contentShape(Rectangle())
        }.menuStyle(.borderlessButton).menuIndicator(.hidden).fixedSize()
        .accessibilityLabel("优先级")
        .accessibilityValue(priority.rawValue)
        .help("优先级 · " + priority.rawValue)
        Button {
            let nine = Calendar.current.date(bySettingHour: 9, minute: 0, second: 0, of: day) ?? Date()
            draft = reminder ?? max(nine, Date().addingTimeInterval(600))
            showing = true
        } label: {
            Image(systemName: reminder == nil ? "bell" : "bell.fill")
                .foregroundStyle(reminder == nil ? Color.secondary : Color.accentColor)
        }.buttonStyle(.plain)
        .help(reminder?.formatted(date: .abbreviated, time: .shortened) ?? "设置提醒")
        .popover(isPresented: $showing) {
            VStack(alignment: .leading, spacing: 12) {
                Text("定时提醒").font(.headline)
                DatePicker("提醒时间", selection: $draft, displayedComponents: [.date,.hourAndMinute])
                    .labelsHidden().datePickerStyle(.field)
                if minute <= Date() { Text("请选择未来的时间").font(.caption).foregroundStyle(.orange) }
                HStack {
                    if reminder != nil { Button("移除提醒") { save(priority,nil); showing = false } }
                    Spacer()
                    Button("取消") { showing = false }
                    Button("确定") { save(priority, minute); showing = false }.disabled(minute <= Date())
                }
            }.padding().frame(width: 278)
        }
    }
    private var minute: Date { Calendar.current.dateInterval(of: .minute, for: draft)?.start ?? draft }
}
