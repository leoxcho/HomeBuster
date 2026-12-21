import AppKit
import SceneKit

final class Television:NSObject {
    unowned let tour:Tour
    let panel=NSPanel(contentRect:NSRect(x:0,y:0,width:650,height:306),styleMask:[.titled,.closable],backing:.buffered,defer:false)
    let kinds=["music","clip","movie","image"]
    var buttons=[NSButton]()
    let now=NSTextField(labelWithString:""), expand=NSButton(), transport=NSButton()
    init(_ tour:Tour) {
        self.tour=tour
        super.init()
        panel.title="HomeBuster   /   Center screen"
        panel.isReleasedWhenClosed=false
        panel.appearance=NSAppearance(named:.darkAqua)
        let root=panel.storeContent!
        root.wantsLayer=true
        root.layer?.backgroundColor=NSColor(srgbRed:0.025,green:0.065,blue:0.17,alpha:1).cgColor
        root.appearance=NSAppearance(named:.darkAqua)
        let glass=ConsoleGlass(frame:root.bounds);root.addSubview(glass)
        root.layer?.cornerRadius=20
        let heading=NSTextField(labelWithString:"HOMEBUSTER     /     CENTER SCREEN")
        heading.font = .systemFont(ofSize:19,weight:.heavy)
        heading.textColor = .systemYellow
        heading.frame=NSRect(x:24,y:256,width:600,height:30)
        root.addSubview(heading)
        for (i,name) in ["Music","Music Videos","Movies","Images"].enumerated(){
            let b=NSButton(title:name,target:self,action:#selector(choose(_:)))
            consoleButton(b,primary:i==1)
            b.image=NSImage(systemSymbolName:["music.note","play.rectangle","film","photo"][i],accessibilityDescription:nil)
            b.imagePosition = .imageAbove
            b.symbolConfiguration = .init(pointSize:28,weight:.medium)
            b.font = .systemFont(ofSize:15,weight:.semibold)
            if i==1 {
                b.layer?.backgroundColor=NSColor.systemPurple.withAlphaComponent(0.35).cgColor
                b.layer?.borderColor=NSColor.systemPink.cgColor
            }
            b.tag=i
            b.frame=NSRect(x:22+153*i,y:132,width:146,height:98)
            root.addSubview(b);buttons.append(b)
        }
        now.frame=NSRect(x:25,y:87,width:600,height:26)
        now.lineBreakMode = .byTruncatingMiddle
        root.addSubview(now)
        for (j,b) in [transport,expand,NSButton(),NSButton(),NSButton()].enumerated(){
            b.title=["Play / Pause","Fullscreen","Front desk","Next","Close"][j]
            b.target=self;b.action=#selector(control(_:));b.tag=j;consoleButton(b,primary:j==0)
            b.frame=NSRect(x:22+j*122,y:22,width:116,height:36);root.addSubview(b)
        }
    }
    func show(){
        now.stringValue=tour.current.map{"On screen   •   "+$0.title} ?? "Choose a category, then double-click a cover to play it here."
        expand.isEnabled=tour.current != nil && tour.current?.kind != "music"
        transport.isEnabled=tour.current != nil && tour.current?.kind != "image"
        panel.center();panel.presentInStore()
    }
    @objc func choose(_ b:NSButton){
        panel.dismissStore()
        tour.browse(kinds[b.tag],onTV:true)
    }
    @objc func control(_ b:NSButton){
        panel.dismissStore();tour.window?.makeKeyAndOrderFront(nil);tour.window?.makeFirstResponder(tour)
        switch b.tag {case 0:tour.toggle();case 1:tour.expand();case 2:tour.desk.open();case 3:tour.skip();default:break}
    }
}
