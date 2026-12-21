import AVFoundation
import SceneKit
import CoreImage
import Metal

// One frame in flight per stream. Drop late samples instead of queuing work
// behind a busy GPU. Each stream owns its textures so replacement and looping
// can discard old completions without touching the active material.
final class VideoSurface {
    private static let gpu=MTLCreateSystemDefaultDevice()
    private static let queue=gpu?.makeCommandQueue()
    private static let context:CIContext = {
        if let device=gpu {return CIContext(mtlDevice:device,options:[.cacheIntermediates:false])}
        return CIContext(options:[.cacheIntermediates:false])
    }()
    private static let space=CGColorSpace(name:CGColorSpace.sRGB)!
    private static let worker=DispatchQueue(label:"HomeBuster.video",qos:.userInteractive)
    private var ring=[MTLTexture]()
    private var slot=0
    private var busy=false
    private var last:Any?
    private(set) var frames=0
    var targets=[SCNMaterial]()
    var available:Bool {!busy}

    func showLast(){
        guard let last else{return}
        SCNTransaction.begin();SCNTransaction.animationDuration=0
        for m in targets {m.diffuse.contents=last}
        SCNTransaction.commit()
    }
    func send(_ image:CIImage){
        guard !busy else{return}
        busy=true
        Self.worker.async { [weak self] in
            guard let self else{return}
            autoreleasepool {
                let w=Int(image.extent.width.rounded()), h=Int(image.extent.height.rounded())
                guard w>0 && h>0 else{self.complete(nil);return}
                let bounds=CGRect(x:0,y:0,width:w,height:h)
                if let gpu=Self.gpu,let buffer=Self.queue?.makeCommandBuffer(){
                    if self.ring.first?.width != w || self.ring.first?.height != h {
                        self.ring.removeAll()
                        let d=MTLTextureDescriptor.texture2DDescriptor(pixelFormat:.bgra8Unorm_srgb,width:w,height:h,mipmapped:false)
                        d.storageMode = .private
                        d.usage=[.shaderRead,.shaderWrite,.renderTarget]
                        for _ in 0..<3 {if let tex=gpu.makeTexture(descriptor:d){self.ring.append(tex)}}
                    }
                    if self.ring.count==3{
                        self.slot=(self.slot+1)%3
                        let target=self.ring[self.slot]
                        let flipped=image.transformed(by:CGAffineTransform(a:1,b:0,c:0,d:-1,tx:0,ty:CGFloat(h)))
                        Self.context.render(flipped,to:target,commandBuffer:buffer,bounds:bounds,colorSpace:Self.space)
                        buffer.addCompletedHandler { [weak self] cmd in
                            guard let self else{return}
                            if cmd.status == .completed {self.complete(target)}
                            else { Self.worker.async {self.complete(Self.context.createCGImage(image,from:bounds))} }
                        }
                        buffer.commit()
                        return
                    }
                }
                self.complete(Self.context.createCGImage(image,from:bounds))
            }
        }
    }
    private func complete(_ frame:Any?){
        DispatchQueue.main.async { [weak self] in
            guard let self else{return}
            self.busy=false
            guard let frame else{return}
            self.last=frame;self.showLast();self.frames+=1
        }
    }
}

// One output per player item. The audio clock drives every in-store display.
final class ScreenFeed {
    private weak var item:AVPlayerItem?
    private var output:AVPlayerItemVideoOutput?
    private var transform=CGAffineTransform.identity
    private var surface=VideoSurface()
    var frames:Int {surface.frames}
    func detach(){
        if let item,let output {item.remove(output)}
        output=nil;item=nil;surface=VideoSurface()
    }
    func attach(_ new:AVPlayerItem){
        detach()
        let sink=AVPlayerItemVideoOutput(pixelBufferAttributes:[kCVPixelBufferPixelFormatTypeKey as String:kCVPixelFormatType_32BGRA])
        new.add(sink);item=new;output=sink
        transform=new.asset.tracks(withMediaType:.video).first?.preferredTransform ?? .identity
        sink.requestNotificationOfMediaDataChange(withAdvanceInterval:0.03)
    }
    func draw(_ player:AVPlayer,_ material:SCNMaterial){
        guard surface.available,let item,player.currentItem===item,let output else{return}
        let time=item.currentTime()
        guard output.hasNewPixelBuffer(forItemTime:time),
              let buffer=output.copyPixelBuffer(forItemTime:time,itemTimeForDisplay:nil) else{return}
        let raw=CIImage(cvPixelBuffer:buffer).transformed(by:transform)
        let size=raw.extent
        let width=min(1920,max(640,size.width)),height=width*9/16
        let scale=min(width/size.width,height/size.height)
        let canvas=CGRect(x:0,y:0,width:width,height:height)
        let fitted=raw.transformed(by:CGAffineTransform(a:scale,b:0,c:0,d:scale,tx:canvas.midX-size.midX*scale,ty:canvas.midY-size.midY*scale))
        let image=fitted.composited(over:CIImage(color:.black).cropped(to:canvas))
        surface.targets=[material]
        surface.send(image)
    }
}
