import SceneKit
import AppKit

final class VisitorRig {
    static let options = [
        ["Jacket","Varsity","Hoodie","Store crew","Racing"],
        ["Color","Royal blue","Goldenrod","Coral","Seafoam"],
        ["Pants","Indigo denim","Khaki","Charcoal","Plum"],
        ["Skin","Porcelain","Honey","Caramel","Chestnut","Ebony"],
        ["Hair","Espresso","Copper","Wheat","Midnight","Silver"],
        ["Style","Cropped","Waves","Long","Shaved"],
        ["Headwear","None","Ball cap","Beanie","Headphones"],
        ["Glasses","None","Sunglasses","Round specs"],
        ["Shoes","Court whites","High tops","Black boots"]
    ]
    static func clean(_ values:[Int])->[Int]{
        options.indices.map{values.indices.contains($0) && (0..<(options[$0].count-1)).contains(values[$0]) ? values[$0] : 0}
    }
    let style:[Int]
    let base=SCNNode()
    var hips=[SCNNode](), knees=[SCNNode](), shoulders=[SCNNode]()
    init(_ values:[Int]){
        let v=Self.clean(values)
        style=v
        let skin=[0xffdabc,0xeab98d,0xc18052,0x94583b,0x64392b][v[3]]
        let hair=[0x40241c,0xb4532b,0xf3c175,0x211f2e,0xbbc8da][v[4]]
        let tone=[0x1458cc,0xffb620,0xe95058,0x27c5aa][v[1]]
        let pants=[0x233b62,0xb19876,0x282b37,0x633970][v[2]]
        let white=0xf4efe2, dark=0x171728, trim=v[1]==1 ? 0x133495:0xffc033
        let shoe=[white,tone,dark][v[8]]
        func pivot(_ node:SCNNode,_ x:CGFloat,_ y:CGFloat,_ z:CGFloat)->SCNNode{
            let part=SCNNode()
            part.position=SCNVector3(x,y,z)
            node.addChildNode(part)
            return part
        }
        @discardableResult func piece(_ node:SCNNode,_ x:CGFloat,_ y:CGFloat,_ z:CGFloat,_ w:CGFloat,_ h:CGFloat,_ d:CGFloat,_ color:Int,_ round:Bool=false)->SCNNode {
            let g:SCNGeometry
            if round {let sphere=SCNSphere(radius:0.5);sphere.segmentCount=16;g=sphere}
            else {let box=SCNBox(width:w,height:h,length:d,chamferRadius:min(w,h,d)*0.30);box.chamferSegmentCount=3;g=box}
            let part=pivot(node,x,y,z)
            part.geometry=g
            if round {part.scale=SCNVector3(w,h,d)}
            g.firstMaterial?.diffuse.contents=NSColor(srgbRed:CGFloat(color>>16)/255,green:CGFloat(color>>8&255)/255,blue:CGFloat(color&255)/255,alpha:1)
            return part
        }
        piece(base,0,0,0,0.386,0.18,0.25,pants)
        piece(base,0,0.268,0,0.452,0.51,0.282,tone)
        piece(base,0,0.038,0,0.442,0.065,0.286,dark)
        piece(base,0,0.058,0,0.448,0.013,0.292,trim)
        piece(base,0,0.53,0,0.156,0.19,0.156,skin)
        piece(base,0,0.493,0,0.251,0.082,0.264,trim,true)
        if v[0]==1 {
            piece(base,0,0.49,0.121,0.41,0.20,0.227,tone,true)
            piece(base,0,0.162,-0.138,0.322,0.13,0.04,tone)
        } else {
            piece(base,0,0.27,-0.142,0.016,0.46,0.014,white)
            piece(base,0.112,0.376,-0.147,0.117,0.061,0.015,trim)
            piece(base,0.112,0.376,-0.156,0.083,0.014,0.008,dark)
        }
        if v[0]==3 {
            for y:CGFloat in [0.288,0.34]{piece(base,0,y,0,0.459,0.033,0.299,white)}
        }
        if v[0]==2 {piece(base,0,0.28,0,0.20,0.43,0.292,white)}
        let head=pivot(base,0,0.72,0)
        piece(head,0,0,0,0.384,0.409,0.363,skin)
        piece(head,0,-0.049,-0.185,0.042,0.055,0.048,skin,true)
        piece(head,0,-0.101,-0.181,0.074,0.012,0.015,0x833e33)
        if v[5] != 3 {
            piece(head,0,0.151,0.01,0.414,0.199,0.393,hair)
            piece(head,0,0.06,0.139,0.397,0.289,0.132,hair)
            if v[5]==2 {piece(head,0,-0.076,0.159,0.414,0.49,0.136,hair)}
            if v[5]==1 {for i in -2...2 {piece(head,CGFloat(i)*0.072,0.121,-0.142,0.157,0.159,0.162,hair,true)}}
        }
        if v[6]==1 || v[6]==2 {
            piece(head,0,0.173,0,0.495,0.292,0.476,tone,true)
            piece(head,0,0.122,0,0.453,0.079,0.429,v[6]==1 ? tone:trim)
            if v[6]==1 {piece(head,0,0.097,-0.24,0.387,0.028,0.218,tone,true)}
        }
        if v[6]==3 {piece(head,0,0.263,0,0.469,0.043,0.082,dark)}
        if v[7]>0 {piece(head,0,0,-0.204,0.079,0.017,0.021,dark)}
        for sign:CGFloat in [-1,1] {
            let x=sign*0.083
            piece(head,sign*0.191,-0.019,0,0.067,0.114,0.077,skin,true)
            piece(head,x,0.051,-0.184,0.067,0.014,0.015,hair)
            piece(head,x,0,-0.184,0.039,0.059,0.024,dark,true)
            piece(head,x+0.006,0.012,-0.197,0.012,0.012,0.006,white,true)
            if v[7]==1 {piece(head,x,0,-0.205,0.146,0.091,0.035,dark)}
            if v[7]==2 {
                let frame=pivot(head,x,0,-0.206)
                frame.geometry=SCNTorus(ringRadius:0.059,pipeRadius:0.006)
                frame.eulerAngles.x = .pi/2
                frame.geometry?.firstMaterial?.diffuse.contents=NSColor.black
            }
            if v[6]==3 {
                piece(head,sign*0.23,0.123,0,0.032,0.295,0.079,dark)
                piece(head,sign*0.23,0,0,0.10,0.179,0.153,trim)
            }
            let arm=pivot(base,sign*0.282,0.435,0)
            shoulders.append(arm)
            piece(arm,0,-0.167,0,0.144,0.487,0.203,v[0]==0 ? white:tone)
            piece(arm,0,-0.398,0,0.138,0.072,0.18,trim)
            piece(arm,0,-0.479,-0.014,0.125,0.173,0.162,skin,true)
            if v[0]==1 {piece(base,sign*0.064,0.397,-0.146,0.013,0.177,0.014,white)}
            let thigh=pivot(base,sign*0.104,0,0),shin=pivot(thigh,0,-0.38,0)
            hips.append(thigh);knees.append(shin)
            piece(thigh,0,-0.169,0,0.186,0.465,0.207,pants)
            piece(shin,0,-0.163,0,0.18,0.438,0.202,pants)
            piece(shin,0,-0.379,-0.052,0.191,0.145,0.319,shoe)
            piece(shin,0,-0.435,-0.052,0.195,0.039,0.33,white)
            piece(shin,0,-0.356,-0.151,0.113,0.026,0.127,trim)
        }
        animate(false,false)
    }
    func animate(_ seated:Bool,_ walking:Bool) {
        let phase=walking && !seated ? CGFloat(CACurrentMediaTime()*10):0
        let angle=sin(phase)*0.54
        base.position.y=seated ? 0.58 : 0.835+abs(angle)*0.044
        for i in 0...1 {
            let a=i==0 ? angle:-angle
            hips[i].eulerAngles.x=seated ? .pi/2 : a
            knees[i].eulerAngles.x=seated ? -.pi/2 : min(0,a*0.68)
            shoulders[i].eulerAngles.x=seated ? 0.91 : -a*0.84
        }
    }
}
