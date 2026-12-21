#!/bin/bash
set -eu
cd "$(dirname "$0")/.."
d=$(mktemp -d)
mkdir -p "$d/files/sub"
ffmpeg -loglevel error -f lavfi -i sine -t 1 -metadata artist=Test -metadata title=Track -metadata genre=Rock "$d/files/sub/sample.m4a"
ffmpeg -loglevel error -f lavfi -i testsrc2 -t 1 "$d/files/movie.mp4"
ffmpeg -loglevel error -f lavfi -i testsrc2 -frames:v 1 "$d/files/sample.png"
cat > "$d/main.swift" <<'SWIFT'
import AppKit
let dir = URL(fileURLWithPath: CommandLine.arguments[1])
let library = Library(root: dir)
let input = dir.appendingPathComponent("files")
let start = Date()
library.scan(input, kind: nil) {
    precondition(library.error == nil && library.items.count == 3)
    let track = library.items.first { $0.kind == "music" }!
    precondition(track.artist == "Test" && track.title == "Track")
    precondition(library.items.contains { $0.kind == "movie" })
    library.scan(input, kind: "clip") {
        let copy = Library(root: dir)
        precondition(copy.items.count == 3)
        copy.art(copy.items.first { $0.kind == "clip" }!) { cg in
            precondition(cg != nil)
            copy.art(copy.items.first { $0.kind == "image" }!) { img in
                precondition(img != nil)
                print("Library tests passed in", Date().timeIntervalSince(start), "seconds")
                let clip=copy.items.first{$0.kind=="clip"}!
                copy.scan(input,kind:nil){
                    precondition(copy.items.first{$0.url==clip.url}?.kind=="clip")
                    copy.move(clip,to:"movie"){
                        copy.scan(input,kind:"clip"){
                            let reload=Library(root:dir)
                            precondition(reload.items.first{$0.url==clip.url}?.kind=="movie")
                            print("Refresh and per-title override passed")
                            exit(0)
                        }
                    }
                }
            }
        }
    }
}
DispatchQueue.main.asyncAfter(deadline: .now() + 20) { exit(2) }
dispatchMain()
SWIFT
swiftc -module-cache-path "${SWIFT_MODULECACHE_PATH:-$d/cache}" -suppress-warnings -target arm64-apple-macos14 Library.swift "$d/main.swift" -o "$d/check"
"$d/check" "$d"
