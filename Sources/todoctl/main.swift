import AppKit
let args = Array(CommandLine.arguments.dropFirst())
if args.isEmpty || args == ["--help"] {
    print("""
    todoctl list [YYYY-MM-DD] | status
    todoctl add TITLE [--day YYYY-MM-DD] [--priority 高|普通|低] [--remind 'YYYY-MM-DD HH:mm']
    todoctl edit UUID [--title TITLE] [--day DATE] [--priority LEVEL] [--remind TIME|off]
    todoctl done|undo|delete UUID
    """)
    exit(0)
}
func fail(_ s: String) -> Never { FileHandle.standardError.write(Data((s+"\n").utf8)); exit(1) }
let name = "local.yang.TodoPopCN.\(getuid())" as CFString
var remote = CFMessagePortCreateRemote(nil, name)
if remote == nil {
    let app = URL(fileURLWithPath: CommandLine.arguments[0]).standardizedFileURL.deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
    guard app.pathExtension == "app" else { fail("请使用应用包中的 todoctl") }
    let process = Process()
    process.executableURL = URL(fileURLWithPath: "/usr/bin/open")
    process.arguments = ["-g",app.path]
    try process.run()
    process.waitUntilExit()
    for _ in 0..<80 {
        Thread.sleep(forTimeInterval: 0.1)
        remote = CFMessagePortCreateRemote(nil, name)
        if remote != nil { break }
    }
}
guard let remote else { fail("未连接到 TodoPop") }
var reply: Unmanaged<CFData>?
let payload = try JSONEncoder().encode(args)
let code = CFMessagePortSendRequest(remote, 1, payload as CFData, 3, 5, CFRunLoopMode.defaultMode.rawValue, &reply)
guard code == 0, let reply else { fail("未收到结果，请查询后再操作") }
let result = String(decoding: reply.takeRetainedValue() as Data, as: UTF8.self)
if result.hasPrefix("错误") { fail(result) }
print(result)
