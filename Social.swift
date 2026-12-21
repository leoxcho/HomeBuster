import AppKit
import SceneKit
import MultipeerConnectivity

private struct LobbyEvent: Codable {
    var type:String
    var text = ""
    var color = 0
    var x:Float = 0, z:Float = 0, yaw:Float = 0
    var seconds:Double = 0
    var playing = false
    var outfit:[Int]?
    var seated:Bool?, moving:Bool?, upstairs:Bool?
}

final class Social: NSObject, NSTextFieldDelegate, MCSessionDelegate, MCNearbyServiceAdvertiserDelegate, MCNearbyServiceBrowserDelegate {
    let avatars = SCNNode(), avatar = SCNNode()
    var receive:((String,Double,Bool)->Void)?
    private let nickname = NSTextField(string:UserDefaults.standard.string(forKey:"visitor") ?? "Visitor \(Int.random(in:100...999))")
    private let colors = NSSegmentedControl(labels:["Blue","Gold","Coral","Mint"],trackingMode:.selectOne,target:nil,action:nil)
    private let available = NSPopUpButton()
    private let online = NSButton(checkboxWithTitle:"Visible nearby • allow invitations",target:nil,action:nil)
    private let sharing = NSButton(checkboxWithTitle:"Share titles & follow playback",target:nil,action:nil)
    private let field = NSTextField()
    private let transcript = NSTextView()
    private var panel:NSWindow?
    private var session:MCSession?
    private var ad:MCNearbyServiceAdvertiser?
    private var browser:MCNearbyServiceBrowser?
    private var peers:[MCPeerID] = []
    private var visitors:[MCPeerID:SCNNode] = [:]
    private var last:Double = 0
    private var packet = LobbyEvent(type:"pose")
    override init(){
        super.init()
        colors.selectedSegment = max(0,min(3,UserDefaults.standard.integer(forKey:"shirt")))
        var v=VisitorRig.clean(UserDefaults.standard.array(forKey:"outfit") as? [Int] ?? [])
        v[1]=colors.selectedSegment
        apply(v)
    }
    private var rig:VisitorRig!
    private var remote=[MCPeerID:VisitorRig]()
    private let preview=SCNNode()
    private var dressing:NSWindow?
    private var controls=[NSPopUpButton]()
    func pose(seated:Bool,moving:Bool,upstairs:Bool){
        packet.seated=seated;packet.moving=moving;packet.upstairs=upstairs
        rig.animate(seated,moving)
    }
    private func apply(_ v:[Int]){
        rig?.base.removeFromParentNode()
        rig=VisitorRig(v)
        avatar.addChildNode(rig.base)
        packet.outfit=rig.style
        colors.selectedSegment=rig.style[1]
        for (i,control) in controls.enumerated(){control.selectItem(at:rig.style[i])}
        preview.childNodes.forEach{$0.removeFromParentNode()}
        preview.addChildNode(VisitorRig(v).base)
        UserDefaults.standard.set(rig.style,forKey:"outfit")
        UserDefaults.standard.set(rig.style[1],forKey:"shirt")
    }
    @objc func wardrobe(){
        if dressing==nil {
            let panel=NSWindow(contentRect:NSMakeRect(0,0,655,526),styleMask:[.titled,.closable],backing:.buffered,defer:false)
            panel.isReleasedWhenClosed=false
            panel.title="HomeBuster  •  Fitting room"
            dressing=panel
            let view=SCNView(frame:NSMakeRect(0,0,320,526))
            let scene=SCNScene()
            view.scene=scene
            scene.background.contents=NSColor(srgbRed:0.03,green:0.12,blue:0.35,alpha:1)
            scene.rootNode.addChildNode(preview)
            preview.eulerAngles.y = .pi
            let camera=SCNNode()
            camera.camera=SCNCamera()
            camera.camera?.usesOrthographicProjection=true
            camera.camera?.orthographicScale=2.36
            camera.position=SCNVector3(0,0.95,4)
            scene.rootNode.addChildNode(camera)
            view.pointOfView=camera
            view.autoenablesDefaultLighting=true
            view.antialiasingMode = .multisampling4X
            panel.contentView?.addSubview(view)
            func label(_ text:String,_ x:Int,_ y:Int,_ size:CGFloat){
                let l=NSTextField(labelWithString:text)
                l.font = .systemFont(ofSize:size,weight:.semibold)
                l.frame=NSRect(x:x,y:y,width:285,height:28)
                panel.contentView?.addSubview(l)
            }
            label("Your look",344,475,22)
            for (i,options) in VisitorRig.options.enumerated(){
                let y=425-i*40
                label(options[0],345,y-5,13)
                let pop=NSPopUpButton(frame:NSRect(x:449,y:y,width:182,height:26))
                pop.addItems(withTitles:Array(options.dropFirst()))
                pop.selectItem(at:rig.style[i])
                pop.target=self; pop.action=#selector(styleChanged)
                panel.contentView?.addSubview(pop)
                controls.append(pop)
            }
            label("Rotate",345,55,13)
            let slider=NSSlider(value:0,minValue:-180,maxValue:180,target:self,action:#selector(rotate(_:)))
            slider.frame=NSMakeRect(450,58,180,25)
            panel.contentView?.addSubview(slider)
            label("Changes save automatically on this Mac.",345,12,12)
            panel.center()
        }
        dressing?.presentInStore()
    }
    @objc private func rotate(_ slider:NSSlider){preview.eulerAngles.y = .pi + CGFloat(slider.doubleValue)*(.pi/180)}
    @objc private func styleChanged(){apply(controls.map{$0.indexOfSelectedItem})}
    private let member = NSTextField(labelWithString:"")
    private func card() -> NSView {
        let card = NSView()
        card.wantsLayer = true
        card.layer?.cornerRadius = 12
        card.layer?.backgroundColor = NSColor(calibratedRed:0.02,green:0.13,blue:0.49,alpha:1).cgColor
        card.layer?.borderColor = NSColor.systemYellow.cgColor
        card.layer?.borderWidth = 2
        card.heightAnchor.constraint(equalToConstant:112).isActive = true
        let id = UserDefaults.standard.string(forKey:"memberID") ?? String(UUID().uuidString.prefix(8))
        UserDefaults.standard.set(id,forKey:"memberID")
        nickname.delegate = self
        member.stringValue = nickname.stringValue
        let brand = NSTextField(labelWithString:"HomeBuster")
        let number = NSTextField(labelWithString:"MEMBER  /  "+id)
        let motto = NSTextField(labelWithString:"Your Media. Your Store. Your World.")
        brand.font = .systemFont(ofSize:23,weight:.black)
        number.font = .monospacedSystemFont(ofSize:11,weight:.medium)
        member.font = .systemFont(ofSize:17,weight:.bold)
        motto.font = .systemFont(ofSize:12,weight:.medium)
        for (label,frame) in [(brand,NSMakeRect(16,70,174,32)),(number,NSMakeRect(200,77,165,18)),(member,NSMakeRect(16,35,338,26)),(motto,NSMakeRect(16,12,338,20))] {
            label.frame = frame
            label.textColor = label === brand || label === motto ? .systemYellow : .white
            card.addSubview(label)
        }
        return card
    }
    func controlTextDidChange(_ obj:Notification) {
        member.stringValue = String(nickname.stringValue.prefix(14))
        UserDefaults.standard.set(member.stringValue,forKey:"visitor")
    }
    func show(){
        if panel == nil {
            let win = NSWindow(contentRect:NSRect(x:0,y:0,width:410,height:620),styleMask:[.titled,.closable],backing:.buffered,defer:false)
            win.title = "HomeBuster  •  Social lounge"
            win.isReleasedWhenClosed = false
            panel = win
            let stack = NSStackView()
            stack.orientation = .vertical
            stack.spacing = 10
            stack.frame = NSRect(x:20,y:20,width:370,height:580)
            win.contentView?.addSubview(stack)
            colors.target = self
            colors.action = #selector(change)
            online.target = self
            online.action = #selector(toggle)
            field.placeholderString = "Message friends and press Return"
            field.target = self
            field.action = #selector(sendChat)
            transcript.isEditable = false
            transcript.autoresizingMask = [.width]
            let scroll = NSScrollView()
            scroll.hasVerticalScroller = true
            scroll.documentView = transcript
            scroll.heightAnchor.constraint(greaterThanOrEqualToConstant:150).isActive = true
            let button = NSButton(title:"Invite selected visitor",target:self,action:#selector(invite))
            for v:NSView in [card(),nickname,colors,NSButton(title:"Fitting room…",target:self,action:#selector(wardrobe)),online,available,button,sharing,scroll,field] {
                stack.addArrangedSubview(v)
                v.widthAnchor.constraint(equalToConstant:370).isActive = true
            }
            log("Private until visible. Only invite or accept people you know. Uncheck visibility to disconnect.")
            win.center()
        }
        panel?.presentInStore()
    }
    private func log(_ line:String){
        transcript.string += line + "\n"
        if transcript.string.count > 16000 {transcript.string = String(transcript.string.suffix(12000))}
        transcript.scrollToEndOfDocument(nil)
    }
    @objc private func change(){
        var v=rig.style;v[1]=colors.selectedSegment;apply(v)
        UserDefaults.standard.set(colors.selectedSegment,forKey:"shirt")
    }
    @objc private func toggle(){
        nickname.isEnabled = online.state == .off
        if online.state == .off {
            ad?.stopAdvertisingPeer()
            browser?.stopBrowsingForPeers()
            session?.disconnect()
            ad = nil
            session = nil
            browser = nil
            peers.removeAll()
            available.removeAllItems()
            visitors.values.forEach{$0.removeFromParentNode()}
            visitors.removeAll(); remote.removeAll()
            sharing.state = .off
            log("Disconnected")
            return
        }
        let name = String(nickname.stringValue.prefix(24).unicodeScalars.prefix(14))
        let me = MCPeerID(displayName:name.isEmpty ? "Visitor" : name)
        nickname.stringValue = me.displayName
        member.stringValue = me.displayName
        UserDefaults.standard.set(me.displayName,forKey:"visitor")
        session = MCSession(peer:me,securityIdentity:nil,encryptionPreference:.required)
        session?.delegate = self
        ad = MCNearbyServiceAdvertiser(peer:me,discoveryInfo:nil,serviceType:"homebuster")
        ad?.delegate = self
        browser = MCNearbyServiceBrowser(peer:me,serviceType:"homebuster")
        browser?.delegate = self
        ad?.startAdvertisingPeer()
        browser?.startBrowsingForPeers()
        log("Searching nearby…")
    }
    @objc private func invite(){
        let i = available.indexOfSelectedItem
        guard peers.indices.contains(i), let session else {log("Choose a nearby visitor first.");return}
        browser?.invitePeer(peers[i],to:session,withContext:nil,timeout:30)
        log("Invited \(peers[i].displayName)")
    }
    @objc private func sendChat(){
        guard let session,!session.connectedPeers.isEmpty else {log("Connect first");return}
        let message = String(field.stringValue.prefix(500))
        guard !message.isEmpty else {return}
        send(LobbyEvent(type:"chat",text:message))
        log("Me  ·  "+message)
        field.stringValue = ""
    }
    private func send(_ event:LobbyEvent){
        guard let session,!session.connectedPeers.isEmpty,let data = try? JSONEncoder().encode(event) else {return}
        do {try session.send(data,toPeers:session.connectedPeers,with:event.type == "pose" ? .unreliable : .reliable)}
        catch {if event.type != "pose" {log(error.localizedDescription)}}
    }
    func update(_ x:Float,_ z:Float,_ yaw:Float){
        guard session != nil else {return}
        let now = ProcessInfo.processInfo.systemUptime
        if now-last < 0.1 {return}
        last = now
        packet.x = x
        packet.z = z
        packet.yaw = yaw
        packet.color = colors.selectedSegment
        send(packet)
    }
    func sync(_ title:String,_ seconds:Double,_ playing:Bool){
        if sharing.state == .on { send(LobbyEvent(type:"play",text:title,seconds:seconds,playing:playing)) }
    }
    func session(_ s:MCSession,peer p:MCPeerID,didChange state:MCSessionState){
        DispatchQueue.main.async {
            guard s === self.session else {return}
            if state == .connected { self.log(p.displayName+" joined") }
            if state == .notConnected {
                self.remote.removeValue(forKey:p)
                self.visitors.removeValue(forKey:p)?.removeFromParentNode()
                self.log(p.displayName+" disconnected")
            }
        }
    }
    func session(_ s:MCSession,didReceive data:Data,fromPeer p:MCPeerID){
        guard data.count <= 8192,let e = try? JSONDecoder().decode(LobbyEvent.self,from:data) else {return}
        DispatchQueue.main.async {
            guard s === self.session,s.connectedPeers.contains(p) else {return}
            switch e.type {
            case "chat": self.log(p.displayName+"  ·  "+String(e.text.prefix(500)))
            case "pose":
                guard abs(e.x)<500,abs(e.z)<500,(0...3).contains(e.color) else {return}
                let n = self.visitors[p] ?? SCNNode()
                if n.parent == nil {self.visitors[p] = n; self.avatars.addChildNode(n)}
                var style=VisitorRig.clean(e.outfit ?? [])
                style[1]=e.color
                if self.remote[p]?.style != style {
                    self.remote[p]?.base.removeFromParentNode()
                    let body=VisitorRig(style)
                    n.addChildNode(body.base)
                    self.remote[p]=body
                }
                self.remote[p]?.animate(e.seated ?? false,e.moving ?? false)
                SCNTransaction.begin()
                SCNTransaction.animationDuration = 0.1
                n.position = SCNVector3(CGFloat(e.x),e.upstairs == true ? 5:0,CGFloat(e.z))
                n.eulerAngles.y = CGFloat(e.yaw)
                SCNTransaction.commit()
            case "play":
                if self.sharing.state == .on,e.seconds>=0,e.seconds<1e6 { self.receive?(e.text,e.seconds,e.playing) }
            default: break
            }
        }
    }
    func advertiser(_ sender:MCNearbyServiceAdvertiser,didReceiveInvitationFromPeer p:MCPeerID,withContext context:Data?,invitationHandler:@escaping (Bool,MCSession?)->Void){
        DispatchQueue.main.async {
            guard self.ad === sender,let session = self.session else { invitationHandler(false,nil);return }
            let alert = NSAlert()
            alert.messageText = "Join \(p.displayName) in the store?"
            alert.informativeText = "Display names are unverified. Connected visitors can see your movements and chat."
            alert.addButton(withTitle:"Decline")
            alert.addButton(withTitle:"Join")
            invitationHandler(alert.runModal() == .alertSecondButtonReturn && self.session === session,session)
        }
    }
    func browser(_ sender:MCNearbyServiceBrowser,foundPeer p:MCPeerID,withDiscoveryInfo info:[String:String]?){
        DispatchQueue.main.async {
            guard sender === self.browser,!self.peers.contains(p) else {return}
            self.peers.append(p)
            self.available.menu?.addItem(withTitle:p.displayName,action:nil,keyEquivalent:"")
            if self.available.indexOfSelectedItem < 0 {self.available.selectItem(at:0)}
        }
    }
    func browser(_ sender:MCNearbyServiceBrowser,lostPeer p:MCPeerID){
        DispatchQueue.main.async {
            guard sender === self.browser,let i = self.peers.firstIndex(of:p) else {return}
            self.peers.remove(at:i)
            self.available.removeItem(at:i)
        }
    }
    func session(_ session:MCSession,didReceive stream:InputStream,withName streamName:String,fromPeer peerID:MCPeerID){stream.close()}
    func session(_ session:MCSession,didStartReceivingResourceWithName resourceName:String,fromPeer peerID:MCPeerID,with progress:Progress){progress.cancel()}
    func session(_ session:MCSession,didFinishReceivingResourceWithName resourceName:String,fromPeer peerID:MCPeerID,at localURL:URL?,withError error:Error?){}
}
