import AppKit
import SceneKit
import AVFoundation
func runChecks(_ v:Tour){
 let dir=URL(fileURLWithPath:"../work",isDirectory:true)
 try! FileManager.default.createDirectory(at:dir,withIntermediateDirectories:true)
 func shot(_ name:String){
  v.step();SCNTransaction.flush();RunLoop.main.run(until:Date(timeIntervalSinceNow:0.1))
  let bitmap=NSBitmapImageRep(data:v.snapshot().tiffRepresentation!)!
  try! bitmap.representation(using:.png,properties:[:])!.write(to:dir.appendingPathComponent(name+".png"))
 }
 func panelShot(_ root:NSView,_ name:String){
  root.layoutSubtreeIfNeeded()
  if let rep=root.bitmapImageRepForCachingDisplay(in:root.bounds){
   root.cacheDisplay(in:root.bounds,to:rep)
   try! rep.representation(using:.png,properties:[:])!.write(to:dir.appendingPathComponent(name+".png"))
  }
 }
 let dataset=dir.appendingPathComponent("tv-fixtures")
 if FileManager.default.fileExists(atPath:dataset.path) {
  v.lib.scan(dataset.appendingPathComponent("other"),kind:nil){
   v.lib.scan(dataset.appendingPathComponent("clips"),kind:"clip"){checks()}
  }
 } else {checks()}
 func checks(){
 DispatchQueue.main.asyncAfter(deadline:.now()+1){
  precondition(v.walk.free(v.pos))
  let route=v.walk.route(v.pos,CGPoint(x:0,y:-4.25))
  precondition(!route.isEmpty && route.allSatisfy(v.walk.free))
  print("Route",route.count,v.device?.name ?? "No GPU",v.desk.walls.count,"frames")
  v.third=false;shot("Interior")
  v.pos=CGPoint(x:-4,y:10);v.yaw=0.18;shot("Checkout");v.yaw=0
  func click(_ x:CGFloat,_ y:CGFloat,_ z:CGFloat){
   SCNTransaction.flush();RunLoop.main.run(until:Date(timeIntervalSinceNow:0.15))
   let p=v.projectPoint(SCNVector3(x,y,z));print("Target",p,v.hitTest(CGPoint(x:p.x,y:p.y),options:nil).first?.node.name ?? "slot");v.interact(CGPoint(x:p.x,y:p.y))
  }
  click(-5.85,1.58,6.366)
  print("Checkout hit",v.desk.panel.presented)
  precondition(v.desk.panel.presented);v.desk.open();panelShot(v.desk.panel.storeContent!,"Settings");v.desk.close()
  v.desk.open();precondition(StoreUI.shared.content?.window === v.window)
  StoreUI.shared.popOut();precondition(v.desk.panel.isVisible);v.desk.close();StoreUI.shared.detached=false
  print("Embedded and detached controls passed")
  v.pos=CGPoint(x:0,y:-2.3);v.step();click(0,0.94,-5.95)
  print("Couch hit",v.seated)
  precondition(v.seated);v.sit(true);v.third=true;shot("Lounge");v.sit(false)
  v.third=false;v.pos=CGPoint(x:8,y:10.5);v.pitch = -0.24;v.step()
  click(8,0.94,6.48);print("Stair hit",v.climb != nil)
  precondition(v.climb != nil);v.climb=CACurrentMediaTime()-2.6;v.step();precondition(v.upstairs)
  v.third=true;v.level(true);precondition(v.walk.free(v.pos));shot("Upstairs")
  v.third=false;v.pos=CGPoint(x:0,y:0);v.yaw=0;v.step()
  click(0,6.45,-2.82)
  print("Wardrobe hit",StoreUI.shared.source?.title.contains("Fitting room")==true)
  precondition(StoreUI.shared.source?.title.contains("Fitting room")==true)
  StoreUI.shared.dismiss()
  for w in NSApp.windows where w != v.window && w.isVisible && w.title.contains("HomeBuster"){w.orderOut(nil)}
  v.level(false);precondition(v.walk.free(v.pos));v.third=false
  v.pos=CGPoint(x:8,y:-6);v.yaw = -.pi/2;shot("Jukebox")
  click(10.86,1.68,-6)
  print("Jukebox hit",v.category=="clip")
  precondition(v.category=="clip");v.covers.dismiss()
  let file=dir.appendingPathComponent("test.mp4")
  for k in ["music","clip","image","movie"] { v.browse(k);v.covers.dismiss() }
  guard FileManager.default.fileExists(atPath:file.path) else {print("Scene tests passed. No video fixture.");exit(0)}
  v.desk.assign([file],nil)
  precondition(v.desk.art.count==v.desk.walls.count && v.desk.loops.count==1)
  v.desk.assign([dir.appendingPathComponent("Interior.png")],0)
  precondition(v.desk.art["0"] != v.desk.art["1"])
  v.desk.freeze();v.desk.freeze()
  Task { @MainActor in
  let fixtures=dir.appendingPathComponent("tv-fixtures")
  if FileManager.default.fileExists(atPath:fixtures.path){
   precondition(v.lib.items.count>=4)
   v.populate()
   let sample=v.lib.items.first{$0.kind=="clip"}!
   let second=Item(url:dir.appendingPathComponent("second.mp4"),kind:"clip",title:"ZZ Second",artist:"",genre:"")
   v.covers.show("clip",items:[sample,second],selected:sample,library:v.lib)
   let wheel=CGEvent(scrollWheelEvent2Source:nil,units:.line,wheelCount:2,wheel1:0,wheel2:-3,wheel3:0)!
   let event=NSEvent(cgEvent:wheel)!
   precondition(v.covers.handleEmbedded(event) && v.covers.current?.title==second.title)
   v.covers.dismiss();print("Horizontal cover scroll passed")
   for rear in [false,true] {
    v.third=false;v.sit(rear)
    if !rear {v.pos=CGPoint(x:0,y:5);v.yaw=0;v.pitch=0.1}
    v.step()
    for index in [0,3,2,1] {
     click(0,2.09,rear ? -0.121:0.121)
     precondition(v.television.panel.presented)
     if !rear && index==0 {panelShot(v.television.panel.storeContent!,"TVMenu")}
     v.television.buttons[index].performClick(nil)
     let kind=v.television.kinds[index]
     precondition(v.category==kind)
     try? await Task.sleep(nanoseconds:550000000)
     precondition(StoreUI.shared.source is ShelfPanel && StoreUI.shared.content?.window===v.window)
     if index==1 && !rear {panelShot(StoreUI.shared.bezel,"Browser")}
     let enter=NSEvent.keyEvent(with:.keyDown,location:.zero,modifierFlags:[],timestamp:0,windowNumber:v.window!.windowNumber,context:nil,characters:"\r",charactersIgnoringModifiers:"\r",isARepeat:false,keyCode:36)!
     NSApp.sendEvent(enter)
     precondition(StoreUI.shared.source==nil)
     try? await Task.sleep(nanoseconds:850000000)
     print("TV selection",rear ? "rear":"front",kind,v.current?.title ?? "none")
     precondition(v.current?.kind==kind && !v.full)
     if kind=="movie" || kind=="clip" || kind=="music" {precondition(v.player.currentTime().seconds>0)}
     if kind=="clip" {shot(rear ? "RearVideo":"FrontVideo")}
     if kind=="image" && !rear {shot("TVImage")}
    }
   }
  } else {
   v.sit(true);v.third=false
   v.play(Item(url:file,kind:"clip",title:"Test",artist:"",genre:""),broadcast:false)
  }
  let second=dir.appendingPathComponent("second.mp4")
  if FileManager.default.fileExists(atPath:second.path){
   let first=v.current!
   let next=Item(url:second,kind:"clip",title:"Second",artist:"",genre:"")
   v.custom["clip"]=[first,next]
   v.queue=[]
   for round in 1...3 {
    if round==1 {
     v.television.show()
     let button=v.television.panel.storeContent!.subviews.compactMap{$0 as? NSButton}.first{$0.title=="Next"}!
     button.performClick(nil)
    } else {if round==2 {v.queue=[first,next]};v.skip()}
    try? await Task.sleep(nanoseconds:850000000)
    let startFrames=v.feed.frames
    let expected=round==2 ? first.url:second
    precondition(v.player.currentItem != nil && v.current?.url==expected && startFrames>1)
    shot("Next"+String(round))
    try? await Task.sleep(nanoseconds:550000000)
    print("Transition",round,v.current!.title,"frames",startFrames,v.feed.frames,"time",v.player.currentTime().seconds)
    precondition(v.feed.frames>startFrames+1 && v.player.currentTime().seconds>1)
    if round==3 {shot("NextMoving")}
   }
  }
  v.meter.reset()
  let start=CACurrentMediaTime(),initial=v.meter.count()
  DispatchQueue.main.asyncAfter(deadline:.now()+3){
   let poster=v.desk.loops.values.first!.player.currentTime().seconds
   v.meter.report()
   print("Player",v.player.currentTime().seconds,"Poster",poster,"render Hz",Double(v.meter.count()-initial)/(CACurrentMediaTime()-start))
   precondition(v.player.currentTime().seconds>0 && poster>0)
   precondition(v.desk.loops.values.first!.frames>1);print("wall frames",v.desk.loops.values.first!.frames);shot("Playback")
   v.seated=false;v.pos=CGPoint(x:8,y:-6);v.yaw = -.pi/2;v.pitch=0;shot("JukeboxPlaying")
   v.pos=CGPoint(x:-9,y:-6);v.yaw = .pi/2;v.pitch=0;v.seated=false;v.third=false;shot("Poster")
   click(-11.83,1.8,-6)
   print("Poster hit",v.desk.panel.presented,v.desk.selected ?? -1)
   precondition(v.desk.selected==1);v.desk.close()
   v.desk.assign([],nil);precondition(v.desk.loops.isEmpty)
   v.exterior=true;shot("Storefront")
   v.exterior=false;v.pos=CGPoint(x:0,y:10);v.yaw=0;v.pitch=0
   v.meter.reset();v.keys=[13,123]
   DispatchQueue.main.asyncAfter(deadline:.now()+4){
   print("Walking + turning",v.pos,v.yaw);v.meter.report()
   precondition(abs(v.yaw)>1)
   v.keys=[]
   v.friends.show();precondition(StoreUI.shared.content?.window===v.window);StoreUI.shared.dismiss()
   v.help();precondition(StoreUI.shared.content?.window===v.window);StoreUI.shared.dismiss()
   print("Smoke passed");exit(0)
   }
  }
 }
}
}
}
