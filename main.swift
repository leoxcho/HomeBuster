import AppKit
import SceneKit
import GameController
import AVKit
import AVFoundation

#if HB_TEST
let testing = CommandLine.arguments.contains("--test")
#else
let testing = false
#endif

class Counter:NSObject,SCNSceneRendererDelegate {
 let lock=NSLock()
 var frames=0
 var times=[Double]()
 func reset(){lock.lock();times.removeAll(keepingCapacity:true);lock.unlock()}
 func report(){
  lock.lock();let t=times;lock.unlock()
  let gaps=zip(t,t.dropFirst()).map{($1-$0)*1000}.sorted()
  if !gaps.isEmpty {print("Frame gaps ms median",gaps[gaps.count/2],"p95",gaps[gaps.count*95/100],"max",gaps.last!,"over25",gaps.filter{$0>25}.count,"of",gaps.count)}
 }
 func renderer(_ renderer: SCNSceneRenderer, didRenderScene scene: SCNScene, atTime time: TimeInterval){lock.lock();frames+=1;times.append(CACurrentMediaTime());lock.unlock()}
 func count()->Int{lock.lock();defer{lock.unlock()};return frames}
}
class Tour:SCNView {
 let meter=Counter()
 let store=Store(), lib=Library(root:testing ? FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString):nil), friends=Social(), eye=SCNNode()
 lazy var walk=Walk(store.obstacles)
 var pos=CGPoint(x:0,y:10), yaw=0.0, pitch=0.0, third=false
 var path=[CGPoint](), keys=Set<UInt16>(), last=CACurrentMediaTime(), dragged=false
 var links=[ObjectIdentifier:Item](), generation=0, pages=[String:Int]()
 var tick:CADisplayLink!, toast=NSTextField(labelWithString:""), hide:Timer?
 var exterior=false, frameCount=0, padDown=false, quality=true
 let player=AVPlayer(), video=AVPlayerView(), photo=NSImageView()
 var queue=[Item](), current:Item?, slide:Timer?, full=false
 let covers=Covers()
 lazy var television=Television(self)
 var browsingTV=false,playingTV=false
 let screenMaterial=SCNMaterial()
 let feed=ScreenFeed()
 var coverJobs=[(Item,[SCNNode])](),loading=0
 var stockArt=[ObjectIdentifier:Any]()
 let artMaterial=SCNMaterial()
 var idleScreens=[SCNMaterial]()
 lazy var desk=Desk(self)
 var climb:Double?
 var upstairs=false,seated=false,custom=[String:[Item]]()
 var speed=3.0
 var defaults:UserDefaults {preferences}
 let preferences=testing ? UserDefaults(suiteName:"test."+UUID().uuidString)! : UserDefaults.standard
 var category="movie"
 override var acceptsFirstResponder:Bool {true}
 func start(){
  if testing{delegate=meter};eye.position=SCNVector3(0,1.58,10);friends.avatar.isHidden=true
  scene=store.scene; pointOfView=eye; eye.camera=SCNCamera(); eye.camera!.fieldOfView=72; eye.camera!.zNear=0.045; eye.camera!.zFar=50
  for n in [eye,friends.avatar,friends.avatars] {scene!.rootNode.addChildNode(n)}
  eye.camera?.screenSpaceAmbientOcclusionIntensity=1.45
  eye.camera?.screenSpaceAmbientOcclusionRadius=0.42
  eye.camera?.bloomIntensity=0.22
  eye.camera?.bloomThreshold=0.92
  preferredFramesPerSecond=60; antialiasingMode = .multisampling4X; isPlaying=true
  GCController.startWirelessControllerDiscovery(completionHandler:nil)
  toast.alignment = .center; toast.font = .boldSystemFont(ofSize:14); toast.textColor = .white; toast.backgroundColor=NSColor.black.withAlphaComponent(0.78); toast.drawsBackground=true
  video.player=player; photo.imageScaling = .scaleProportionallyUpOrDown; photo.wantsLayer=true; photo.layer?.backgroundColor=NSColor.black.cgColor
  for v:NSView in [photo,video,toast] {addSubview(v); v.isHidden=true}
  idleScreens=store.screens.compactMap{$0.geometry?.firstMaterial}
  screenMaterial.lightingModel = .constant
  for n in store.slots.values.flatMap({$0}) {
   stockArt[ObjectIdentifier(n)]=n.geometry?.firstMaterial?.diffuse.contents
  }
  covers.reclassify={[weak self] item,kind in
   guard let self else{return}
   self.lib.move(item,to:kind){
    self.custom=[:];self.populate();self.note(self.lib.error ?? (kind=="clip" ? "Moved to Music Videos":"Moved to Movies"))
   }
  }
  desk.restore();populate()
  covers.configure={[weak self] in self?.desk.open()}
  covers.enqueue={[weak self] list in self?.queue+=list;self?.note("Queued \(list.count)")}
  covers.play={[weak self] list in self?.begin(list)}
  covers.display={[weak self] list in
   guard let self,let kind=list.first?.kind else{return}
   if kind=="image" { self.desk.assign(list.map{$0.url},nil) }
   else {self.custom[kind]=list;self.populate();self.note("Shelf updated")}
  }
  covers.slideshow={[weak self] list in
   self?.begin(list)
   self?.slide=Timer.scheduledTimer(withTimeInterval:5,repeats:true){[weak self] _ in self?.next()}
  }
  friends.receive = { [weak self] title,seconds,on in
   guard let self, let i=self.lib.items.first(where:{$0.title==title && $0.kind != "image"}),seconds.isFinite,seconds>=0 else{return}
   if self.current?.url != i.url { self.queue=[]; self.play(i,broadcast:false) }
   self.player.seek(to:CMTime(seconds:seconds,preferredTimescale:600))
   if on { self.player.play() } else { self.player.pause() }
  }
  NotificationCenter.default.addObserver(forName:.AVPlayerItemDidPlayToEndTime,object:nil,queue:.main){[weak self] n in
   if let self, let item=n.object as? AVPlayerItem,item === self.player.currentItem { self.next() }
  }
  NotificationCenter.default.addObserver(forName:NSWindow.didResignKeyNotification,object:window,queue:.main){[weak self] _ in self?.keys.removeAll()}
  StoreUI.shared.install(self)
  tick=displayLink(target:self,selector:#selector(refresh(_:)))
  tick.preferredFrameRateRange=CAFrameRateRange(minimum:30,maximum:60,preferred:60)
  tick.add(to:.main,forMode:.common)
  rendersContinuously=true
  func syncLayer(_ layer:CALayer?){
    if let metal=layer as? CAMetalLayer {metal.displaySyncEnabled=true;metal.maximumDrawableCount=3}
    layer?.sublayers?.forEach{syncLayer($0)}
  }
  syncLayer(layer)
  note("WASD walk   •   Drag to look   •   Click to explore   •   I front desk   •   H controls",10)
 }
 override func layout(){super.layout(); photo.frame=bounds; video.frame=bounds; toast.frame=NSRect(x:0,y:20,width:bounds.width,height:32)}
 func note(_ msg:String,_ duration:Double=4){toast.stringValue=msg;toast.isHidden=false;hide?.invalidate();hide=Timer.scheduledTimer(withTimeInterval:duration,repeats:false){[weak self] _ in self?.toast.isHidden=true}}
 @objc func refresh(_ link:CADisplayLink){step(link.targetTimestamp)}
 func step(_ timestamp:Double=CACurrentMediaTime()){
  frameCount+=1
  if loading<2,let (i,targets)=coverJobs.popLast(){
   loading+=1
   lib.art(i){[weak self,generation] image in
    guard let self else{return}
    self.loading-=1
    guard generation==self.generation else{return}
    let art=image ?? self.ticket(i.title)
    for target in targets {target.geometry?.firstMaterial?.diffuse.contents=art}
   }
  }
  feed.draw(player,screenMaterial)
  store.platter?.isPaused = player.rate == 0 || current?.kind != "music"
  for loop in desk.loops.values {loop.sample()}
  let now=timestamp,dt=max(0,min(0.05,now-last)); last=now
  guard StoreUI.shared.source==nil else{return}
  guard (window?.isKeyWindow==true || testing),!full else{return}
  if let start=climb {
   let t=min(1,(now-start)/2.5),f=upstairs ? 1-t:t
   let z=8.25-7.5*f,y=5*max(0,min(1,(7.5-z)/6))
   let dir:CGFloat=upstairs ? .pi:0
   friends.avatar.position=SCNVector3(8,y,z);friends.avatar.eulerAngles.y=dir
   friends.pose(seated:false,moving:true,upstairs:upstairs);friends.avatar.isHidden = !third
   eye.position=SCNVector3(8,y+(third ? 2.08:1.58),z+(third ? (upstairs ? -1:1):0))
   eye.eulerAngles=SCNVector3(upstairs ? -0.61:0.25,dir,0)
   if t>=1 {climb=nil;level(!upstairs)}
   return
  }
  if exterior {eye.position=SCNVector3(0,1.65,21);eye.eulerAngles=SCNVector3(0.12,0,0);friends.avatar.isHidden=true;return}
  let pad=GCController.controllers().first?.extendedGamepad
  func axis(_ a:GCControllerAxisInput?)->Double {let v=Double(a?.value ?? 0); return abs(v)>0.14 ? v:0}
  func key(_ k:UInt16)->Double { keys.contains(k) ? 1:0 }
  yaw += (key(123)-key(124)-axis(pad?.rightThumbstick.xAxis))*dt*2
  pitch=max(-1.35,min(1.35,pitch+(key(126)-key(125)+axis(pad?.rightThumbstick.yAxis))*dt*1.6))
  let pressed=pad?.buttonA.isPressed==true
  if pressed && !padDown { interact(CGPoint(x:bounds.midX,y:bounds.midY)) };padDown=pressed
  let f=key(13)-key(1)+axis(pad?.leftThumbstick.yAxis),r=key(2)-key(0)+axis(pad?.leftThumbstick.xAxis)
  if seated && (abs(f)+abs(r)>0.1) {sit(false)}
  let previous=pos
  let a=sin(yaw),b=cos(yaw)
  var dx=r*b-f*a,dz = -f*b-r*a
  if f != 0 || r != 0 {path=[]}
  else if let p=path.first {dx=p.x-pos.x;dz=p.y-pos.y;if hypot(dx,dz)<0.045 { path.removeFirst() }}
  let scale=min(1,dt*speed/max(0.001,hypot(dx,dz)))
  if abs(pos.x-8)<0.87 && ((!upstairs && pos.y<7.93 && pos.y>7.5 && dz < -0.2) || (upstairs && pos.y>1.08 && pos.y<1.5 && dz>0.2)) {ascend();return}
  if walk.free(CGPoint(x:pos.x+dx*scale,y:pos.y)){pos.x+=dx*scale}
  if walk.free(CGPoint(x:pos.x,y:pos.y+dz*scale)){pos.y+=dz*scale}
  let height:CGFloat=upstairs ? 5:0
  friends.pose(seated:seated,moving:previous != pos,upstairs:upstairs)
  friends.avatar.position=SCNVector3(pos.x,height,pos.y); friends.avatar.eulerAngles.y=seated ? .pi:yaw
  var d=0.0
  if third {while d<2.4 && walk.free(CGPoint(x:pos.x+a*(d+0.1),y:pos.y+b*(d+0.1))){d+=0.1}}
  if seated && third {d=2.75}
  friends.avatar.isHidden=d<0.6
  eye.position=SCNVector3(pos.x+a*d,height+(seated ? 1.27:1.58)+d*(seated ? 0.47:0.26),pos.y+b*d);eye.eulerAngles=SCNVector3(pitch-d*(seated ? 0.12:0.14),yaw,0)
  friends.update(Float(pos.x),Float(pos.y),Float(seated ? .pi:yaw))
 }
 override func mouseDown(with event:NSEvent){dragged=false}
 override func mouseDragged(with e:NSEvent){dragged=true;yaw-=e.deltaX*0.005;pitch=min(1.35,max(-1.35,pitch-e.deltaY*0.005))}
 override func mouseUp(with e:NSEvent){if !dragged {interact(convert(e.locationInWindow,from:nil))}}
 func sit(_ on:Bool){
  if upstairs {return}
  path=[];seated=on;pos=on ? store.seat:CGPoint(x:0,y:-4.25);yaw=on ? .pi:0;pitch=on ? 0.15:0
  if on {note("C   Change view     •     WASD   Stand up     •     F   Enlarge screen")}
 }
 func ascend(){
  if climb != nil {return}
  exterior=false;seated=false;path=[];climb=CACurrentMediaTime()
 }
 func level(_ upper:Bool){
  climb=nil
  exterior=false;seated=false;upstairs=upper;path=[];keys.removeAll()
  walk=Walk(upper ? store.upperObstacles:store.obstacles)
  pos=upper ? store.landing:store.downstairs;yaw=upper ? 1.1:0;pitch=0
  note(upper ? "Upstairs   /   Wardrobe & extras":"Main floor")
 }
 func interact(_ p:CGPoint){
  if exterior {exterior=false;return}
  hits: for hit in hitTest(p,options:[SCNHitTestOption.searchMode:SCNHitTestSearchMode.all.rawValue,SCNHitTestOption.sortResults:true]) {
   var node:SCNNode?=hit.node
   while let n=node {
    if n.name=="glow" {continue hits}
    if n === friends.avatar {continue hits}
    if let idx=store.slots["image"]?.firstIndex(of:n){desk.open(idx);return}
    if let i=links[ObjectIdentifier(n)] {browse(i.kind,i);return}
    switch n.name {
    case "stairs":ascend();return
    case "down":ascend();return
    case "wardrobe":friends.wardrobe();return
    case "seat":sit(!seated);return
    case "lights":desk.lighting();return
    case "decor":desk.open();return
    case "floor":if seated {sit(false)};path=walk.route(pos,CGPoint(x:hit.worldCoordinates.x,y:hit.worldCoordinates.z));return
    case "import":desk.open();return
    case "social":friends.show();return
    case "jukebox","clip":browse("clip");return
    case "tv":television.show();return
    case "music","movie","image":browse(n.name!);return
    case "store":desk.open();return
    default:break
    }
    node=n.parent
   }
   for (kind,nodes) in store.slots where nodes.contains(hit.node){browse(kind);return}
   if hit.node === friends.avatar || hit.node.parent === friends.avatar{continue}
   break
  }
 }
 override func keyUp(with e:NSEvent){keys.remove(e.keyCode)}
 override func keyDown(with e:NSEvent){
  keys.insert(e.keyCode);if e.isARepeat{return}
  switch e.keyCode {
  case 11:exterior.toggle();note(exterior ? "Click to enter":"Welcome back")
  case 53:collapse();exterior=false
  case 34:desk.open()
  case 32:ascend()
  case 15:friends.wardrobe()
  case 17:sit(!seated)
  case 8:third.toggle();defaults.set(third,forKey:"third")
  case 49:toggle()
  case 3:expand()
  case 45:skip()
  case 35:friends.show()
  case 18:browse("movie")
  case 19:browse("music")
  case 20:browse("image")
  case 21:browse("clip")
  case 14:interact(CGPoint(x:bounds.midX,y:bounds.midY))
  case 5:desk.graphics()
  case 4:help()
  default:break
  }
 }
 func help(){
  let a=NSAlert();a.messageText="Welcome to HomeBuster"
  a.informativeText="""
  Walk with WASD or click the carpet. Drag or use arrows to look. Click an object or press E at screen center. C switches camera. Gamepad sticks move and look, A selects.

  B   Visit storefront     I   Front desk settings
  U   Change floor     R   Wardrobe     T   Sit / stand
  1   Movies     2   Music     3   Gallery     4   Jukebox
  P   Friends and avatar     G   Graphics and statistics

  Space   Play or pause     N   Next     F   Enlarge
  Esc   Return to store     ⌃⌘F   Toggle window fullscreen

  Click a wall frame to set individual art or looping video.
  """
  let info=NSPanel(contentRect:NSRect(x:0,y:0,width:540,height:320),styleMask:[.titled,.closable],backing:.buffered,defer:false)
  info.title=a.messageText
  let text=NSTextField(wrappingLabelWithString:a.informativeText)
  text.frame=NSRect(x:24,y:14,width:492,height:280);info.contentView?.addSubview(text)
  info.center();info.presentInStore()
 }
}
extension Tour {
 func ordered(_ kind:String)->[Item]{custom[kind] ?? lib.items.filter{$0.kind==kind}}
 func browse(_ kind:String,_ selected:Item?=nil,onTV:Bool=false){
  browsingTV=onTV
  category=kind
  covers.show(kind,items:lib.items.filter{$0.kind==kind},selected:selected,library:lib)
 }
 func begin(_ list:[Item]){
  guard let first=list.first else{return}
  playingTV=browsingTV;browsingTV=false
  window?.makeKeyAndOrderFront(nil);collapse();queue=Array(list.dropFirst());play(first)
  if first.kind=="movie" && !seated && !playingTV {expand()}
 }
 func populate(){
  generation+=1;links.removeAll();coverJobs.removeAll()
  for (kind,nodes) in store.slots {
   guard kind != "image" else{continue}
   let items=ordered(kind)
   guard !items.isEmpty else{
    for n in nodes {n.geometry?.firstMaterial?.diffuse.contents=stockArt[ObjectIdentifier(n)]}
    continue
   }
   let offset=(pages[kind] ?? 0)*nodes.count
   var faces=[URL:[SCNNode]]()
   for (j,n) in nodes.enumerated(){
    let i=items[(offset+j)%items.count];links[ObjectIdentifier(n)]=i
    faces[i.url,default:[]].append(n)
   }
   for i in items where faces[i.url] != nil {
    coverJobs.append((i,faces[i.url]!))
   }
  }
 }
 func ticket(_ s:String)->NSImage{
  let img=NSImage(size:NSSize(width:180,height:240));img.lockFocus()
  NSColor(red:0.02,green:0.16,blue:0.62,alpha:1).setFill();NSRect(x:0,y:0,width:180,height:240).fill()
  NSColor.systemYellow.setStroke();NSBezierPath(rect:NSRect(x:6,y:6,width:168,height:228)).stroke()
  ("HOMEBUSTER\n\n"+s as NSString).draw(in:NSRect(x:14,y:15,width:152,height:200),withAttributes:[.font:NSFont.boldSystemFont(ofSize:18),.foregroundColor:NSColor.systemYellow]);img.unlockFocus();return img
 }
 func skip(){
  if queue.isEmpty,let current,["clip","movie","music"].contains(current.kind) {
   let section=ordered(current.kind)
   if section.count>1,let index=section.firstIndex(where:{$0.url==current.url}){
    queue=[section[(index+1)%section.count]]
   }
  }
  next()
 }
 func next(){
  if queue.isEmpty {slide?.invalidate();note("End of queue");return}
  let enlarged=full
  play(queue.removeFirst())
  if enlarged && current?.kind != "music" {expand()}
 }
 func collapse(){slide?.invalidate();full=false;photo.isHidden=true;video.isHidden=true;window?.makeFirstResponder(self)}
 func expand(){guard let i=current else{return};full=true;photo.isHidden=i.kind != "image";video.isHidden = !photo.isHidden;window?.makeFirstResponder(self)}
 func toggle(){guard let i=current,i.kind != "image" else{return};let on=player.rate==0;if on {player.play()} else {player.pause()};friends.sync(i.title,player.currentTime().seconds,on)}
 func play(_ i:Item,broadcast:Bool=true){
  guard FileManager.default.isReadableFile(atPath:i.url.path) else {note("File unavailable. Check the drive.");return}
  current=i;player.pause();feed.detach();player.replaceCurrentItem(with:nil)
  for (n,m) in zip(store.screens,idleScreens) {n.geometry?.firstMaterial=(i.kind=="music" || i.kind=="image") ? m:screenMaterial}
  if i.kind=="image" || i.kind=="music" {
   func display(_ image:NSImage){
    let canvas=NSImage(size:NSSize(width:1280,height:720))
    canvas.lockFocus()
    NSColor.black.setFill(); NSRect(x:0,y:0,width:1280,height:720).fill()
    let factor=min(1280/max(1,image.size.width),720/max(1,image.size.height))
    let w=image.size.width*factor,h=image.size.height*factor
    image.draw(in:NSRect(x:(1280-w)/2,y:(720-h)/2,width:w,height:h))
    canvas.unlockFocus()
    self.artMaterial.lightingModel = .constant
    self.artMaterial.diffuse.contents=canvas
    for screen in self.store.screens where screen.name=="tv" {screen.geometry?.firstMaterial=self.artMaterial}
   }
   if i.kind=="image" {
    guard let image=NSImage(contentsOf:i.url) else {note("Cannot display image");return}
    photo.image=image;display(image);if !playingTV {expand()};return
   }
   display(ticket(i.title))
   lib.art(i){[weak self] image in if self?.current?.url==i.url,let image {display(image)} }
  }
  collapse()
  let av=AVPlayerItem(url:i.url)
  if i.kind=="clip" || i.kind=="movie" {
   screenMaterial.diffuse.contents=NSColor.black
   feed.attach(av)
  }
  player.replaceCurrentItem(with:av)
  player.play();note(i.title)
  if broadcast {friends.sync(i.title,0,true)}
  DispatchQueue.main.asyncAfter(deadline:.now()+2){if av === self.player.currentItem && av.status == .failed {self.collapse();self.note(av.error?.localizedDescription ?? "Unsupported media")}}
 }
}

let app=NSApplication.shared
app.setActivationPolicy(.regular)
let menu=NSMenu(),sub=NSMenu()
let m1=NSMenuItem();menu.addItem(m1);m1.submenu=sub
sub.addItem(withTitle:"Quit HomeBuster",action:#selector(NSApplication.terminate(_:)),keyEquivalent:"q")
let edit=NSMenu(title:"Edit");let m2=NSMenuItem();menu.addItem(m2);m2.submenu=edit
for (name,key) in [("Cut","x"),("Copy","c"),("Paste","v"),("Select All","a")] {edit.addItem(withTitle:name,action:NSSelectorFromString(name=="Select All" ? "selectAll:":name.lowercased()+":"),keyEquivalent:key)}
app.mainMenu=menu
let window=NSWindow(contentRect:NSRect(x:0,y:0,width:1200,height:740),styleMask:[.titled,.resizable,.closable,.miniaturizable],backing:.buffered,defer:false)
window.title="HomeBuster   •   Your Media. Your Store. Your World."
window.isReleasedWhenClosed=false
let view=Tour(frame:window.contentView!.bounds,options:[SCNView.Option.preferredRenderingAPI.rawValue:SCNRenderingAPI.metal.rawValue])
window.contentView=view;window.center();window.makeKeyAndOrderFront(nil);window.makeFirstResponder(view);view.start()
NotificationCenter.default.addObserver(forName:NSWindow.willCloseNotification,object:window,queue:.main){_ in app.terminate(nil)}
app.activate(ignoringOtherApps:true)
#if HB_TEST
if testing {runChecks(view)}
#endif
app.run()
