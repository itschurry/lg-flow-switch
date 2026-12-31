import AppKit
import Carbon.HIToolbox
import SwiftUI

let ports = [144, 145, 208, 209, 210]
let labels = [144: "HDMI 1", 145: "HDMI 2", 208: "DP 1", 209: "USB-C / DP 2", 210: "USB-C / DP 3"]
let kinds = ["macbook", "laptop", "pc", "console", "other"]
let titles = ["macbook": "맥북", "laptop": "노트북", "pc": "PC", "console": "콘솔", "other": "기타"]
let icons = ["macbook": "laptopcomputer", "mac": "macmini", "windows": "pc", "laptop": "laptopcomputer",
             "pc": "desktopcomputer", "console": "gamecontroller", "other": "cable.connector"]
let colors: [String: Color] = ["macbook": .mint, "mac": .indigo, "windows": .blue, "laptop": .teal,
                               "pc": .purple, "console": .orange, "other": .pink]

struct Device: Codable, Equatable {
    var kind: String
    var name: String
    var port: Int
    var label: String { labels[port]! }
}

struct Snapshot: Decodable {
    var devices: [Device] = []
    var flow = true
    var peer = ""
    var book = ""
    var sync = false
    var last: Int?
    var error = ""
    var display = ""
    var detected: Int?
    var scanError = ""
    var active: String?
    var readError = ""
    var reply = ""
}

func assignments(_ available: [Int], count: Int) -> [[Int]] {
    if count == 0 { return [[]] }
    return available.flatMap { port in
        assignments(available.filter { $0 != port }, count: count - 1).map { [port] + $0 }
    }
}

enum Page { case home, edit, combinations }

final class Model: ObservableObject {
    @Published var state = Snapshot()
    @Published var page = Page.home
    @Published var draft = Device(kind: "laptop", name: "", port: 145)
    @Published var index = 0
    @Published var busy = false
    @Published var scanning = false
    @Published var shortcut = false
    @Published var notice = ""

    func send(_ action: String, port: Int? = nil, devices: [Device]? = nil) {
        struct Command: Encodable {
            let action: String
            let port: Int?
            let devices: [Device]?
        }
        if action == "scan" {
            guard !scanning else { return }
            scanning = true
        } else {
            guard !busy else { return }
            busy = true
            notice = ""
        }
        do {
            var data = try JSONEncoder().encode(Command(action: action, port: port, devices: devices))
            data.append(10)
            try FileHandle.standardOutput.write(contentsOf: data)
        } catch {
            notice = error.localizedDescription
            busy = false
            scanning = false
        }
    }

    func receive(_ value: Snapshot) {
        state = value
        if value.reply == "scan" { scanning = false }
        else if !value.reply.isEmpty { busy = false }
        if value.reply == "save" { page = .home }
    }

    func edit(_ device: Device) {
        index = state.devices.firstIndex(of: device) ?? state.devices.count
        draft = device
        page = .edit
    }

    func goHome() {
        if let mac = state.devices.first { send("switch", port: mac.port) }
    }
}

struct Panel: View {
    @ObservedObject var model: Model
    var state: Snapshot { model.state }
    var empty: [Int] { ports.filter { p in !state.devices.contains { $0.port == p } } }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            if model.page == .home { home }
            else {
                HStack {
                    Button { model.page = .home } label: {
                        Image(systemName: "chevron.left").frame(width: 24, height: 24)
                    }.buttonStyle(.plain).help("돌아가기")
                    Text(model.page == .combinations ? "입력 조합" :
                            (model.index == state.devices.count ? "장치 추가" : "장치 편집"))
                        .font(.headline)
                    Spacer()
                }
                if model.page == .edit { Editor(model: model) }
                else { Combinations(model: model) }
            }
            if !model.notice.isEmpty || !state.error.isEmpty {
                Text(model.notice.isEmpty ? state.error : model.notice)
                    .foregroundStyle(.red).font(.callout).fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(18)
        .frame(width: 380, alignment: .leading)
        .fixedSize(horizontal: false, vertical: true)
        .disabled(model.busy)
    }

    @ViewBuilder var home: some View {
        HStack(spacing: 12) {
            Image(systemName: "display")
                .font(.system(size: 22, weight: .medium))
                .foregroundStyle(.white).frame(width: 44, height: 44)
                .background(LinearGradient(colors: [.indigo, .blue], startPoint: .topLeading,
                                           endPoint: .bottomTrailing), in: RoundedRectangle(cornerRadius: 12))
            VStack(alignment: .leading, spacing: 4) {
                Text(state.display.isEmpty ? "LG Flow Switch" : state.display).font(.title3.bold())
                HStack(spacing: 5) {
                    Circle().fill(state.display.isEmpty ? Color.secondary : .green).frame(width: 7, height: 7)
                    Text(state.detected.map { "맥 연결 · " + labels[$0]! } ??
                         (state.display.isEmpty ? (model.scanning ? "모니터 확인 중" : "연결 확인 필요") : "맥 연결 · 단자 확인 불가"))
                        .font(.callout).foregroundStyle(.secondary)
                }
            }
            Spacer()
            if model.scanning { ProgressView().controlSize(.small) }
            else {
                Button { model.send("scan") } label: {
                    Image(systemName: "arrow.clockwise").frame(width: 26, height: 26)
                }.buttonStyle(.plain).help("모니터 연결 다시 확인")
            }
        }
        if !state.scanError.isEmpty {
            hint(state.scanError, .orange)
        } else if !state.display.isEmpty && !model.scanning {
            if let active = state.active {
                hint("조회한 화면 입력 · " + active)
            } else if !state.readError.isEmpty {
                hint("모니터에서 현재 입력을 읽을 수 없어요.").help(state.readError)
            }
        }
        if let mac = state.devices.first {
            if let port = state.detected, port != mac.port {
                hint("맥은 \(labels[port]!)에 연결되어 있어요. 등록된 \(mac.label) 설정을 확인해 주세요.", .orange)
            }
            if !state.sync && !state.peer.isEmpty && mac.port != 144 {
                hint("맥 입력 동기화를 위해 윈도우 프로그램을 업데이트해 주세요.", .orange)
            }
        }
        HStack {
            Text("등록 장치").font(.headline)
            Spacer()
            Button { model.page = .combinations } label: {
                Label("입력 조합", systemImage: "arrow.triangle.swap")
            }.buttonStyle(.link)
        }
        VStack(spacing: 0) {
            ForEach(state.devices, id: \.port) { device in
                if device != state.devices.first { Divider().padding(.leading, 54) }
                HStack(spacing: 8) {
                    Button { model.send("switch", port: device.port) } label: {
                        HStack(spacing: 10) {
                            let color = colors[device.kind]!
                            Image(systemName: icons[device.kind]!)
                                .font(.system(size: 17, weight: .medium))
                                .foregroundColor(color).frame(width: 34, height: 34)
                                .background(color.opacity(0.13), in: RoundedRectangle(cornerRadius: 9))
                            VStack(alignment: .leading, spacing: 3) {
                                Text(device.name).fontWeight(.medium).lineLimit(1)
                                Text(device.label).font(.callout).foregroundStyle(.secondary)
                            }
                            Spacer()
                            if state.last == device.port && state.active == nil {
                                Text("최근 요청").font(.caption).foregroundStyle(.secondary)
                            }
                            Image(systemName: "arrow.right.circle.fill").font(.title2).foregroundStyle(.blue)
                        }.contentShape(Rectangle())
                    }.buttonStyle(.plain).help("\(device.name) 입력으로 전환")
                    Button { model.edit(device) } label: {
                        Image(systemName: "pencil").frame(width: 24, height: 30)
                    }.buttonStyle(.plain).foregroundStyle(.secondary).help("\(device.name) 편집")
                }.padding(.horizontal, 10).frame(height: 54)
            }
        }.background(.background.opacity(0.7), in: RoundedRectangle(cornerRadius: 12))
        if !empty.isEmpty {
            VStack(alignment: .leading, spacing: 7) {
                Text("미등록 입력").font(.headline)
                ForEach(empty, id: \.self) { port in
                    Button { model.edit(Device(kind: "laptop", name: "", port: port)) } label: {
                        HStack {
                            Image(systemName: "plus.circle").foregroundStyle(.blue)
                            Text(labels[port]!)
                            Spacer()
                            Text(String(format: "0x%02X", port)).font(.system(.caption, design: .monospaced))
                                .foregroundStyle(.secondary)
                        }.frame(height: 22).contentShape(Rectangle())
                    }.buttonStyle(.plain).help("이 입력에 장치 추가")
                }
                hint("모델별 입력 후보예요. 실제 단자와 신호는 모니터에서 확인해 주세요.")
            }
        }
        Divider()
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text("Flow 자동 전환").fontWeight(.medium)
                Text(state.peer.isEmpty ? "윈도우 연결 대기 중" : "윈도우 연결됨 · " + state.peer)
                    .font(.caption).foregroundStyle(.secondary)
                if !state.book.isEmpty || state.devices.contains(where: { $0.kind == "macbook" }) {
                    Text(state.book.isEmpty ? "맥북 연결 대기 중" : "맥북 연결됨 · " + state.book)
                        .font(.caption).foregroundStyle(.secondary)
                }
            }
            Spacer()
            Toggle("Flow 자동 전환", isOn: Binding(get: { state.flow }, set: { _ in model.send("flow") }))
                .toggleStyle(.switch).labelsHidden().controlSize(.small)
        }
        HStack {
            Text("맥으로 복귀")
            Spacer()
            if model.shortcut {
                Text("⌃ ⌥ ⌘ M").font(.system(size: 13, weight: .medium, design: .rounded))
            } else { Text("단축키 등록 실패").foregroundStyle(.orange) }
        }.foregroundStyle(.secondary)
    }
}

func hint(_ text: String, _ color: Color = .secondary) -> some View {
    Text(text).font(.callout).foregroundColor(color).fixedSize(horizontal: false, vertical: true)
}

struct Editor: View {
    @ObservedObject var model: Model
    @State private var removing = false
    var devices: [Device] { model.state.devices }
    var adding: Bool { model.index == devices.count }
    var name: String { model.draft.name.trimmingCharacters(in: .whitespacesAndNewlines) }
    var occupied: Int? { devices.indices.first { $0 != model.index && devices[$0].port == model.draft.port } }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            TextField("장치 이름", text: $model.draft.name).textFieldStyle(.roundedBorder)
            if model.index >= 2 {
                Picker("종류", selection: $model.draft.kind) {
                    ForEach(kinds, id: \.self) { Text(titles[$0]!).tag($0) }
                }.pickerStyle(.segmented)
            }
            Picker("연결 단자", selection: $model.draft.port) {
                ForEach(ports, id: \.self) { port in
                    let owner = devices.first { $0.port == port }
                    Text(labels[port]! + (owner.map { "   ·   " + $0.name } ?? ""))
                        .tag(port).disabled(adding && owner != nil)
                }
            }
            if let i = occupied, !adding {
                hint("\(devices[i].name)와 입력을 맞바꿉니다. 케이블 연결도 확인해 주세요.", .orange)
            }
            if model.draft.kind == "macbook" {
                hint("맥북용 프로그램이 연결되면 맥북과 맥 미니 사이에서 마우스를 따라 자동 전환합니다.")
            } else if model.index >= 2 {
                hint("이 장치를 선택하면 자동 전환이 멈춰요. 맥에서 ⌃⌥⌘M을 누르면 복귀를 요청해요. 반응이 없으면 모니터 버튼으로 입력을 바꿔 주세요.")
            }
            if removing {
                Text("목록에서 이 장치를 지울까요?")
                HStack {
                    Button("취소") { removing = false }
                    Spacer()
                    Button("등록 해제", role: .destructive) {
                        var changed = devices
                        changed.remove(at: model.index)
                        model.send("save", devices: changed)
                    }
                }
            } else {
                HStack {
                    if !adding && model.index >= 2 {
                        Button("등록 해제…", role: .destructive) { removing = true }
                    }
                    Spacer()
                    Button("취소") { model.page = .home }
                    Button("저장") {
                        var changed = devices
                        var device = model.draft
                        device.name = name
                        if adding { changed.append(device) }
                        else {
                            if let i = occupied { changed[i].port = devices[model.index].port }
                            changed[model.index] = device
                        }
                        model.send("save", devices: changed)
                    }.keyboardShortcut(.defaultAction).disabled(name.isEmpty || (adding && occupied != nil))
                }
            }
        }
    }
}

struct Combinations: View {
    @ObservedObject var model: Model
    @State private var pin = true
    @State private var excluded = Set<Int>()
    @State private var selection: [Int] = []
    var devices: [Device] { model.state.devices }
    var options: [[Int]] {
        let available = ports.filter { !excluded.contains($0) }
        if pin, let p = model.state.detected {
            return assignments(available.filter { $0 != p }, count: devices.count - 1).map { [p] + $0 }
        }
        return assignments(available, count: devices.count)
    }
    var body: some View {
        let rows = options
        VStack(alignment: .leading, spacing: 12) {
            if let port = model.state.detected {
                Toggle("감지한 맥 입력 고정 · " + labels[port]!, isOn: $pin)
            }
            Menu("계산에 포함할 입력") {
                ForEach(ports, id: \.self) { p in
                    Toggle(labels[p]!, isOn: Binding(
                        get: { !excluded.contains(p) || (pin && p == model.state.detected) },
                        set: { if $0 { excluded.remove(p) } else { excluded.insert(p) } }
                    )).disabled(pin && p == model.state.detected)
                }
            }
            if rows.isEmpty { hint("장치 수만큼 입력을 선택해 주세요.", .orange) }
            else { hint("입력 코드 기준으로 \(rows.count)가지예요. 저장해도 화면은 전환되지 않아요.") }
            ScrollView {
                LazyVStack(spacing: 7) {
                    ForEach(rows, id: \.self) { row in
                        Button { selection = row } label: {
                            HStack {
                                Image(systemName: selection == row ? "checkmark.circle.fill" : "circle")
                                    .foregroundColor(selection == row ? .blue : .secondary)
                                VStack(spacing: 4) {
                                    ForEach(devices.indices, id: \.self) { i in
                                        HStack {
                                            Text(devices[i].name).lineLimit(1)
                                            Spacer()
                                            Text(labels[row[i]]!).foregroundStyle(.secondary)
                                        }
                                    }
                                }
                            }.padding(10).background(.background.opacity(0.7), in: RoundedRectangle(cornerRadius: 10))
                                .contentShape(Rectangle())
                        }.buttonStyle(.plain)
                    }
                }
            }.frame(height: 286)
            HStack {
                Spacer()
                Button("취소") { model.page = .home }
                Button("조합 저장") {
                    var changed = devices
                    for i in devices.indices { changed[i].port = selection[i] }
                    model.send("save", devices: changed)
                }.disabled(!rows.contains(selection) || selection == devices.map(\.port))
            }
        }.onAppear { selection = devices.map(\.port) }
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    let model = Model()
    let popover = NSPopover()
    var item: NSStatusItem!
    var hotKey: EventHotKeyRef?

    func applicationDidFinishLaunching(_ notification: Notification) {
        item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        let button = item.button!
        button.image = NSImage(systemSymbolName: "display.2", accessibilityDescription: "LG Flow Switch")
        button.toolTip = "LG Flow Switch"
        button.target = self
        button.action = #selector(toggle)
        popover.behavior = .transient
        var spec = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        let status = InstallEventHandler(GetApplicationEventTarget(), { _, _, context in
            guard let context = context else { return OSStatus(eventNotHandledErr) }
            Unmanaged<Model>.fromOpaque(context).takeUnretainedValue().goHome()
            return noErr
        }, 1, &spec, Unmanaged.passUnretained(model).toOpaque(), nil)
        let id = EventHotKeyID(signature: 0x4C474653, id: 1)
        model.shortcut = status == noErr && RegisterEventHotKey(UInt32(kVK_ANSI_M),
            UInt32(controlKey | optionKey | cmdKey), id, GetApplicationEventTarget(), 0, &hotKey) == noErr
        NSLog("LG Flow Switch 메뉴를 시작했습니다. 맥 복귀 단축키 등록 %@", model.shortcut ? "성공" : "실패")
        DispatchQueue.global().async {
            while let line = readLine() {
                do {
                    let value = try JSONDecoder().decode(Snapshot.self, from: Data(line.utf8))
                    DispatchQueue.main.async { self.model.receive(value) }
                } catch {
                    DispatchQueue.main.async { self.model.notice = error.localizedDescription }
                }
            }
            DispatchQueue.main.async { NSApp.terminate(nil) }
        }
    }

    @objc func toggle() {
        if popover.isShown { popover.performClose(nil); return }
        model.page = .home
        model.send("scan")
        NSApp.activate(ignoringOtherApps: true)
        // 이전 편집 화면의 높이가 남지 않도록 열 때마다 홈 화면 크기를 측정합니다.
        let controller = NSHostingController(rootView: Panel(model: model))
        popover.contentViewController = controller
        popover.contentSize = controller.view.fittingSize
        popover.show(relativeTo: item.button!.bounds, of: item.button!, preferredEdge: .minY)
        controller.view.window?.makeKey()
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.setActivationPolicy(.accessory)
app.delegate = delegate
app.run()
