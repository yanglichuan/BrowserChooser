import AppKit
import UniformTypeIdentifiers
let ws = NSWorkspace.shared
let schemes = ["https","http"]

func link(_ s:String)->URL { URL(string:s+"://example.com")! }

func current(_ s:String)->URL? { ws.urlForApplication(toOpen:link(s)) }

func name(_ u:URL)->String { u.deletingPathExtension().lastPathComponent }

func same(_ u:URL?,_ v:URL)->Bool {
    guard let u=u else {return false}
    return u == v || (Bundle(url:v)?.bundleIdentifier != nil && Bundle(url:u)?.bundleIdentifier == Bundle(url:v)?.bundleIdentifier)
}

func choices()->[URL] {
    let http = ws.urlsForApplications(toOpen:link("http"))
    var list=[URL]()
    for u in schemes.compactMap(current) + ws.urlsForApplications(toOpen:link("https")) {
        let n=name(u).lowercased()
        let known=["safari","chrome","chromium","firefox","brave","opera","vivaldi","edge","comet","browser","浏览器","orion","waterfox","librewolf","duckduckgo","arc","zen","dia","atlas"]
        if (schemes.contains{same(current($0),u)} || (http.contains(u) && known.contains{n == $0 || n.hasPrefix($0+" ") || n.hasSuffix(" "+$0) || n.hasSuffix($0+"浏览器") || n.hasSuffix("浏览器")} && !u.path.contains("Parallels"))) && !list.contains(where:{same($0,u)}) {list.append(u)}
    }
    return list
}
if CommandLine.arguments.contains("--check") {
    print(choices().map(name),schemes.map{current($0).map(name) ?? "?"})
    exit(0)
}
let app=NSApplication.shared

class Controller:NSObject,NSApplicationDelegate {
    let window=NSWindow(contentRect:NSRect(x:0,y:0,width:420,height:228),styleMask:[.titled,.closable,.miniaturizable],backing:.buffered,defer:false)
    let status=NSTextField(labelWithString:"")
    let prompt=NSTextField(wrappingLabelWithString:"")
    let picker=NSPopUpButton()
    let apply=NSButton()
    var browsers=[URL]()
    var busy=false

    func applicationDidFinishLaunching(_ notification:Notification) {
        window.title="浏览器切换"
        window.isReleasedWhenClosed=false

        func add(_ view:NSView,_ x:Int,_ y:Int,_ w:Int,_ h:Int){
            view.frame=NSRect(x:x,y:y,width:w,height:h)
            window.contentView!.addSubview(view)
        }
        let symbol=NSImageView(image:NSImage(named:NSImage.applicationIconName)!)
        add(symbol,20,151,60,60)
        let title=NSTextField(labelWithString:"默认浏览器")
        title.font = .boldSystemFont(ofSize:20)
        add(title,90,181,300,26)
        status.textColor = .secondaryLabelColor
        status.lineBreakMode = .byTruncatingTail
        add(status,90,156,305,21)
        picker.target=self
        picker.action=#selector(update)
        picker.controlSize = .large
        add(picker,21,107,378,38)
        prompt.font = .systemFont(ofSize:12)
        prompt.textColor = .secondaryLabelColor
        add(prompt,25,60,370,42)
        let other=NSButton(title:"选择其他应用…",target:self,action:#selector(browse))
        add(other,18,15,135,34)
        apply.title="设为默认浏览器"
        apply.bezelStyle = .rounded
        apply.target=self
        apply.action=#selector(change)
        apply.keyEquivalent="\r"
        add(apply,249,15,152,34)
        reload()
        window.center()
        #if SNAPSHOTS
        for (file, style) in [("light", NSAppearance.Name.aqua), ("dark", NSAppearance.Name.darkAqua)] {
            window.appearance = NSAppearance(named: style)
            let frame = window.contentView!.superview!
            frame.layoutSubtreeIfNeeded()
            let bitmap = frame.bitmapImageRepForCachingDisplay(in: frame.bounds)!
            frame.cacheDisplay(in: frame.bounds, to: bitmap)
            let path = URL(fileURLWithPath: "docs/").appendingPathComponent(file + ".png")
            try! bitmap.representation(using: .png, properties: [:])!.write(to: path)
        }
        exit(0)
        #else
        window.makeKeyAndOrderFront(nil)
        app.activate(ignoringOtherApps:true)
        #endif
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender:NSApplication)->Bool {true}

    func applicationDidBecomeActive(_ notification:Notification) {
        if !busy && picker.numberOfItems>0 {refresh()}
    }

    func refresh(){
        let a=schemes.map{current($0).map(name) ?? "未知"}
        status.stringValue=a[0]==a[1] ? "当前使用  "+a[0] : "HTTPS  "+a[0]+"   HTTP  "+a[1]
        status.toolTip=status.stringValue
        apply.isEnabled = !busy && browsers.indices.contains(picker.indexOfSelectedItem) && schemes.contains{!same(current($0),browsers[picker.indexOfSelectedItem])}
    }

    @objc func update(){
        refresh()
        prompt.stringValue="用于打开 HTTP 和 HTTPS 网页链接。若系统弹出确认框，请确认切换。"
    }

    func reload(_ extra:URL?=nil){
        browsers=choices()
        if let u=extra,!browsers.contains(where:{same($0,u)}) {browsers.append(u)}
        picker.removeAllItems()
        for u in browsers {
            let item=NSMenuItem(title:name(u),action:nil,keyEquivalent:"")
            let icon=ws.icon(forFile:u.path)
            icon.size=NSSize(width:20,height:20)
            item.image=icon
            item.toolTip=u.path
            picker.menu?.addItem(item)
        }
        if let u=extra,let i=browsers.firstIndex(where:{same($0,u)}) {picker.selectItem(at:i)}
        else if !browsers.isEmpty {picker.selectItem(at:0)}
        update()
    }

    @objc func browse(){
        guard !busy else{return}
        let panel=NSOpenPanel()
        panel.allowedContentTypes=[.applicationBundle]
        panel.directoryURL=URL(fileURLWithPath:"/Applications")
        panel.prompt="选择"
        if panel.runModal() == .OK,let u=panel.url {
            guard schemes.allSatisfy({s in ws.urlsForApplications(toOpen:link(s)).contains{same($0,u)}}) else {
                prompt.stringValue="该应用未注册为同时支持 HTTP 和 HTTPS 链接，请选择其他浏览器。"
                return
            }
            reload(u)
        }
    }

    @objc func change(){
        guard apply.isEnabled else{return}
        busy=true
        picker.isEnabled=false
        apply.isEnabled=false
        prompt.stringValue="等待系统确认…"
        setNext(browsers[picker.indexOfSelectedItem],schemes)
    }

    func setNext(_ u:URL,_ left:[String]){
        guard let s=left.first else {finish(u);return}
        if same(current(s),u) {setNext(u,Array(left.dropFirst()));return}
        ws.setDefaultApplication(at:u,toOpenURLsWithScheme:s){error in
            DispatchQueue.main.asyncAfter(deadline:.now()+0.4){
                if error != nil || !same(current(s),u) {self.finish(u)}
                else {self.setNext(u,Array(left.dropFirst()))}
            }
        }
    }

    func finish(_ u:URL){
        busy=false
        picker.isEnabled=true
        reload(u)
        prompt.stringValue=schemes.allSatisfy{same(current($0),u)} ? "已将 "+name(u)+" 设为默认浏览器。" : "切换未完成。请查看上方的当前设置，或在系统设置中搜索“默认网页浏览器”。"
    }
}

let delegate=Controller()
app.delegate=delegate
app.setActivationPolicy(.regular)
app.run()
