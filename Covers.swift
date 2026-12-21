import AppKit
import QuartzCore

private let ink=NSColor(srgbRed:0.026,green:0.065,blue:0.16,alpha:1)
private let royal=NSColor(srgbRed:0.025,green:0.21,blue:0.63,alpha:1)
private let yellow=NSColor(srgbRed:1,green:0.79,blue:0.12,alpha:1)

// Brushed gold lip, blue glass and the light reflected from a shelf.
final class ConsoleGlass:NSView {
    var neon=false {didSet{needsDisplay=true}}
    override func hitTest(_ point:NSPoint)->NSView?{nil}
    override func draw(_ dirtyRect:NSRect){
        let frame=bounds.insetBy(dx:1,dy:1)
        let outline=NSBezierPath(roundedRect:frame,xRadius:20,yRadius:20)
        NSGradient(colors:[ink,neon ? NSColor(red:0.15,green:0.06,blue:0.26,alpha:1):royal.blended(withFraction:0.56,of:ink)!,ink])!.draw(in:outline,angle:90)
        let accent=neon ? NSColor.systemPurple:yellow
        accent.setStroke();outline.lineWidth=2;outline.stroke()
        let strip=NSBezierPath(roundedRect:frame.insetBy(dx:5,dy:5),xRadius:16,yRadius:16)
        NSColor.white.withAlphaComponent(0.17).setStroke();strip.lineWidth=1;strip.stroke()
        let line=NSGradient(colors:[accent.withAlphaComponent(0),accent,accent.withAlphaComponent(0)])!
        for y in [CGFloat(70),bounds.height-63] {
            line.draw(in:NSRect(x:10,y:y,width:bounds.width-20,height:1.5),angle:0)
        }
        if bounds.height>400 {
            let glow=NSGradient(colors:[accent.withAlphaComponent(0.30),accent.withAlphaComponent(0)])!
            glow.draw(in:NSRect(x:78,y:181,width:bounds.width-156,height:30),angle:90)
            line.draw(in:NSRect(x:18,y:181,width:bounds.width-36,height:2),angle:0)
        }
    }
}

func consoleButton(_ b:NSButton,primary:Bool=false){
    b.isBordered=false;b.wantsLayer=true
    b.font = .systemFont(ofSize:13,weight:.semibold)
    b.layer?.cornerRadius=8
    b.layer?.backgroundColor=(primary ? royal:NSColor.white.withAlphaComponent(0.08)).cgColor
    b.layer?.borderWidth=primary ? 1.6:0.7
    b.layer?.borderColor=(primary ? yellow:NSColor.white.withAlphaComponent(0.25)).cgColor
    b.contentTintColor = .white
}

final class ShelfPanel:NSPanel {
    weak var shelf:Covers?
    override func sendEvent(_ e:NSEvent){
        if shelf?.handleEmbedded(e)==true{return}
        super.sendEvent(e)
    }
}

private final class Sleeve:NSView {
    weak var shelf:Covers?
    let idx:Int
    override func mouseDown(with e:NSEvent){shelf?.choose(idx,double:e.clickCount>1)}
    override func hitTest(_ point:NSPoint)->NSView?{super.hitTest(point)==nil ? nil:self}
    init(_ i:Int,_ item:Item,_ owner:Covers,_ lib:Library) {
        idx=i; shelf=owner
        super.init(frame:NSRect(x:0,y:0,width:176,height:194))
        wantsLayer=true;layer?.backgroundColor=royal.cgColor;layer?.cornerRadius=7
        layer?.masksToBounds=true;layer?.borderWidth=2
        let label=NSTextField(wrappingLabelWithString:item.title)
        label.alignment = .center;label.textColor=yellow;label.font = .boldSystemFont(ofSize:16)
        label.frame=NSRect(x:8,y:52,width:160,height:90)
        label.autoresizingMask=[.width,.minYMargin,.maxYMargin];addSubview(label)
        let art=NSImageView(frame:bounds)
        art.autoresizingMask=[.width,.height];art.imageScaling = .scaleProportionallyUpOrDown
        art.wantsLayer=true;art.layer?.backgroundColor=ink.cgColor;art.isHidden=true;addSubview(art)
        lib.art(item){[weak art] image in art?.image=image;art?.isHidden=image==nil}
        if item.kind=="movie" || item.kind=="clip" {
            let tag=NSTextField(labelWithString:item.kind=="clip" ? "▶   MUSIC VIDEO":"▸   HOMEBUSTER")
            tag.drawsBackground=true;tag.backgroundColor=royal;tag.textColor=yellow;tag.alignment = .center
            tag.frame=NSRect(x:0,y:171,width:176,height:21);tag.font = .systemFont(ofSize:11,weight:.heavy)
            tag.autoresizingMask=[.width,.minYMargin];addSubview(tag)
        }
    }
    required init?(coder:NSCoder){fatalError()}
}

final class Covers:NSObject,NSSearchFieldDelegate {
    private var delta:CGFloat=0
    private let glass=ConsoleGlass(),newName=NSTextField(),newSave=NSButton(),newCancel=NSButton()
    private var editorOpen:Bool { !newName.isHidden }
    func handleEmbedded(_ e:NSEvent)->Bool {
        if e.type == .scrollWheel {
            if editorOpen {return true}
            if e.phase == .began {delta=0}
            if !e.momentumPhase.isEmpty {return true}
            let v=abs(e.scrollingDeltaX)>abs(e.scrollingDeltaY) ? e.scrollingDeltaX:e.scrollingDeltaY
            delta -= v
            if abs(delta) >= (e.hasPreciseScrollingDeltas ? 44:1){
                shift(delta>0 ? 1:-1);delta=0
            }
            return true
        }
        if e.type == .keyDown {
            if e.keyCode==53 {if editorOpen {cancelCreate()} else {close()};return true}
            if !(query.window?.firstResponder is NSTextView) && !editorOpen {
                switch e.keyCode {
                case 123:shift(-1);return true
                case 124:shift(1);return true
                case 36,49:start();return true
                default:break
                }
            }
        }
        return false
    }
    var reclassify:((Item,String)->Void)?
    let moveButton=NSButton()
    @objc private func changeSection(){
        guard let item=current else{return}
        close();reclassify?(item,item.kind=="clip" ? "movie":"clip")
    }
    var play:(([Item])->Void)?,enqueue:(([Item])->Void)?,configure:(()->Void)?,display:(([Item])->Void)?,slideshow:(([Item])->Void)?
    private let panel=ShelfPanel(contentRect:NSRect(x:0,y:0,width:940,height:580),styleMask:[.titled,.closable,.fullSizeContentView],backing:.buffered,defer:false)
    private let title=NSTextField(labelWithString:""),details=NSTextField(labelWithString:""),department=NSTextField(labelWithString:""),position=NSTextField(labelWithString:"")
    private let query=NSSearchField(),order=NSPopUpButton(),lists=NSPopUpButton()
    private var raw=[Item](),items=[Item](),idx=0,kind="",cards=[Int:Sleeve](),library:Library!
    private let rail=NSView(),action=NSButton(),save=NSButton()
    private var favorites=[String:[String]]()
    private var key:String {"HomeBuster.Playlists."+kind}
    var current:Item? {items.indices.contains(idx) ? items[idx]:nil}
    private var list:String? {lists.indexOfSelectedItem>0 ? lists.titleOfSelectedItem:nil}
    override init(){
        super.init()
        panel.isReleasedWhenClosed=false; panel.shelf=self;panel.titleVisibility = .hidden
        panel.titlebarAppearsTransparent=true; panel.backgroundColor=ink;panel.appearance=NSAppearance(named:.darkAqua)
        let root=panel.storeContent!
        glass.frame=root.bounds;root.addSubview(glass)
        root.wantsLayer=true;root.layer?.backgroundColor=ink.cgColor;root.layer?.masksToBounds=true;root.layer?.cornerRadius=20
        root.appearance=NSAppearance(named:.darkAqua)
        func place(_ v:NSView,_ x:Int,_ y:Int,_ w:Int,_ h:Int){v.frame=NSRect(x:x,y:y,width:w,height:h);root.addSubview(v)}
        func label(_ v:NSTextField,_ size:CGFloat,_ color:NSColor){
            v.alignment = .center;v.lineBreakMode = .byTruncatingTail;v.textColor=color
            v.font = .systemFont(ofSize:size,weight:.semibold)
        }
        func button(_ name:String,_ x:Int,_ y:Int,_ w:Int,_ f:Selector,_ b:NSButton=NSButton()){
            b.title=name;b.target=self;b.action=f;consoleButton(b,primary:name=="Play / View");place(b,x+2,y,w-4,33)
        }
        label(department,17,yellow);place(department,120,539,700,26)
        query.placeholderString="Search by title, artist, album, genre or folder"
        query.delegate=self;place(query,28,490,346,28)
        order.addItems(withTitles:["Title","Newest","Genre","Collection","Artist","Playlist order"])
        order.target=self;order.action=#selector(filter);place(order,378,489,143,30)
        lists.target=self;lists.action=#selector(pickList);place(lists,524,489,218,30)
        button("New playlist…",745,487,166,#selector(createList))
        place(rail,0,181,940,291);rail.wantsLayer=true;rail.layer?.masksToBounds=true
        label(title,24,.white);place(title,100,142,740,33)
        label(details,14,.lightGray);place(details,50,117,840,22)
        button("◀",27,144,66,#selector(prev));button("▶",846,144,66,#selector(next))
        label(position,12,yellow);place(position,28,84,680,22)
        button("Move",712,79,201,#selector(changeSection),moveButton)
        button("Front desk",25,28,117,#selector(desk))
        button("Stock shelf",144,28,123,#selector(stock))
        button("Save",269,28,146,#selector(store),save)
        button("Queue",416,28,96,#selector(queue))
        button("Play all",514,28,130,#selector(all),action)
        let go=NSButton();button("Play / View",647,28,143,#selector(start),go);go.image=NSImage(systemSymbolName:"play.fill",accessibilityDescription:nil);go.imagePosition = .imageLeading
        button("Close",793,28,120,#selector(close))
        newName.placeholderString="Name your playlist";newName.target=self;newName.action=#selector(commitCreate)
        place(newName,28,490,492,28)
        button("Create",524,487,218,#selector(commitCreate),newSave)
        button("Cancel",745,487,166,#selector(cancelCreate),newCancel)
        cancelCreate()
    }
    func show(_ kind:String,items:[Item],selected:Item?,library:Library){
        cancelCreate();glass.neon=kind=="clip";self.kind=kind;self.library=library;raw=items.filter{$0.kind==kind}
        department.stringValue="HOMEBUSTER     /     "+(["music":"RECORDS & CDs","movie":"MOVIES","clip":"VIDEO JUKEBOX","image":"GALLERY"][kind] ?? kind)
        action.title=kind=="image" ? "Slideshow":"Play all"
        query.stringValue="";order.selectItem(at:0)
        favorites=UserDefaults.standard.dictionary(forKey:key) as? [String:[String]] ?? [:]
        menus();filter()
        if let index=self.items.firstIndex(where:{$0.url==selected?.url}) {choose(index,double:false)}
        panel.center();panel.presentInStore();panel.storeContent?.window?.makeFirstResponder(nil)
        for side in [-1,1] {
            let d=NSView(frame:NSRect(x:side<0 ? 0:470,y:0,width:470,height:580))
            d.wantsLayer=true;d.layer?.backgroundColor=royal.cgColor;d.layer?.borderColor=yellow.cgColor;d.layer?.borderWidth=4
            let text=NSTextField(labelWithString:side<0 ? "HOME":"BUSTER")
            text.font=NSFont(name:"HelveticaNeue-CondensedBlack",size:66);text.textColor=yellow
            text.alignment=side<0 ? .right:.left;text.frame=NSRect(x:20,y:248,width:430,height:84);d.addSubview(text)
            panel.storeContent?.addSubview(d)
            NSAnimationContext.runAnimationGroup({c in c.duration=0.48;c.timingFunction=CAMediaTimingFunction(name:.easeInEaseOut)
                d.animator().setFrameOrigin(NSPoint(x:side<0 ? -470:940,y:0))
            },completionHandler:{d.removeFromSuperview()})
        }
    }
    private func menus(){lists.removeAllItems();lists.addItem(withTitle:"All titles");lists.addItems(withTitles:favorites.keys.sorted())}
    private func persist(){UserDefaults.standard.set(favorites,forKey:key)}
    private func editing(_ active:Bool){
        for view:NSView in [newName,newSave,newCancel] {view.isHidden = !active}
        for view in panel.storeContent?.subviews ?? [] where view !== newName && view !== newSave && view !== newCancel && view.frame.origin.y>480 && view.frame.origin.y<530 {view.isHidden=active}
    }
    @objc private func createList(){
        editing(true);newName.stringValue="";newName.window?.makeFirstResponder(newName)
    }
    @objc private func cancelCreate(){editing(false)}
    @objc private func commitCreate(){
        let name=newName.stringValue.trimmingCharacters(in:.whitespacesAndNewlines)
        guard !name.isEmpty, name != "All titles",favorites[name]==nil else{NSSound.beep();return}
        cancelCreate();favorites[name]=current.map{[$0.url.path]} ?? [];persist();menus();position.stringValue="Created “"+name+"”"
    }
    @objc private func store(){
        guard let path=current?.url.path else{return}
        if let name=list {favorites[name]?.removeAll{$0==path};persist();filter();return}
        if favorites.isEmpty {createList();return}
        let m=NSMenu()
        for name in favorites.keys.sorted(){
            let item=m.addItem(withTitle:name,action:#selector(insert(_:)),keyEquivalent:"");item.target=self
            if favorites[name]?.contains(path)==true {item.state = .on}
        }
        m.popUp(positioning:nil,at:NSPoint(x:0,y:32),in:save)
    }
    @objc private func insert(_ sender:NSMenuItem){
        guard let path=current?.url.path else{return}
        let name=sender.title
        if favorites[name]?.contains(path) != true {favorites[name]?.append(path);persist()}
        position.stringValue="Saved to “"+name+"”"
    }
    @objc private func pickList(){query.stringValue="";order.selectItem(at:list==nil ? 0:5);filter();panel.storeContent?.window?.makeFirstResponder(nil)}
    func controlTextDidChange(_ obj:Notification){filter()}
    @objc private func filter(){
        let q=query.stringValue
        let listOrder=(list.flatMap{favorites[$0]} ?? []).enumerated().reduce(into:[String:Int]()){$0[$1.element]=$1.offset}
        let selectedList=list != nil
        items=raw.filter{ i in
            if selectedList && listOrder[i.url.path]==nil {return false}
            return q.isEmpty || [i.title,i.artist,i.album,i.genre,i.collection].joined(separator:" ").localizedCaseInsensitiveContains(q)
        }
        switch order.indexOfSelectedItem {
        case 1:items.sort{$0.added>$1.added}
        case 2:items.sort{($0.genre,$0.title)<($1.genre,$1.title)}
        case 3:items.sort{($0.collection,$0.title)<($1.collection,$1.title)}
        case 4:items.sort{($0.artist,$0.album,$0.title)<($1.artist,$1.album,$1.title)}
        case 5:items.sort{(listOrder[$0.url.path] ?? 0)<(listOrder[$1.url.path] ?? 0)}
        default:items.sort{$0.title.localizedStandardCompare($1.title) == .orderedAscending}
        }
        cards.values.forEach{$0.removeFromSuperview()};cards.removeAll();idx=0;render(false)
    }
    fileprivate func shift(_ d:Int){guard !items.isEmpty else{return};choose(min(items.count-1,max(0,idx+d)),double:false)}
    fileprivate func choose(_ i:Int,double:Bool){
        panel.storeContent?.window?.makeFirstResponder(nil)
        guard items.indices.contains(i) else{return}
        let animate=abs(i-idx)<4;idx=i;render(animate);if double{start()}
    }
    private func render(_ animate:Bool){
        moveButton.isHidden=current==nil || (kind != "movie" && kind != "clip")
        moveButton.title=kind=="clip" ? "Move to Movies":"Move to Music Videos"
        save.title=list == nil ? "Add to playlist":"Remove title"
        guard let item=current else {
            title.stringValue=raw.isEmpty ? "This shelf is empty":"No matching covers"
            details.stringValue=raw.isEmpty ? "Visit the front desk to import media.":"Select All titles or change your search."
            position.stringValue="";return
        }
        title.stringValue=item.title
        details.stringValue=[item.artist,item.album,item.genre,item.collection].filter{!$0.isEmpty}.joined(separator:"   •   ")
        position.stringValue="\(idx+1)   /   \(items.count)      •      Swipe sideways or use ← →      •      Return to play"
        for (i,v) in cards where abs(i-idx)>3 {v.removeFromSuperview();cards[i]=nil}
        for i in max(0,idx-3)...min(items.count-1,idx+3){
            let d=i-idx, distance=abs(d)
            let v=cards[i] ?? Sleeve(i,items[i],self,library)
            let w:CGFloat=distance==0 ? (kind=="clip" ? 386:kind=="music" ? 260:198):150
            let h:CGFloat=distance==0 ? (kind=="clip" ? 241:266):(kind=="clip" ? 108:kind=="music" ? 150:199)
            let x:CGFloat=470+CGFloat(d)*166+CGFloat(d.signum())*(kind=="clip" ? 122:kind=="music" ? 58:29)
            let rect=NSRect(x:x-w/2,y:(291-h)/2,width:w,height:h)
            if cards[i]==nil {cards[i]=v;rail.addSubview(v);v.frame=rect}
            v.layer?.borderColor=(distance==0 ? yellow:royal).cgColor
            NSAnimationContext.runAnimationGroup{c in
                c.duration=animate ? 0.19:0
                v.animator().frame=rect;v.animator().alphaValue=1-CGFloat(distance)*0.22
            }
        }
    }
    @objc private func prev(){shift(-1)}
    @objc private func next(){shift(1)}
    func dismiss(){close()}
    @objc private func close(){panel.dismissStore()}
    @objc private func desk(){close();configure?()}
    @objc private func stock(){if !items.isEmpty {close();display?(Array(items[idx...])+Array(items[..<idx]))}}
    @objc private func queue(){if let item=current {enqueue?([item]);position.stringValue="Queued “"+item.title+"”"}}
    @objc func start(){if let item=current {close();play?([item])}}
    @objc private func all(){guard !items.isEmpty else{return};close();if kind=="image"{slideshow?(items)}else{play?(items)}}
}
