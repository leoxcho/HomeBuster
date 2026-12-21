#!/bin/bash
set -eu
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
cat Character.swift Social.swift > "$tmp/main.swift"
cat >> "$tmp/main.swift" <<'SWIFT'
extension NSWindow { func presentInStore() { preconditionFailure("Unexpected UI in packet test") } }
for kind in ["chat","play","pose"] {
 let packet = LobbyEvent(type:kind,text:"HomeBuster 🍿",color:2,x:3,z:4,yaw:1,seconds:54.5,playing:true,outfit:[1,2],seated:true,moving:false,upstairs:true)
 let data = try JSONEncoder().encode(packet)
 let copy = try JSONDecoder().decode(LobbyEvent.self,from:data)
 precondition(copy.outfit == [1,2] && copy.seated == true && copy.upstairs == true && copy.text == packet.text && copy.color == 2 && copy.type == kind && copy.playing && copy.seconds == 54.5 && copy.x == 3 && copy.z == 4 && copy.yaw == 1)
}
for i in -1...5 {
 let rig=VisitorRig(Array(repeating:i,count:9))
 rig.animate(true,false)
 precondition(abs(rig.base.position.y - 0.58) < 0.001 && rig.hips[0].eulerAngles.x > 1.5)
 rig.animate(false,true)
 precondition(rig.base.position.y > 0.834)
}
print("HomeBuster social packet round trips passed")
SWIFT
swiftc -module-cache-path "$tmp/cache" -target arm64-apple-macos14 "$tmp/main.swift" -o "$tmp/check"
"$tmp/check"
