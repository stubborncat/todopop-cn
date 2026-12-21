import AppKit
import UserNotifications
import TodoPopKit

@MainActor final class Service: NSObject, UNUserNotificationCenterDelegate {
    static let shared = Service()
    let store = TodoStore()
    var port: CFMessagePort?
    var state = "检查中"
    var pending = 0
    var dirty = false
    var busy = false
    func start() {
        UNUserNotificationCenter.current().delegate = self
        store.onChange = { [weak self] _ in self?.schedule() }
        schedule()
        let name = "local.yang.TodoPopCN.\(getuid())" as CFString
        port = CFMessagePortCreateLocal(nil,name,{ _,_,data,_ in
            guard let data, let args = try? JSONDecoder().decode([String].self, from: data as Data) else { return nil }
            let answer = MainActor.assumeIsolated { Service.shared.command(args) }
            return Unmanaged.passRetained(Data(answer.utf8) as CFData)
        },nil,nil)
        if let port {
            CFRunLoopAddSource(CFRunLoopGetMain(),CFMessagePortCreateRunLoopSource(nil,port,0),.commonModes)
        } else { store.notice = "本地控制接口未启动" }
    }
    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification) async -> UNNotificationPresentationOptions { [.banner,.sound,.list] }
    func schedule() {
        dirty = true
        guard !busy else { return }
        busy = true
        Task {
            while dirty {
                dirty = false
                await sync()
            }
            busy = false
        }
    }
    func sync() async {
        let center = UNUserNotificationCenter.current()
        let tasks = store.items.filter { !$0.isCompleted && ($0.reminder ?? .distantPast) > Date() }
        let ids = Set(tasks.map { $0.id.uuidString })
        let old = await center.pendingNotificationRequests()
        center.removePendingNotificationRequests(withIdentifiers: old.map(\.identifier).filter { !ids.contains($0) })
        let status = await center.notificationSettings().authorizationStatus
        state = status == .notDetermined ? "未授权" : status == .denied ? "已拒绝" : "可用"
        pending = 0
        store.notice = nil
        guard !tasks.isEmpty else { return }
        do {
            guard try await center.requestAuthorization(options: [.alert,.sound]) else {
                state = "已拒绝"
                store.notice = "请在系统设置 → 通知 → TodoPop 中允许通知"
                return
            }
            state = "可用"
            for item in tasks {
                guard !dirty, let date = item.reminder, date > Date() else { continue }
                let content = UNMutableNotificationContent()
                content.title = "待办提醒 · \(item.level.rawValue)优先级"
                content.body = item.title
                content.sound = .default
                let parts = Calendar.current.dateComponents([.year,.month,.day,.hour,.minute,.second], from: date)
                let trigger = UNCalendarNotificationTrigger(dateMatching: parts,repeats: false)
                try await center.add(UNNotificationRequest(identifier: item.id.uuidString,content: content,trigger: trigger))
            }
            pending = await center.pendingNotificationRequests().count
            if pending < tasks.count { store.notice = "部分提醒未排入系统通知，请检查通知设置" }
        } catch { state = "设置失败"; store.notice = error.localizedDescription }
    }
    func command(_ args: [String]) -> String {
        guard let op = args.first else { return "错误：缺少操作" }
        if op == "status" { return "通知\(state)，系统待提醒 \(pending) 项" + (busy ? "（更新中）" : "") }
        let df = DateFormatter()
        df.locale = Locale(identifier:"en_US_POSIX")
        df.dateFormat = "yyyy-MM-dd"
        let tf = DateFormatter()
        tf.locale = df.locale
        tf.dateFormat = "yyyy-MM-dd HH:mm"
        func output(_ rows: [TodoItem]) -> String {
            let objects = rows.map { t in
                ["id":t.id.uuidString,"title":t.title,"day":df.string(from:t.day),"priority":t.level.rawValue,
                 "reminder":t.reminder.map(tf.string(from:)) ?? "","status":t.isCompleted ? "已完成":"待办"]
            }
            guard let data = try? JSONEncoder().encode(objects) else { return "错误：输出失败" }
            return String(decoding:data,as:UTF8.self)
        }
        if op == "list" {
            if args.count == 1 { return output(store.items.sorted { $0.day == $1.day ? TodoStore.ordered($0,$1) : $0.day < $1.day }) }
            guard args.count == 2,let day = df.date(from:args[1]),df.string(from:day) == args[1] else { return "错误：日期无效" }
            return output(store.items(on:day))
        }
        guard args.count >= 2, args.count.isMultiple(of:2) else { return "错误：参数不完整" }
        var task: TodoItem
        if op == "add" { task = TodoItem(title:args[1],day:store.today(),sortOrder:0) }
        else {
            guard let id = UUID(uuidString:args[1]),let t = store.items.first(where: {$0.id == id}) else { return "错误：未找到任务" }
            task = t
        }
        switch op {
        case "add","edit":
            let original = task.day
            for i in stride(from:2,to:args.count,by:2) {
                let v = args[i+1]
                switch args[i] {
                case "--title": task.title = v
                case "--day":
                    guard let d = df.date(from:v),df.string(from:d) == v else { return "错误：日期无效" }
                    task.day = store.dayKey(d)
                case "--priority":
                    guard let p = TodoItem.Priority(rawValue:v) else { return "错误：优先级须为高、普通或低" }
                    task.priority = p
                case "--remind":
                    if v == "off" { task.reminder = nil }
                    else {
                        guard let d = tf.date(from:v),tf.string(from:d) == v,d > Date(),!task.isCompleted else { return "错误：请为未完成任务选择未来时间" }
                        task.reminder = d
                    }
                default: return "错误：未知参数"
                }
            }
            task.title = task.title.trimmingCharacters(in:.whitespacesAndNewlines)
            guard !task.title.isEmpty else { return "错误：标题不能为空" }
            if op == "add" || original != task.day { task.sortOrder = (store.items(on:task.day).last?.sortOrder ?? -1) + 1 }
            store.put(task)
        case "done","undo":
            guard args.count == 2 else { return "错误：多余参数" }
            if task.isCompleted != (op == "done") { store.toggle(task.id) }
        case "delete":
            guard args.count == 2 else { return "错误：多余参数" }
            store.delete(task.id)
        default: return "错误：未知操作"
        }
        if let e = store.saveError { return "错误：" + e }
        return output(store.items.filter { $0.id == task.id })
    }
}
