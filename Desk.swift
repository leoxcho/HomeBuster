import AppKit
import SceneKit
import AVFoundation
import UniformTypeIdentifiers
import ImageIO
import CoreImage

final class Loop {
 let player=AVQueuePlayer()
 let output=AVPlayerItemVideoOutput(pixelBufferAttributes:[kCVPixelBufferPixelFormatTypeKey as String:kCVPixelFormatType_32BGRA])
 weak var attached:AVPlayerItem?
 var last=0.0
 private let surface=VideoSurface()
 var frames:Int {surface.frames}
 var targets=[SCNMaterial]() {didSet {surface.targets=targets;surface.showLast()}}
 func sample(){
  let now=CACurrentMediaTime()
  guard surface.available,now-last>0.039,let item=player.currentItem else{return}
  last=now
  if attached !== item {attached?.remove(output);item.add(output);attached=item}
  let time=item.currentTime()
  guard output.hasNewPixelBuffer(forItemTime:time),let buffer=output.copyPixelBuffer(forItemTime:time,itemTimeForDisplay:nil) else{return}
  let im=CIImage(cvPixelBuffer:buffer)
  let factor=min(1,900/max(im.extent.width,im.extent.height))
  let small=im.transformed(by:CGAffineTransform(scaleX:factor,y:factor))
  surface.send(small)
 }
 let looper:AVPlayerLooper
 init(_ url:URL) {
  player.isMuted=true
  looper=AVPlayerLooper(player:player,templateItem:AVPlayerItem(url:url))
  player.play()
 }
 deinit {player.pause();looper.disableLooping()}
}

final class Desk:NSObject {
 unowned let tour:Tour
 var prefs:UserDefaults {tour.defaults}
 let panel=NSPanel(contentRect:NSRect(x:0,y:0,width:760,height:542),styleMask:[.titled,.closable],backing:.buffered,defer:false)
 let frames=NSPopUpButton(),folders=NSPopUpButton()
 let status=NSTextField(labelWithString:""),assignment=NSTextField(labelWithString:"")
 let sound=NSSlider(),pace=NSSlider()
 let graphicsButton=NSButton(),camera=NSButton(),pause=NSButton()
 var walls:[SCNNode]{tour.store.slots["image"] ?? []}
 var selected:Int? {frames.indexOfSelectedItem>0 ? frames.indexOfSelectedItem-1:nil}
 var loops=[String:Loop](), art=[String:String](),roots=[String:String]()
 var serial=0,dim=false,paused=false
 var lights=[(SCNLight,CGFloat)]()
 init(_ tour:Tour){self.tour=tour;super.init()}
 func restore(){
  tour.store.scene.rootNode.enumerateChildNodes {n,_ in if let l=n.light {self.lights.append((l,l.intensity))}}
  art=prefs.dictionary(forKey:"frames") as? [String:String] ?? [:]
  roots=prefs.dictionary(forKey:"roots") as? [String:String] ?? [:]
  tour.third=prefs.bool(forKey:"third")
  tour.speed=prefs.object(forKey:"pace") as? Double ?? 3
  tour.player.volume=Float(prefs.object(forKey:"volume") as? Double ?? 0.8)
  paused=prefs.bool(forKey:"pausedWalls")
  if prefs.bool(forKey:"dim"){lighting()}
  if prefs.bool(forKey:"low"){graphics()}
  build();render()
 }
 func build(){
  panel.isReleasedWhenClosed=false;panel.title="HomeBuster   /   Front desk"
  panel.appearance=NSAppearance(named:.darkAqua)
  let v=panel.contentView!;v.wantsLayer=true;v.layer?.backgroundColor=NSColor(red:0.02,green:0.064,blue:0.17,alpha:1).cgColor
  func put(_ obj:NSView,_ x:Int,_ y:Int,_ w:Int,_ h:Int=32){obj.frame=NSRect(x:x,y:y,width:w,height:h);v.addSubview(obj)}
  func label(_ s:String,_ x:Int,_ y:Int,_ w:Int,_ size:CGFloat=14){
   let l=NSTextField(labelWithString:s);l.font = .systemFont(ofSize:size,weight:.bold)
   l.textColor=size>=16 ? .systemYellow:.white;put(l,x,y,w,26)
  }
  func button(_ title:String,_ action:Selector,_ x:Int,_ y:Int,_ w:Int,_ b:NSButton=NSButton()){
   b.title=title;b.bezelStyle = .rounded;b.target=self;b.action=action;put(b,x,y,w)
  }
  label("HOMEBUSTER",24,487,270,24);label("FRONT DESK    /    Store settings",425,484,310,17)
  label("01    MEDIA LIBRARY",24,443,310,16)
  button("Import folder…",#selector(add),20,404,156)
  button("Import jukebox…",#selector(clips),177,404,164)
  button("Refresh",#selector(refresh),622,404,116);put(folders,346,404,274)
  for (j,s) in ["Movies","Music","Gallery","Jukebox"].enumerated(){
   let b=NSButton();b.tag=j;button(s,#selector(browse(_:)),20+j*139,368,138,b)
  }
  button("Play queue",#selector(playQueue),579,368,159)
  label("02    WALL POSTERS",24,321,300,16)
  frames.addItem(withTitle:"All frames")
  for i in walls.indices {frames.addItem(withTitle:"Frame "+String(i+1))}
  frames.target=self;frames.action=#selector(info);put(frames,20,283,151)
  button("Choose photos or videos…",#selector(pick),171,283,226)
  button("Reset",#selector(reset),398,283,92)
  button("Pause videos",#selector(freeze),491,283,125,pause)
  button("View",#selector(view),619,283,119)
  put(assignment,25,255,705,22);assignment.lineBreakMode = .byTruncatingMiddle
  label("03    ROOM & PLAYBACK",24,209,390,16)
  label("Volume",25,169,86);label("Walk speed",390,169,120)
  for (j,s) in [sound,pace].enumerated(){s.minValue=j==0 ? 0:1;s.maxValue=j==0 ? 1:6;s.target=self;s.action=#selector(sliders);put(s,115+390*j,169,222,28)}
  button("Lighting",#selector(lighting),20,126,127)
  button("Quality",#selector(graphics),150,126,170,graphicsButton)
  button("Camera",#selector(cameraMode),323,126,150,camera)
  button("Wardrobe",#selector(outfits),476,126,133)
  button("Friends",#selector(social),612,126,126)
  button("Controls",#selector(help),20,74,126)
  button("Visit other floor",#selector(floor),150,74,170)
  button("Next track",#selector(next),323,74,150)
  button("Play / Pause",#selector(toggle),476,74,133)
  button("Done",#selector(close),612,74,126)
  button("UI mode",#selector(mode),565,20,174,modeButton)
  put(status,25,22,534,28);status.textColor = .systemYellow;status.lineBreakMode = .byTruncatingMiddle
 }
 let modeButton=NSButton()
 @objc func mode(){
  if StoreUI.shared.detached {
   panel.orderOut(nil);StoreUI.shared.detached=false;open(selected)
  } else {modeButton.title="Use in-store UI";StoreUI.shared.popOut()}
 }
 func open(_ index:Int?=nil){
  modeButton.title=StoreUI.shared.detached ? "Use in-store UI":"Separate windows"
  frames.selectItem(at:(index ?? -1)+1);folders.removeAllItems()
  folders.addItems(withTitles:roots.keys.sorted())
  sound.doubleValue=Double(tour.player.volume);pace.doubleValue=tour.speed
  status.stringValue="\(tour.lib.items.count) indexed    •    \(tour.queue.count) queued    •    Originals stay on your drives"
  info();panel.center();panel.presentInStore()
 }
 @objc func info(){
  let value=selected.flatMap{art[String($0)]}
  assignment.stringValue=selected==nil ? "Choose multiple files to repeat them across the walls. Video loops are muted." : (value ?? "HomeBuster house art")
  graphicsButton.title=tour.quality ? "Quality mode":"Performance mode"
  camera.title=tour.third ? "Third person":"First person"
  pause.title=paused ? "Resume videos":"Pause videos"
 }
 @objc func close(){panel.dismissStore();tour.window?.makeKeyAndOrderFront(nil);tour.window?.makeFirstResponder(tour)}
 @objc func browse(_ b:NSButton){close();tour.browse(["movie","music","image","clip"][b.tag])}
 @objc func playQueue(){close();tour.next()}
 @objc func next(){close();tour.skip()}
 @objc func toggle(){tour.toggle()}
 @objc func floor(){close();tour.level(!tour.upstairs)}
 @objc func help(){close();tour.help()}
 @objc func outfits(){close();tour.friends.wardrobe()}
 @objc func social(){close();tour.friends.show()}
 @objc func sliders(){tour.player.volume=sound.floatValue;tour.speed=pace.doubleValue;prefs.set(sound.doubleValue,forKey:"volume");prefs.set(tour.speed,forKey:"pace")}
 @objc func cameraMode(){tour.third.toggle();prefs.set(tour.third,forKey:"third");info()}
 @objc func lighting(){dim.toggle();prefs.set(dim,forKey:"dim");for (l,v) in lights {l.intensity=v*(dim ? 0.42:1)}}
 @objc func graphics(){
  tour.quality.toggle();prefs.set(!tour.quality,forKey:"low")
  tour.eye.camera?.screenSpaceAmbientOcclusionIntensity=tour.quality ? 1.45:0
  tour.antialiasingMode=tour.quality ? .multisampling4X:.none;tour.showsStatistics = !tour.quality;info()
 }
 @objc func add(){choose(false)}
 @objc func clips(){choose(true)}
 func choose(_ clip:Bool){
  let p=NSOpenPanel();p.canChooseDirectories=true;p.canChooseFiles=false
  p.message=clip ? "Index videos in this folder as jukebox clips":"Index movies, music and images"
  if p.runModal() == .OK,let u=p.url {scan(u,clip)}
 }
 @objc func refresh(){if let path=folders.titleOfSelectedItem {scan(URL(fileURLWithPath:path),roots[path]=="clip")}}
 func scan(_ u:URL,_ clip:Bool){
  status.stringValue="Indexing "+u.lastPathComponent
  roots[u.path]=clip ? "clip":"auto";prefs.set(roots,forKey:"roots")
  folders.removeAllItems();folders.addItems(withTitles:roots.keys.sorted());folders.selectItem(withTitle:u.path)
  tour.lib.scan(u,kind:clip ? "clip":nil){
   self.tour.custom=[:];self.tour.populate()
   self.status.stringValue=self.tour.lib.error ?? "\(self.tour.lib.items.count) items indexed"
   self.tour.note(self.status.stringValue)
  }
 }
 @objc func pick(){
  let p=NSOpenPanel();p.allowedContentTypes=[.image,.movie,.video];p.allowsMultipleSelection=selected==nil
  if p.runModal() == .OK {assign(p.urls,selected)}
 }
 @objc func reset(){assign([],selected)}
 func assign(_ files:[URL],_ index:Int?){
  for j in walls.indices where index==nil || j==index {art[String(j)]=files.isEmpty ? nil:files[j%files.count].path}
  prefs.set(art,forKey:"frames");render();info()
 }
 @objc func freeze(){paused.toggle();prefs.set(paused,forKey:"pausedWalls");for l in loops.values {if paused {l.player.pause()} else {l.player.play()}};info()}
 func movie(_ path:String)->Bool {UTType(filenameExtension:URL(fileURLWithPath:path).pathExtension)?.conforms(to:.movie)==true}
 @objc func view(){
  guard let path=selected.flatMap({art[String($0)]}) else {status.stringValue="Select a single frame with a custom photo or video.";return}
  let url=URL(fileURLWithPath:path);close()
  tour.begin([Item(url:url,kind:movie(path) ? "movie":"image",title:url.lastPathComponent,artist:"",genre:"")]);tour.expand()
 }
 func render(){
  serial+=1
  loops=loops.filter{art.values.contains($0.key)}
  var groups=[String:[SCNNode]]()
  let house=tour.ticket("YOUR MEDIA.\nYOUR STORE.\nYOUR WORLD.")
  for (i,n) in walls.enumerated(){
   n.geometry?.firstMaterial?.diffuse.contents=house
   n.geometry?.firstMaterial?.diffuse.contentsTransform=SCNMatrix4Identity
   if let path=art[String(i)] {groups[path,default:[]].append(n)}
  }
  for (path,nodes) in groups {
   guard FileManager.default.isReadableFile(atPath:path) else {status.stringValue="Unavailable poster • "+path;continue}
   let url=URL(fileURLWithPath:path)
   if movie(path){
    let l=loops[path] ?? Loop(url);loops[path]=l
    if paused {l.player.pause()}
    l.targets=nodes.compactMap{$0.geometry?.firstMaterial}
    for n in nodes {
     guard let g=n.geometry as? SCNPlane, let m=g.firstMaterial else{continue}
     m.lightingModel = .constant
     if let track=l.player.currentItem?.asset.tracks(withMediaType:.video).first {
      let size=track.naturalSize
      let ratio=max(0.01,size.width/max(1,size.height))/(g.width/g.height)
      let sx=min(1,1/ratio),sy=min(1,ratio)
      var matrix=SCNMatrix4MakeScale(sx,sy,1)
      matrix.m41=(1-sx)/2;matrix.m42=(1-sy)/2
      m.diffuse.contentsTransform=matrix
     }
    }
   } else {
    DispatchQueue.global(qos:.utility).async {[serial] in
     guard let src=CGImageSourceCreateWithURL(url as CFURL,nil),let cg=CGImageSourceCreateThumbnailAtIndex(src,0,[kCGImageSourceCreateThumbnailFromImageAlways:true,kCGImageSourceCreateThumbnailWithTransform:true,kCGImageSourceThumbnailMaxPixelSize:1536] as CFDictionary) else{return}
     DispatchQueue.main.async {
      if serial != self.serial {return}
      let image=NSImage(cgImage:cg,size:.zero)
      for n in nodes {n.geometry?.firstMaterial?.diffuse.contents=image}
     }
    }
   }
  }
 }
}
