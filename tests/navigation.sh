#!/bin/bash
set -eu
cd "$(dirname "$0")/.."
dir=$(mktemp -d)
cat > "$dir/main.swift" <<'SWIFT'
import Foundation
let w=Walk([CGRect(x:-1,y:-1,width:2,height:2)])
let a=CGPoint(x:0,y:3),b=CGPoint(x:0,y:-3)
let path=w.route(a,b)
precondition(path.last==b && path.allSatisfy(w.free))
precondition(!w.free(.zero) && !w.free(CGPoint(x:12,y:0)))
precondition(w.route(a,.zero).isEmpty)
print("Collision and route tests passed")
SWIFT
swiftc -module-cache-path "$dir/cache" Navigation.swift "$dir/main.swift" -o "$dir/nav"
"$dir/nav"
