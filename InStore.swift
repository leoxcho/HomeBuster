import AppKit
import SceneKit

// Borrow the panel's live controls so text input, accessibility and drag events
// continue to work, including when a user switches back to detached windows.
extension NSWindow {
    var storeContent:NSView? { StoreUI.shared.source === self ? StoreUI.shared.content : contentView }
    var presented:Bool { StoreUI.shared.source === self || isVisible }
    func presentInStore(){ StoreUI.shared.show(self) }
    func dismissStore(){
        if StoreUI.shared.source === self {StoreUI.shared.dismiss()} else {orderOut(nil)}
    }
}

final class StoreUI:NSView {
    static let shared=StoreUI(frame:.zero)
    weak var host:Tour?
    var source:NSWindow?
    var content:NSView?
    let bezel=NSView()
    private var original=NSRect.zero
    private var monitor:Any?
    private let back=NSButton(),detach=NSButton()
    private var oldAppearance:NSAppearance?
    private let heading=NSTextField(labelWithString:"")
    var detached:Bool {
        get {host?.defaults.bool(forKey:"useWindows") ?? false}
        set {host?.defaults.set(newValue,forKey:"useWindows")}
    }
    func install(_ tour:Tour){
        host=tour
        wantsLayer=true
        layer?.backgroundColor=NSColor.black.withAlphaComponent(0.28).cgColor
        bezel.wantsLayer=true;bezel.layer?.cornerRadius=16
        bezel.layer?.borderWidth=2;bezel.layer?.borderColor=NSColor.systemYellow.cgColor
        bezel.layer?.backgroundColor=NSColor(srgbRed:0.033,green:0.083,blue:0.22,alpha:1).cgColor
        bezel.layer?.masksToBounds=true
        addSubview(bezel)
        appearance=NSAppearance(named:.darkAqua)
        heading.font = .boldSystemFont(ofSize:13);heading.textColor = .systemYellow
        for b in [back,detach] {b.bezelStyle = .rounded;b.target=self;bezel.addSubview(b)}
        back.title="Return to store";back.action=#selector(dismiss)
        detach.title="Use separate windows";detach.action=#selector(popOut)
        bezel.addSubview(heading)
        monitor=NSEvent.addLocalMonitorForEvents(matching:[.keyDown,.scrollWheel]){[weak self] e in
            guard let self,let src=self.source, e.window===self.host?.window else{return e}
            if src is ShelfPanel && self.host?.covers.handleEmbedded(e)==true {return nil}
            if e.type == .keyDown && e.keyCode==53 {self.dismiss();return nil}
            if e.type == .keyDown && e.window?.firstResponder === self.host && e.modifierFlags.intersection(.deviceIndependentFlagsMask).isEmpty{return nil}
            return e
        }
    }
    @objc func popOut(){
        guard let win=source else{return}
        detached=true;dismiss();win.center();win.makeKeyAndOrderFront(nil)
    }
    func show(_ win:NSWindow){
        guard let host,!detached else {win.makeKeyAndOrderFront(nil);return}
        if source === win {return}
        dismiss()
        guard let body=win.contentView else{return}
        host.keys.removeAll();host.path=[]
        source=win;content=body;original=body.frame;oldAppearance=body.appearance
        win.contentView=NSView(frame:original)
        body.appearance=appearance
        bezel.addSubview(body,positioned:.below,relativeTo:heading)
        heading.stringValue=win.title.isEmpty ? "HOMEBUSTER    /    Browse" : win.title
        frame=host.bounds;autoresizingMask=[.width,.height]
        host.addSubview(self);host.window?.makeFirstResponder(host)
        needsLayout=true;layoutSubtreeIfNeeded()
    }
    override func layout(){
        super.layout()
        guard let body=content else{return}
        let w=original.width+8,h=original.height+50
        let s=min(1,max(0.1,min((bounds.width-24)/w,(bounds.height-24)/h)))
        bezel.frame=NSRect(x:(bounds.width-w*s)/2,y:(bounds.height-h*s)/2,width:w*s,height:h*s)
        bezel.bounds=NSRect(x:0,y:0,width:w,height:h)
        body.frame=NSRect(x:4,y:4,width:w-8,height:h-50)
        heading.frame=NSRect(x:15,y:h-31,width:max(0,w-347),height:20)
        detach.frame=NSRect(x:w-321,y:h-39,width:178,height:32)
        back.frame=NSRect(x:w-143,y:h-39,width:136,height:32)
    }
    override func mouseDown(with event:NSEvent){if !bezel.frame.contains(convert(event.locationInWindow,from:nil)){dismiss()}}
    override func mouseUp(with event:NSEvent){}
    override func mouseDragged(with event:NSEvent){}
    @objc func dismiss(){
        guard let win=source,let body=content else{return}
        host?.window?.makeFirstResponder(host)
        body.removeFromSuperview();body.appearance=oldAppearance;body.frame=original
        win.contentView=body;source=nil;content=nil
        removeFromSuperview()
    }
}
