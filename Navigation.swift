import Foundation
import CoreGraphics
struct Walk {
 let walls:[CGRect]
 init(_ boxes:[CGRect]) { walls=boxes.map{$0.insetBy(dx:-0.29,dy:-0.29)} }
 func free(_ p:CGPoint)->Bool { abs(p.x)<11.6 && abs(p.y)<11.6 && !walls.contains{$0.contains(p)} }
 func route(_ start:CGPoint,_ goal:CGPoint)->[CGPoint] {
  func key(_ p:CGPoint)->Int { Int((p.x*5).rounded())+100+200*(100+Int((p.y*5).rounded())) }
  func point(_ i:Int)->CGPoint { CGPoint(x:Double(i%200-100)/5,y:Double(i/200-100)/5) }
  let s=key(start), end=key(goal)
  var q=[s], prev=[s:s], index=0
  while index<q.count {
   let i=q[index]; index+=1
   if i==end {
    var path=[CGPoint](), k=i
    while k != s { path.append(point(k)); k=prev[k]! }
    return path.reversed()
   }
   for k in [i+1,i-1,i+200,i-200] where prev[k]==nil && free(point(k)) {
    q.append(k); prev[k]=i
   }
  }
  return []
 }
}
