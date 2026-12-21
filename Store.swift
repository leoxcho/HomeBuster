import AppKit
import SceneKit

final class Store {
    var platter:SCNNode?
    let scene = SCNScene()
    let seat = CGPoint(x:0,y:-5.4), landing = CGPoint(x:8,y:0.6), downstairs = CGPoint(x:8,y:8.5)
    var upperObstacles = [CGRect]()
    var obstacles = [CGRect]()
    var slots = [String:[SCNNode]]()
    var screens = [SCNNode]()
    private let blue = 0x103bb1, navy = 0x071847, gold = 0xffba19, black = 0x151629, wood = 0x793f22
    private var surfaces = [Int:SCNMaterial]()
    private var graphics = [String:NSImage]()
    private var groups = [String:SCNNode]()
    private func color(_ v:Int) -> NSColor {
        NSColor(srgbRed: CGFloat(v >> 16 & 255)/255, green: CGFloat(v >> 8 & 255)/255, blue: CGFloat(v & 255)/255, alpha:1)
    }
    private func paint(_ w:Int,_ h:Int,_ block:(CGFloat,CGFloat)->Void) -> NSImage {
        let image = NSImage(size:NSSize(width:w,height:h))
        image.lockFocus()
        block(CGFloat(w),CGFloat(h))
        image.unlockFocus()
        return image
    }
    private func rect(_ c:Int,_ x:CGFloat,_ y:CGFloat,_ w:CGFloat,_ h:CGFloat) {
        color(c).setFill()
        NSRect(x:x,y:y,width:w,height:h).fill()
    }
    private func title(_ s:String,_ width:CGFloat,_ center:CGFloat,_ size:CGFloat,_ c:Int) {
        let font = NSFont(name:"HelveticaNeue-CondensedBlack", size:size) ?? NSFont.boldSystemFont(ofSize:size)
        let a = NSAttributedString(string:s,attributes:[.font:font,.foregroundColor:color(c)])
        let b = a.size()
        a.draw(at:NSPoint(x:(width-b.width)/2,y:center-b.height/2))
    }
    private func poster(_ i:Int)->NSImage {
        let key = "art\(i)"
        if let image = graphics[key] { return image }
        let image = paint(320,460) { w,h in
            let sky = [0x472589,0x004377,0xb12354,0x14152e,0x004743,0x391b33,0x1f3180,0x722a84]
            let glow = [0xff7e67,0x70e4ff,0xffbd5c,0x7169ed,0xc7fe71,0xff4227,0xff4cb0,0xffcc85]
            let a = i%8, b = (i+i/8)%8
            NSGradient(starting:color(glow[a]),ending:color(sky[b]))!.draw(in:NSRect(x:0,y:0,width:w,height:h),angle:90)
            color(0xffebac).setFill()
            NSBezierPath(ovalIn:NSRect(x:CGFloat(i*73%164)+12,y:200,width:120,height:120)).fill()
            for j in 0..<28 {
                let x = CGFloat(j*12)
                let y = CGFloat((j*47+13*i*j)%138+117)
                if i%2 == 0 {
                    rect(0x101330,x,0,12,y)
                    for k in stride(from:100,to:Int(y)-4,by:14) where (k+j)%3 != 0 {rect(glow[a],x+3,CGFloat(k),4,6)}
                } else {
                    let path = NSBezierPath()
                    path.move(to:NSPoint(x:x-90,y:0))
                    path.line(to:NSPoint(x:x,y:y))
                    path.line(to:NSPoint(x:x+115,y:0))
                    color(j%3 == 0 ? 0x101330 : sky[b]).setFill()
                    path.fill()
                }
            }
            rect(0x0c1026,0,0,w,94)
            title(["ORBIT","AFTERGLOW","SUNDOWN","STATIC","VERTIGO","MIDNIGHT","ECHOES","CASCADE","ECLIPSE","NOVA","UPTOWN","MIRAGE"][i%12],w, 50,48,0xffffff)
            title("S P E C I A L    E D I T I O N",w,430,14,0xffffff)
        }
        graphics[key] = image
        return image
    }
    private func material(_ c:Int)->SCNMaterial {
        if let m = surfaces[c] {return m}
        let m = SCNMaterial()
        m.diffuse.contents = color(c)
        if c == wood || c == blue || c == navy {
            let texture = paint(256,256) { w,h in
                rect(c,0,0,w,h)
                var seed:UInt32=374
                for i in 0..<3700 {
                    seed=seed &* 1664525 &+ 1013904223
                    NSColor(white:i%2==0 ? 1:0,alpha:c==wood ? 0.048:0.023).setFill()
                    NSRect(x:CGFloat(seed&255),y:CGFloat(seed>>16&255),width:c==wood ? CGFloat(seed%120):2,height:1).fill()
                }
            }
            m.diffuse.contents=texture
        }
        if c == gold || c == 0x8290a8 {
            m.shininess=0.83
            let stops = c==gold ? [0xa95107,0xf6ad16,0xffdf62,0xffb300,0xffcd43,0xffefae,0xdb8210] : [0x22213b,0xaab9dc,0x454768,0x17142f,0xb0c4eb,0xf8f9ff,0x697699]
            m.diffuse.contents=paint(64,128){ w,h in
                NSGradient(colors:stops.map(self.color))!.draw(in:NSRect(x:0,y:0,width:w,height:h),angle:90)
            }
            m.specular.contents=NSColor.white
        }
        if c==0xffc050 || c==0xff80ed {m.emission.contents=color(c);m.emission.intensity=1.7}
        if c==0xffefca {m.emission.intensity=1.55}
        if c == 0xffefca || c == 0xff369d || c == 0xff8920 { m.emission.contents = color(c) }
        if c == gold || c == blue {m.specular.contents = NSColor(white:0.3,alpha:1)}
        surfaces[c] = m
        return m
    }
    @discardableResult private func add(_ g:SCNGeometry,_ x:CGFloat,_ y:CGFloat,_ z:CGFloat,_ name:String="")->SCNNode {
        let n = SCNNode(geometry:g)
        n.position = SCNVector3(x,y,z)
        if name == "*" { scene.rootNode.addChildNode(n) }
        else {
            if groups[name] == nil {groups[name] = SCNNode()}
            groups[name]!.addChildNode(n)
        }
        return n
    }
    @discardableResult private func box(_ x:CGFloat,_ y:CGFloat,_ z:CGFloat,_ w:CGFloat,_ h:CGFloat,_ d:CGFloat,_ c:Int,_ name:String="",_ r:CGFloat=0)->SCNNode {
        let g = SCNBox(width:w,height:h,length:d,chamferRadius:r)
        g.chamferSegmentCount = 2
        g.materials = [material(c)]
        return add(g,x,y,z,name)
    }
    @discardableResult private func disk(_ x:CGFloat,_ y:CGFloat,_ z:CGFloat,_ r:CGFloat,_ h:CGFloat,_ c:Int,_ name:String="")->SCNNode {
        let g = SCNCylinder(radius:r,height:h)
        g.materials = [material(c)]
        return add(g,x,y,z,name)
    }
    private func face(_ x:CGFloat,_ y:CGFloat,_ z:CGFloat,_ w:CGFloat,_ h:CGFloat,_ image:NSImage,_ name:String,_ angle:CGFloat=0)->SCNNode {
        let g = SCNPlane(width:w,height:h)
        let m = SCNMaterial()
        m.diffuse.contents = image
        m.emission.contents = NSColor(white:0.045,alpha:1)
        g.materials = [m]
        let n = add(g,x,y,z,name)
        n.eulerAngles.y = angle
        return n
    }
    private func sign(_ text:String,_ x:CGFloat,_ y:CGFloat,_ z:CGFloat,_ w:CGFloat,_ angle:CGFloat=0,_ name:String="") {
        let brand = text == "HOMEBUSTER"
        let image = paint(960,212) { w,h in
            let border = text=="MUSIC VIDEOS" ? [0xa11cc9,0xffb6f0,0xff3fc1] : [0xd68904,0xffefae,0xffba06]
            let bounds=NSRect(x:0,y:0,width:w,height:h)
            NSGradient(colors:border.map(self.color))!.draw(in:bounds,angle:90)
            let fill=brand ? [0x001350,0x0636bb,0x0659fb,0x0925a0] : [0x070c32,0x102463,0x1a3182,0x070923]
            NSGradient(colors:fill.map(self.color))!.draw(in:bounds.insetBy(dx:7,dy:7),angle:101)
            if brand {
                color(0xffcc22).setStroke()
                let path=NSBezierPath(rect:bounds.insetBy(dx:39,dy:19));path.lineWidth=4;path.stroke()
                for x:CGFloat in [0,w] {
                    color(gold).setFill()
                    NSBezierPath(ovalIn:NSRect(x:x-37,y:h/2-37,width:74,height:74)).fill()
                    color(navy).setFill()
                    NSBezierPath(ovalIn:NSRect(x:x-29,y:h/2-29,width:58,height:58)).fill()
                }
                title("Your Media. Your Store. Your World.",w,49,32,0xffffff)
            }
            let icons=["MOVIES":"film","MUSIC":"music.note","GALLERY":"photo","MUSIC VIDEOS":"play.rectangle","SOCIAL LOUNGE":"person.2.fill","ALBUMS":"opticaldisc","VINYL":"record.circle"]
            var shift:CGFloat=0
            if let name=icons[text],let symbol=NSImage(systemSymbolName:name,accessibilityDescription:nil) {
                let cfg=NSImage.SymbolConfiguration(paletteColors:[.white])
                let icon=symbol.withSymbolConfiguration(cfg) ?? symbol
                icon.draw(in:NSRect(x:56,y:48,width:116,height:116))
                shift=136
            }
            let size:CGFloat = brand ? 127:min(146,(shift>0 ? 1170:1470)/CGFloat(text.count))
            let mid:CGFloat = brand ? 125:106
            title(text,w+shift,mid-5,size,0x04072b)
            title(text,w+shift,mid,size,brand ? 0xffcf18:0xffffff)
        }
        let n = face(x,y,z,w,w*0.221,image,name.isEmpty ? (text=="MOVIES" ? "movie":text=="MUSIC" ? "music":text=="GALLERY" ? "image":"import"):name,angle)
        n.geometry?.firstMaterial?.lightingModel = .constant
        if brand && y>2 { n.eulerAngles.z = 0.135 }
        if y>2.8 && angle==0 && name != "jukebox" && abs(z)<10 {
            let frame=box(x,y,z-0.075,w+0.049,w*0.221+0.044,0.135,0x8290a8,name.isEmpty ? "decor":name,0.02)
            frame.eulerAngles.z=n.eulerAngles.z
        }
    }
    private func block(_ x:CGFloat,_ z:CGFloat,_ w:CGFloat,_ d:CGFloat) {
        obstacles.append(CGRect(x:x-w/2,y:z-d/2,width:w,height:d))
    }
    private func paintBand(_ format:String)->NSImage {
        if let cached=graphics[format] {return cached}
        let img=paint(320,40){w,h in
            NSGradient(colors:[color(0x07195b),color(blue),color(0x2a6eff)])!.draw(in:NSRect(x:0,y:0,width:w,height:h),angle:75)
            rect(gold,0,0,w,2)
            title("HOMEBUSTER  •  "+format,w,20,26,gold)
        }
        graphics[format]=img
        return img
    }
    private func shelf(_ x:CGFloat,_ z:CGFloat,_ kind:String,_ label:String,_ offset:Int) {
        let cd = kind == "music"
        let c = cd ? wood : navy
        block(x,z,3.5,0.84)
        box(x,0.09,z,3.53,0.18,0.89,black,kind,0.025)
        for side:CGFloat in [-1,1] {
            box(x+side*1.7,0.96,z+0.423,0.028,1.76,0.013,0x8290a8,kind)
            box(x+side*1.7,0.96,z-0.424,0.036,1.76,0.013,gold,kind)
        }
        box(x,0.91,z,3.46,1.82,0.46,c,kind)
        for dx:CGFloat in [-1.7,1.7] {box(x+dx,0.93,z,0.1,1.86,0.84,c,kind)}
        for j in 0..<4 {
            let y = CGFloat(j)*0.4+0.22
            box(x,y,z,3.4,0.06,0.84,black,kind)
            box(x,y+0.01,z+0.424,3.4,0.018,0.009,gold,kind)
            box(x,y+0.042,z+0.4,3.34,0.009,0.022,0xffc050,kind)
            box(x,y+0.01,z-0.422,3.42,0.025,0.021,gold,kind)
            for i in 0..<10 {
                let xx = x+CGFloat(i)*0.33-1.485
                let w:CGFloat = cd ? 0.306 : 0.26
                let h:CGFloat = cd ? 0.307 : 0.354
                box(xx,y+0.21,z+0.303,w+0.018,h+0.014,0.075,cd ? black : blue,kind)
                let n = face(xx,y+0.21,z+0.342,w,h,poster((i+j*13+offset)%24),"*")
                n.geometry?.firstMaterial?.diffuse.mipFilter = .linear
                box(xx-w/2-0.002,y+0.21,z+0.342,0.009,h,0.008,0x8290a8,kind)
                slots[kind,default:[]].append(n)
                let band=paintBand(cd ? (label=="VINYL" ? "VINYL":"CD") : (label=="VHS" ? "VHS":label=="BLU-RAY" ? label:"DVD"))
                _ = face(xx,y+0.21+h/2-0.017,z+0.344,w,0.034,band,kind)
            }
        }
        box(x,1.881,z+0.43,3.5,0.025,0.017,0xffc050,kind)
        box(x,1.85,z,3.51,0.08,0.85,c,kind)
        box(x,2.09,z,2.13,0.48,0.08,black,kind)
        sign(label,x,2.09,z+0.043,2.13,0,kind)
    }
    private func television(_ x:CGFloat,_ y:CGFloat,_ z:CGFloat,_ w:CGFloat,_ name:String) {
        box(x,y,z,w+0.14,w*0.5625+0.14,0.2,black,name,0.05)
        let n = face(x,y,z+0.101,w,w*0.5625,poster(6),"*")
        n.name = name
        screens.append(n)
    }
    private func room() {
        let floor = box(0,-0.06,0,24,0.12,24,blue,"*")
        floor.name = "floor"
        let carpet = paint(256,256) { _,_ in
            rect(0x1e2452,0,0,256,256)
            var seed:UInt32 = 19
            for j in 0..<16000 {
                seed = seed &* 1664525 &+ 1013904223
                rect([0x444982,0x151947,0x333c73,0x252969][j%4],CGFloat(seed>>24),CGFloat(seed>>16 & 255),2,2)
            }
        }
        let m = SCNMaterial()
        m.diffuse.mipFilter = .linear
        m.diffuse.maxAnisotropy=4
        m.diffuse.contents = carpet
        m.specular.contents=NSColor(white:0.15,alpha:1)
        m.shininess=0.16
        m.diffuse.wrapS = .repeat
        m.diffuse.wrapT = .repeat
        m.diffuse.contentsTransform = SCNMatrix4MakeScale(18,18,1)
        let lower=m.copy() as! SCNMaterial
        lower.multiply.contents=paint(1024,1024) { w,h in
            rect(0x655678,0,0,w,h)
            let amber=NSGradient(starting:color(0xffddb5),ending:color(0xf9bd97).withAlphaComponent(0))!
            for ix in -3...3 {
                for iz in -3...3 {
                    let x=512+CGFloat(ix)*128+32, y=512-CGFloat(iz)*128-32
                    amber.draw(in:NSRect(x:x-101,y:y-91,width:202,height:182),relativeCenterPosition:.zero)
                }
            }
            let shadow=NSGradient(starting:color(0x1c1828),ending:color(0x1c1828).withAlphaComponent(0))!
            for (x,z): (CGFloat,CGFloat) in [(-8.95,1),(-4.5,1),(-7.8,-3.7),(-3.25,-3.7),(3.25,-3.7),(7.8,-3.7),(4.32,2.7),(7.3,-8.7),(0,0),(0,-5.55),(-5,6)] {
                shadow.draw(in:NSRect(x:512+x*42.667-120,y:512-z*42.667-53,width:240,height:106),relativeCenterPosition:.zero)
            }
        }
        floor.geometry?.materials = [lower]
        for (x,z,w,d): (CGFloat,CGFloat,CGFloat,CGFloat) in [(-2.6,0,18.8,24),(10.6,0,2.8,24),(8,-5.25,2.4,13.5),(8,9.75,2.4,4.5)] {
            box(x,4.6,z,w,0.2,d,0x282439)
            let f=box(x,4.85,z,w,0.3,d,blue,"*")
            f.name="floor";f.geometry?.materials=[m]
        }
        for s:CGFloat in [-1,1] {
            box(s*12.1,2.25,0,0.2,4.5,24,navy)
            box(0,2.25,s*12.1,24,4.5,0.2,navy)
            for y:CGFloat in [0.14,3.27] {
                box(s*11.97,y,0,0.09,0.27,24,gold)
                box(0,y,s*11.97,24,0.27,0.09,gold)
            }
            for i in 0..<7 {
                let z = CGFloat(i)*3-9
                if s>0 && i==1 {continue}
                box(s*11.945,1.8,z,0.1,2.24,1.64,gold,"image")
                box(s*11.92,1.8,z,0.16,2.15,1.55,black,"image")
                let n = face(s*11.83,1.8,z,1.42,2.02,poster(i+(s>0 ? 8:0)),"*",-s * .pi/2)
                slots["image",default:[]].append(n)
            }
            sign("GALLERY",s*11.8,3.3,0,3,-s * .pi/2)
        }
        for i in -8...8 {
            let p = CGFloat(i)*1.5
            box(-2.6,4.489,p,18.8,0.02,0.022,black)
            if p==7.5 || p==9 {continue}
            box(p,4.489,0,0.022,0.02,24,black)
        }
        for x in stride(from:-9,through:9,by:3) {
            for z in stride(from:-9,through:9,by:3) {
                if x==6 && z>=0 && z<=6 {continue}
                box(CGFloat(x)+0.75,4.465,CGFloat(z)+0.75,1.23,0.067,0.65,black,"lights")
                box(CGFloat(x)+0.75,4.46,CGFloat(z)+0.75,1.12,0.08,0.55,0xffefca,"lights")
            }
        }
        let ambient = SCNNode()
        ambient.light = SCNLight()
        ambient.light?.type = .ambient
        ambient.light?.intensity = 335
        scene.rootNode.addChildNode(ambient)
        for x:CGFloat in [-6,0,6] {
            for z:CGFloat in [-5,6] {
                let n = SCNNode()
                n.position = SCNVector3(x,4,z)
                n.light = SCNLight()
                n.light?.type = .omni
                n.light?.color = color(0xffe0bf)
                n.light?.intensity = 1250
                n.light?.attenuationStartDistance = 3
                n.light?.attenuationEndDistance = 10
                scene.rootNode.addChildNode(n)
            }
        }
    }
    private func plant(_ x:CGFloat,_ z:CGFloat) {
        block(x,z,0.6,0.6)
        disk(x,0.24,z,0.27,0.47,0x947e76,"decor")
        disk(x,0.47,z,0.29,0.06,gold,"decor")
        for i in 0..<25 {
            let t=CGFloat(i)*2.4, h=0.52+CGFloat(i%6)*0.12
            let leaf=SCNSphere(radius:1);leaf.segmentCount=10
            leaf.materials=[material([0x458337,0x6b942c,0x254419,0x36632a][i%4])]
            let n=add(leaf,x+sin(t)*0.27,0.6+h*0.49,z+cos(t)*0.27,"decor")
            n.scale=SCNVector3(0.085,h*0.61,0.035)
            n.eulerAngles=SCNVector3(0.41+CGFloat(i%5)*0.17,t,0)
        }
    }
    private func lounge() {
        let a="seat"
        block(0,-5.55,3.5,1.1)
        box(0,0.22,-5.55,3.45,0.34,1,navy,a,0.08)
        box(0,0.77,-5.18,3.45,0.98,0.31,navy,a,0.11)
        for i:CGFloat in [-1,0,1] {
            box(i,0.41,-5.71,0.99,0.21,0.8,0x163883,a,0.085)
            box(i,0.86,-5.37,0.99,0.74,0.25,0x163883,a,0.1).eulerAngles.x=0.13
        }
        for side:CGFloat in [-1,1] {
            box(side*1.59,0.55,-5.55,0.31,0.62,1.06,navy,a,0.11)
            box(side*1.21,0.76,-5.67,0.54,0.51,0.18,gold,a,0.09).eulerAngles.z=side*0.26
            plant(side*3.42,-10.95)
            disk(side*2.02,0.45,-5.48,0.04,0.9,gold,"lights")
            disk(side*2.02,0.94,-5.48,0.22,0.27,0xffefca,"lights")
            block(side*2.02,-5.48,0.22,0.22)
        }
        block(0,-3.18,2,0.92)
        box(0,0.49,-3.18,2,0.12,0.92,wood,"social",0.04)
        for x:CGFloat in [-0.82,0.82] {box(x,0.22,-3.18,0.12,0.44,0.75,wood,"social")}
        for i in 0..<3 {box(CGFloat(i)*0.26,0.567,-3.17,0.2,0.03,0.3,[blue,gold,black][i],"social").eulerAngles.y=CGFloat(i)*0.32}
        block(0,0,5.2,0.8)
        box(0,0.34,0,5.16,0.68,0.76,wood,"tv",0.055)
        box(0,0.67,0,5.2,0.055,0.8,gold,"tv",0.02)
        box(0,2.09,0,5.08,2.94,0.18,gold,"tv",0.05)
        let still=paint(1280,720){w,h in
            for i in 0..<72 {rect(0x08143c+i*0x0102,0,CGFloat(i)*10,w,10)}
            title("HOMEBUSTER",w,437,142,gold)
            title("SELECT TO PLAY",w,284,58,0xffffff)
            title("MUSIC    /    MUSIC VIDEOS    /    MOVIES    /    IMAGES",w,126,33,gold)
        }
        for side:CGFloat in [-1,1] {
            box(0,2.09,side*0.095,4.99,2.84,0.04,black,"music",0.02)
            let n=face(0,2.09,side*0.121,4.88,2.745,still,"*",side<0 ? .pi:0)
            n.geometry?.firstMaterial?.lightingModel = .constant
            n.name="tv";screens.append(n)
            sign("CENTER SCREEN",0,0.35,side*0.39,1.85,side<0 ? .pi:0,"tv")
        }
        sign("SOCIAL LOUNGE",0,3.32,-11.73,3.08,0,"social")
        let j="jukebox"
        block(11.44,-6,1.1,1.76)
        box(0,1.17,0,1.7,2.34,1,wood,j,0.25)
        box(0,1.15,0.48,1.46,2.13,0.07,black,j,0.03)
        for i in 0..<3 {
            let r = 0.74-CGFloat(i)*0.09
            let c = [0xff369d,0xff8920,0xffefca][i]
            let ring=SCNTorus(ringRadius:r,pipeRadius:0.042)
            ring.materials=[material(c)]
            add(ring,0,1.83,0.52,j).eulerAngles.x = .pi/2
            for s:CGFloat in [-1,1] {disk(s*r,0.94,0.52,0.042,1.84,c,j)}
        }
        box(0,0.12,0.08,1.78,0.22,1.07,0x8290a8,j,0.06)
        box(0,0.68,0.54,0.86,0.86,0.05,gold,j,0.02)
        box(0,0.68,0.57,0.81,0.81,0.03,wood,j,0.014)
        for side:CGFloat in [-1,1] {
            for k in -2...2 {
                let len=0.8-abs(CGFloat(k))*0.27
                box(CGFloat(k)*0.135,0.68+CGFloat(k)*0.135*side,0.59,0.017,len*1.414,0.018,0x8290a8,j).eulerAngles.z=side * .pi/4
            }
            for y:CGFloat in [0.31,0.38,1.21,1.28,1.93,2] {
                box(side*0.65,y,0.535,0.32,0.052,0.16,0x8290a8,j,0.019)
            }
        }
        for k in -2...2 {
            for l in 0..<3 {box(CGFloat(k)*0.19,1.14+CGFloat(l)*0.064,0.583,0.155,0.045,0.043,k%2==0 ? 0xffc050:0xff80ed,j)}
        }
        for k in -7...7 {
            let ht=0.05+0.09*abs(sin(CGFloat(k)*1.25))
            box(CGFloat(k)*0.051,2.025+ht/2,0.559,0.029,ht,0.03,0xff80ed,j)
        }
        box(0,1.68,0.57,1.05,0.665,0.073,0x8290a8,j,0.022)
        sign("MUSIC VIDEOS",0,3.15,0.1,2.7,0,j)
        groups[j]?.position=SCNVector3(11.49,0,-6);groups[j]?.eulerAngles.y = -.pi/2
        let n=face(10.86,1.68,-6,1,0.61,poster(2),"*",-.pi/2)
        n.name=j;screens.append(n)
    }
    init() {
        scene.background.contents = color(0x111733)
        room()
        lounge()
        mezzanine()
        details()
        finishLighting()
        groups["seat"]?.eulerAngles.y = .pi
        groups["seat"]?.position.z = -11.1
        box(0,0.36,-11.58,5.56,0.72,0.78,wood,"social",0.06)
        block(0,-11.58,6.2,0.78)
        // Street side of the entrance
        box(0,-0.1,17,32,0.18,10,0x262b44)
        box(0,4.7,12,24,1.9,0.6,navy)
        box(0,3.73,12.7,24,0.14,1.8,gold)
        sign("HOMEBUSTER",0,4.7,12.32,6.5)
        for i in -5...5 {
            let x=CGFloat(i)*2.06
            box(x,1.8,12.25,2.04,3.6,0.08,black)
            box(x,1.8,12.31,1.94,3.47,0.05,0x213e72)
            if abs(i)>1 { _ = face(x,1.8,12.36,1.68,2.58,poster(i+8),"*") }
            else {box(x,1.3,12.38,1.9,0.08,0.08,gold)}
            box(x,3.63,13,0.93,0.05,0.32,0xffefca)
        }
        sign("ENTER",0,2.1,12.4,1.74,0,"entry")
        
        shelf(-8.95,1,"movie","MOVIES",1)
        shelf(-4.5,1,"movie","NEW RELEASES",8)
        shelf(-7.8,-3.7,"movie","COLLECTIONS",16)
        shelf(-3.25,-3.7,"movie","VHS",5)
        shelf(3.25,-3.7,"music","CDs",14)
        shelf(7.8,-3.7,"clip","MUSIC VIDEOS",19)
        shelf(4.32,2.7,"music","ALBUMS",3)
        shelf(7.3,-8.7,"music","VINYL",15)
        for x:CGFloat in [-8.15,-4.33] { shelf(x,-9,"movie",x < -5 ? "DVD":"BLU-RAY",Int(-x)) }
        sign("HOMEBUSTER",0,3.24,3,4.5)
        sign("MOVIES",-5.7,3.18,-1,3.6)
        sign("MUSIC",5.7,3.18,-5.8,3.6)
        sign("HOMEBUSTER",0,2.6,11.87,5,.pi)
        for x:CGFloat in [-1.5,1.5] {disk(x,4,3,0.018,1.26,black)}
        let k = "import"
        block(-5,6,5,1.5)
        box(-5,0.56,6,4.96,1.12,1.4,blue,k,0.17)
        for y:CGFloat in [0.12,1.08] { box(-5,y,6,5,0.1,1.46,gold,k,0.04) }
        box(-5,1.18,6,5.05,0.11,1.52,wood,k,0.04)
        sign("HOMEBUSTER",-5,0.61,6.704,3.12,0,k)
        box(-5.85,1.58,6,0.86,0.7,0.65,black,k,0.08)
        box(-5.85,1.58,6.33,0.78,0.58,0.06,0x345ead,k,0.025)
        sign("SETTINGS",-5.85,1.58,6.365,0.68,0,k)
        disk(-5.49,1.28,6.31,0.018,0.03,0xffefca,k)
        plant(-2.04,6)
        plant(6.1,1.52)
        plant(-9.9,5.54)
        for x:CGFloat in [-7,-3,-5] {
            disk(x,4.14,6,0.026,0.72,black,"lights")
            disk(x,3.72,6,0.19,0.12,gold,"lights")
            disk(x,3.64,6,0.16,0.05,0xffefca,"lights")
        }
        for x:CGFloat in [-5.6,5.6] {
            block(x,-1.66,0.56,0.56)
            box(x,2.23,-1.66,0.56,4.46,0.56,blue,"decor",0.04)
            for h:CGFloat in [0.16,3.61] {box(x,h,-1.66,0.59,0.27,0.59,gold,"decor",0.03)}
            slots["image",default:[]].append(face(x,2,-1.36,0.49,0.85,poster(x<0 ? 9:13),"*"))
        }
        sign("CHECKOUT",-5,3.24,6.95,3,0,k)
        block(4,-0.95,2,1)
        box(4,0.5,-0.95,2,1,1,wood,"music")
        disk(4,1.06,-0.95,0.43,0.09,black,"music")
        disk(4,1.11,-0.95,0.13,0.02,gold,"music")
        box(4.36,1.17,-0.95,0.05,0.04,0.64,gold,"music").eulerAngles.y = -0.5
        sign("LISTEN",4,0.66,-0.44,1.45,0,"music")
        for (key,group) in groups {
            let n = group.flattenedClone()
            n.name = key.isEmpty ? "store" : key
            scene.rootNode.addChildNode(n)
        }
        groups.removeAll()
    }
}
extension Store {
    private func mezzanine() {
        block(8,4.5,2.4,6)
        upperObstacles=[CGRect(x:6.8,y:1.5,width:2.4,height:6),CGRect(x:-4,y:-3.5,width:8,height:1),CGRect(x:-8.5,y:0,width:2,height:1)]
        for i in 0..<24 {
            let z=7.375-CGFloat(i)*0.25,h=5*CGFloat(i+1)/24
            box(8,h/2,z,2.31,h,0.25,wood,"stairs")
            box(8,h,z+0.11,2.31,0.035,0.037,gold,"stairs")
            for x:CGFloat in [6.88,9.12] {
                if i%2==0 {disk(x,h+0.44,z,0.034,0.88,gold,"stairs")}
                box(x,h+0.88,z,0.07,0.07,0.35,blue,"stairs").eulerAngles.x=0.695
            }
        }
        for x:CGFloat in [6.84,9.16] {
            box(x,5.44,4.5,0.08,0.88,6,blue,"down")
            box(x,5.91,4.5,0.11,0.07,6,gold,"down")
        }
        box(8,5.45,7.5,2.4,0.9,0.08,blue,"down")
        sign("UPSTAIRS",8,3.29,7.5,2.38,0,"stairs")
        sign("STORE",8,6.55,2.5,2.23,.pi,"down")
        sign("STORE",8,6.55,2.5,2.23,0,"down")
        box(0,9.56,0,24,0.12,24,0x282439)
        for s:CGFloat in [-1,1] {
            box(s*12.1,7.25,0,0.2,4.5,24,navy)
            box(0,7.25,s*12.1,24,4.5,0.2,navy)
            box(s*11.97,8.45,0,0.09,0.32,24,gold)
            box(0,8.45,s*11.97,24,0.32,0.09,gold)
        }
        for x in stride(from:-10,through:10,by:4) {
            for z in stride(from:-10,through:10,by:4) {
                box(CGFloat(x),9.46,CGFloat(z),1.5,0.09,0.74,0xffefca,"lights")
            }
        }
        let w="wardrobe"
        sign("WARDROBE",0,8.11,-3,4,0,w)
        box(0,5.23,-3,8,0.46,1,wood,w,0.05)
        for i in -3...3 {
            let x=CGFloat(i)*1.09
            let c=[gold,blue,0xbf2032,0x52af88,0xa24d8e,0xee8731,0xeeeeee][i+3]
            disk(x,6.22,-3,0.035,1.55,black,w)
            disk(x,5.5,-3,0.29,0.06,gold,w)
            box(x,6.47,-3,0.54,0.76,0.33,c,w,0.11)
            disk(x,6.9,-3,0.14,0.12,0xc5bca5,w)
            for s:CGFloat in [-1,1] {
                box(x+s*0.32,6.63,-3,0.21,0.38,0.28,c,w,0.07).eulerAngles.z=s*0.32
            }
            sign("HB",x,6.59,-2.83,0.27,0,w)
        }
        box(-7.5,5.66,0.5,2,1.32,1,wood,"social")
        sign("CLUB",-7.5,6.6,0.5,2,0,"social")
        for i in -2...2 {disk(-7.5+CGFloat(i)*0.32,6.46,0.5,0.1,0.28,gold,"social")}
    }
}

extension Store {
    private func details(){
        // Curved, suspended service soffit with inset brass rails and warm lamps.
        for (h,r,c) in [(4.27,1.05,navy),(3.94,1.07,gold),(3.83,1.02,wood)] {
            let depth:CGFloat = h>4 ? 0.53 : (h>3.9 ? 0.22:0.065)
            box(-5,h,6,3.5,depth,r*2,c,"import")
            for x:CGFloat in [-6.75,-3.25] {disk(x,h,6,r,depth,c,"import")}
        }
        for x:CGFloat in [-7.16,-6.26,-5.36,-4.46,-3.56,-2.76] {
            disk(x,3.78,6.6,0.129,0.06,black,"lights")
            disk(x,3.74,6.6,0.112,0.03,0xffefca,"lights")
        }
        for i in 0..<5 {
            let x = -4.1+CGFloat(i)*0.14
            box(x,1.39,6,0.108,0.32,0.18,[blue,gold,black][i%3],"import",0.012)
            box(x,1.46,6.095,0.08,0.055,0.008,0xffefca,"import")
        }
        lamp(-4.63,1.24,6.04)
        for x:CGFloat in [-1.97,1.97] {
            disk(x,0.53,-5.48,0.35,0.08,wood,"seat")
            disk(x,0.28,-5.48,0.09,0.5,wood,"seat")
            disk(x,0.05,-5.48,0.28,0.08,wood,"seat")
        }
        for x:CGFloat in [-2.24,-1.36,-0.48,0.48,1.36,2.24] {
            box(x,0.39,-11.18,0.78,0.42,0.07,black,"movie",0.03)
            for i in 0..<7 {box(x-0.29+CGFloat(i)*0.095,0.37,-11.125,0.083,0.31,0.04,[blue,gold,wood,navy][i%4],"movie")}
        }
        for side:CGFloat in [-1,1] {
            box(2.87*side,1.05,-11.53,0.4,2.1,0.44,black,"music",0.035)
            for y:CGFloat in [0.44,1.02,1.65] {
                disk(2.87*side,y,-11.29,0.157,0.05,0x393345,"music").eulerAngles.x = .pi/2
                disk(2.87*side,y,-11.25,0.092,0.04,black,"music").eulerAngles.x = .pi/2
            }
        }
        // Record crates and leaning twelve-inch sleeves
        block(7.3,-7.52,3.4,0.88)
        box(7.3,0.44,-7.52,3.4,0.88,0.88,wood,"music",0.04)
        box(7.3,0.81,-7.065,3.44,0.04,0.038,gold,"music")
        for j in 0..<7 {
            let x=5.89+CGFloat(j)*0.47
            for i in 0..<7 {
                box(x,1.02,-7.82+CGFloat(i)*0.079,0.435,0.445,0.021,[black,blue,navy,wood][i%4],"music").eulerAngles.x = -0.18
            }
            let f=face(x,1.03,-7.32,0.421,0.433,poster(j+6),"*")
            f.eulerAngles.x = -0.18;slots["music",default:[]].append(f)
        }
        let record=SCNNode()
        let vinyl=SCNCylinder(radius:0.432,height:0.008);vinyl.materials=[material(black)]
        record.geometry=vinyl;record.position=SCNVector3(4,1.09,-0.95);record.name="music"
        let sticker=SCNNode(geometry:SCNBox(width:0.085,height:0.008,length:0.036,chamferRadius:0))
        sticker.geometry?.materials=[material(gold)];sticker.position=SCNVector3(0.26,0.008,0)
        record.addChildNode(sticker);scene.rootNode.addChildNode(record)
        record.runAction(.repeatForever(.rotateBy(x:0,y:-2 * .pi,z:0,duration:1.8)))
        record.isPaused=true;platter=record
        // Additional upstairs counters
        for (x,name,text) in [(-6.5,"social","MEMBERS"),(0.0,"image","PHOTO ALBUMS"),(6.5,"music","MIXTAPES")] {
            upperObstacles.append(CGRect(x:x-1.7,y:-9.5,width:3.4,height:1.2))
            box(x,5.61,-8.9,3.4,1.22,1.2,blue,name,0.1)
            box(x,6.25,-8.9,3.46,0.09,1.26,gold,name,0.04)
            sign(text,x,6.99,-8.9,3,0,name)
            for j in 0..<6 {
                let xx=x-1.24+CGFloat(j)*0.5
                box(xx,6.49,-8.66,0.31,0.4,0.06,navy,name)
                _=face(xx,6.49,-8.625,0.29,0.38,poster(j+11),name)
            }
        }
        for x:CGFloat in [-5,5] {
            for z:CGFloat in [4,-6] {
                let l=SCNNode();l.light=SCNLight();l.light?.type = .omni
                l.light?.color=color(0xffcf91);l.light?.intensity=1140
                l.light?.attenuationStartDistance=2;l.light?.attenuationEndDistance=8
                l.position=SCNVector3(x,8.95,z);scene.rootNode.addChildNode(l)
            }
        }
        for (x,y,z,c) in [(-5.0,2.81,6.9,0xffac53),(0,3.42,-10.2,0xff9552),(10.3,2.2,-6,0xff408a)]{
            let n=SCNNode();n.light=SCNLight();n.light?.type = .omni
            n.light?.color=color(c);n.light?.intensity=1550
            n.light?.attenuationStartDistance=0.54;n.light?.attenuationEndDistance=4.5
            n.position=SCNVector3(x,y,z);scene.rootNode.addChildNode(n)
        }
    }
    private func lamp(_ x:CGFloat,_ y:CGFloat,_ z:CGFloat){
        disk(x,y+0.03,z,0.17,0.045,gold,"lights")
        disk(x,y+0.32,z,0.03,0.6,gold,"lights")
        let cone=SCNCone(topRadius:0.14,bottomRadius:0.24,height:0.32)
        cone.materials=[material(0xffefca)]
        _=add(cone,x,y+0.66,z,"lights")
    }
}

extension Store {
    private func finishLighting(){
        // Low-cost emissive halos on the fixtures, kept out of hit testing.
        let glow=paint(256,256){w,h in
            rect(0,0,0,w,h)
            let center=NSPoint(x:w/2,y:h/2)
            NSGradient(colors:[color(0xb5804c),color(0x472309),color(0x160b05),.black])!.draw(fromCenter:center,radius:0,toCenter:center,radius:w*0.49,options:[])
        }
        func pool(_ x:CGFloat,_ y:CGFloat,_ z:CGFloat,_ w:CGFloat,_ h:CGFloat,_ color:NSColor){
            let n=face(x,y,z,w,h,glow,"*")
            n.name="glow";n.renderingOrder=25
            let m=n.geometry!.firstMaterial!
            m.lightingModel = .constant;m.emission.contents=NSColor.black
            m.multiply.contents=color;m.blendMode = .add;m.writesToDepthBuffer=false
            n.constraints=[SCNBillboardConstraint()]
        }
        for x:CGFloat in [-7.16,-6.26,-5.36,-4.46,-3.56,-2.76] {pool(x,3.7,6.6,1.26,0.72,.white)}
        pool(-4.63,1.89,6.07,1.6,1.4,.white)
        for x:CGFloat in [-2.02,2.02]{pool(x,0.95,-5.48,1.7,1.25,.white)}
        pool(10.66,2.04,-6,3.55,3.65,.systemPink)
        for x:CGFloat in [-8.25,-5.25,-2.25,0.75,3.75,9.75] {
            for z:CGFloat in [-8.25,-2.25,3.75,9.75] {pool(x,4.39,z,3.1,1.32,.white)}
        }
        let rug=paint(1024,440){w,h in
            rect(0x112672,0,0,w,h)
            for inset:CGFloat in [12,32] {
                let edge=NSBezierPath(roundedRect:NSRect(x:inset,y:inset,width:w-2*inset,height:h-2*inset),xRadius:26,yRadius:26)
                edge.lineWidth=inset==12 ? 12:3;color(gold).setStroke();edge.stroke()
            }
            title("HOMEBUSTER",w,h*0.55,138,gold)
            title("YOUR MEDIA. YOUR STORE. YOUR WORLD.",w,h*0.25,35,0xffe5ac)
        }
        let mat=face(0,0.006,6.05,3.45,1.48,rug,"*")
        mat.eulerAngles.x = -.pi/2;mat.name="floor"
        mat.geometry?.firstMaterial?.diffuse.mipFilter = .linear
        mat.geometry?.firstMaterial?.diffuse.maxAnisotropy=8
    }
}
