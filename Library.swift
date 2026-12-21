import AppKit
import AVFoundation
import CryptoKit
import ImageIO
import UniformTypeIdentifiers

struct Item: Codable {
    let url: URL
    var kind:String
    var manualKind:String?
    let title, artist, genre: String
    var album = ""
    var added = Date()
    var stamp = ""
    var cover: URL?
    var collection: String { url.deletingLastPathComponent().lastPathComponent }
}

/// Call public methods on the main thread. Only metadata is resident.
final class Library {
    private(set) var items: [Item]
    private(set) var error: String?
    private let database, cache: URL
    private let indexer = DispatchQueue(label: "HomeBuster.catalog", qos: .utility)
    private let artwork = DispatchQueue(label: "HomeBuster.art", qos: .userInitiated)
    private let memory = NSCache<NSString, NSImage>()

    init(root: URL? = nil) {
        let fm = FileManager.default
        func directory(_ type: FileManager.SearchPathDirectory) -> URL {
            fm.urls(for: type, in: .userDomainMask)[0].appendingPathComponent("HomeBusterStore")
        }
        database = (root ?? directory(.applicationSupportDirectory)).appendingPathComponent("Library.plist")
        cache = (root ?? directory(.cachesDirectory)).appendingPathComponent("Covers")
        for dir in [database.deletingLastPathComponent(), cache] {
            try? fm.createDirectory(at: dir, withIntermediateDirectories: true)
        }
        memory.totalCostLimit = 48 * 1024 * 1024
        items = Self.categorize(Self.load(database))
    }

    // Apply the same rules on opening old indexes and on incremental imports.
    // Opening a catalog never writes the user's existing index.
    static func categorize(_ source:[Item])->[Item] {
        let marker = try! NSRegularExpression(pattern:#"(?i)(?<![a-z0-9])(?:m[⧸／/ ._-]?v|music[ ._-]*videos?|official[ ._-]+(?:music[ ._-]+)?video|fan[ ._-]*cams?|lyric video|뮤직비디오)(?![a-z0-9])"#)
        func matches(_ text:String)->Bool { marker.firstMatch(in:text,range:NSRange(text.startIndex...,in:text)) != nil }
        var groups=[String:[Int]](), hits=Set<Int>(), output=source
        for (j,i) in source.enumerated() where i.kind=="movie" || i.kind=="clip" {
            let folder=i.url.deletingLastPathComponent().path
            groups[folder,default:[]].append(j)
            if matches(i.title+" "+i.url.lastPathComponent+" "+i.genre) {hits.insert(j)}
        }
        for (folder,indices) in groups {
            let name=URL(fileURLWithPath:folder).lastPathComponent.lowercased()
            let musicFolder=matches(folder) || name.hasSuffix(" ost") ||
                (indices.count>=12 && indices.filter{hits.contains($0)}.count*2>indices.count && !["movies","films"].contains(name))
            for j in indices {
                if let forced=source[j].manualKind {output[j].kind=forced}
                else if musicFolder || hits.contains(j) {output[j].kind="clip"}
            }
        }
        return output
    }

    func move(_ item:Item,to kind:String,done:@escaping ()->Void){
        guard ["clip","movie"].contains(kind),["clip","movie"].contains(item.kind) else{return}
        indexer.async {
            var result=Self.categorize(Self.load(self.database))
            guard let i=result.firstIndex(where:{$0.url==item.url}) else{
                DispatchQueue.main.async {self.error="Title missing from index";done()};return
            }
            result[i].kind=kind;result[i].manualKind=kind
            do {
                try PropertyListEncoder().encode(result).write(to:self.database,options:.atomic)
                let updated=result
                DispatchQueue.main.async {self.items=updated;self.error=nil;done()}
            } catch {DispatchQueue.main.async {self.error=error.localizedDescription;done()}}
        }
    }

    private static func load(_ url: URL) -> [Item] {
        (try? PropertyListDecoder().decode([Item].self, from: Data(contentsOf: url))) ?? []
    }

    private static func classify(_ url: URL, _ kind: String?) -> String? {
        switch url.pathExtension.lowercased() {
        case "mp4","m4v","mov","mpg","mpeg","avi","mkv","webm": return kind == "clip" ? "clip" : "movie"
        case "mp3","m4a","aac","flac","wav","aiff","aif","caf","alac": return "music"
        case "jpg","jpeg","png","heic","webp","tif","tiff","gif","bmp","avif": return "image"
        default: break
        }
        guard let type = UTType(filenameExtension: url.pathExtension.lowercased()) else { return nil }
        if type.conforms(to: .movie) || type.conforms(to: .video) {
            return kind == "clip" ? "clip" : "movie"
        }
        if type.conforms(to: .audio) { return "music" }
        if type.conforms(to: .image) { return "image" }
        return nil
    }

    private static func stamp(_ url: URL) -> String {
        let info = try? url.resourceValues(forKeys: [.fileSizeKey, .contentModificationDateKey])
        return "\(info?.fileSize ?? 0)-\(info?.contentModificationDate?.timeIntervalSince1970 ?? 0)"
    }

    private static func read(_ url: URL, _ kind: String, _ last: Item?) -> Item {
        let base = url.deletingPathExtension()
        var cover: URL?
        if kind != "image" {
            let dir = url.deletingLastPathComponent()
            outer: for prefix in [base, dir.appendingPathComponent("cover"), dir.appendingPathComponent("folder")] {
                for ext in ["jpg", "png", "jpeg"] {
                    let test = prefix.appendingPathExtension(ext)
                    if FileManager.default.fileExists(atPath: test.path) {
                        cover = test
                        break outer
                    }
                }
            }
        }
        let fingerprint = stamp(url) + (cover.map { $0.path + stamp($0) } ?? "")
        if let last, last.stamp == fingerprint && last.kind == kind { return last }
        var title = base.lastPathComponent, artist = "", album = "", genre = ""
        if kind != "image" {
            let asset = AVURLAsset(url: url)
            for field in asset.metadata + asset.commonMetadata {
                switch field.commonKey {
                case .commonKeyTitle: title = field.stringValue ?? title
                case .commonKeyArtist: artist = field.stringValue ?? artist
                case .commonKeyAlbumName: album = field.stringValue ?? album
                case .commonKeyType: genre = field.stringValue ?? genre
                default:
                    let key = field.identifier?.rawValue.lowercased() ?? ""
                    if key.contains("gen") || key.contains("tcon") { genre = field.stringValue ?? genre }
                }
            }
        }
        return Item(url: url, kind: kind, title: title, artist: artist, genre: genre,
                    album: album, added: last?.added ?? Date(), stamp: fingerprint, cover: cover)
    }

    func scan(_ folder: URL, kind: String?, done: @escaping () -> Void) {
        indexer.async {
            let dir = folder.standardizedFileURL
            let prefix = dir.path == "/" ? "/" : dir.path + "/"
            var failed = false
            var catalog = Dictionary(Self.load(self.database).map { ($0.url.path, $0) }, uniquingKeysWith: { a,_ in a })
            var missing = Set(catalog.keys.filter { $0.hasPrefix(prefix) })
            let walker = FileManager.default.enumerator(at: dir, includingPropertiesForKeys: [.isRegularFileKey, .isSymbolicLinkKey],
                options: [.skipsHiddenFiles, .skipsPackageDescendants]) { _,_ in failed = true; return true }
            if let walker {
                for case let file as URL in walker {
                    autoreleasepool {
                        guard let category = Self.classify(file, kind) else { return }
                        guard let flags = try? file.resourceValues(forKeys: [.isRegularFileKey, .isSymbolicLinkKey]) else { failed = true; return }
                        guard flags.isRegularFile == true, flags.isSymbolicLink != true else { return }
                        missing.remove(file.path)
                        let old=catalog[file.path]
                        let isVideo=category=="movie" || category=="clip"
                        let resolved=isVideo ? (old?.manualKind ?? (old?.kind=="clip" ? "clip":category)):category
                        var entry=Self.read(file,resolved,old)
                        entry.manualKind=old?.manualKind
                        catalog[file.path]=entry
                    }
                }
                if !failed { for path in missing { catalog.removeValue(forKey: path) } }
            } else { failed = true }
            let result = Self.categorize(Array(catalog.values)).sorted { $0.title.localizedStandardCompare($1.title) == .orderedAscending }
            var warning: String? = failed ? "Some folders were inaccessible. Existing entries were retained." : nil
            do {
                try PropertyListEncoder().encode(result).write(to: self.database, options: .atomic)
            } catch { warning = error.localizedDescription }
            let note = warning
            DispatchQueue.main.async { self.items = result; self.error = note; done() }
        }
    }

    private static func thumbnail(_ source: CGImageSource?) -> CGImage? {
        guard let source else { return nil }
        return CGImageSourceCreateThumbnailAtIndex(source, 0, [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: 512
        ] as CFDictionary)
    }

    private static func render(_ item: Item) -> CGImage? {
        if let url = item.cover ?? (item.kind == "image" ? item.url : nil),
           let cg = thumbnail(CGImageSourceCreateWithURL(url as CFURL, nil)) { return cg }
        if item.kind == "image" { return nil }
        let asset = AVURLAsset(url: item.url)
        for field in asset.commonMetadata where field.commonKey == .commonKeyArtwork {
            if let bytes = field.dataValue, let cg = thumbnail(CGImageSourceCreateWithData(bytes as CFData, nil)) { return cg }
        }
        guard item.kind != "music" else { return nil }
        let generator = AVAssetImageGenerator(asset: asset)
        generator.maximumSize = CGSize(width: 512, height: 512)
        generator.appliesPreferredTrackTransform = true
        return (try? generator.copyCGImage(at: CMTimeMultiplyByFloat64(asset.duration, multiplier: 0.2), actualTime: nil))
            ?? (try? generator.copyCGImage(at: .zero, actualTime: nil))
    }

    func art(_ item: Item, done: @escaping (NSImage?) -> Void) {
        artwork.async {
            autoreleasepool {
                let id = SHA256.hash(data: Data((item.url.path + item.stamp).utf8)).map { String(format: "%02x", $0) }.joined()
                let path = self.cache.appendingPathComponent(id + ".jpg")
                var image = self.memory.object(forKey: id as NSString)
                if image == nil {
                    var cg = Self.thumbnail(CGImageSourceCreateWithURL(path as CFURL, nil))
                    if cg == nil {
                        cg = Self.render(item)
                        if let cg {
                            let data = NSBitmapImageRep(cgImage: cg).representation(using: .jpeg, properties: [.compressionFactor: 0.85])
                            try? data?.write(to: path, options: .atomic)
                        }
                    }
                    if let cg {
                        let result = NSImage(cgImage: cg, size: .zero)
                        self.memory.setObject(result, forKey: id as NSString, cost: cg.bytesPerRow * cg.height)
                        image = result
                    }
                }
                let result = image
                DispatchQueue.main.async { done(result) }
            }
        }
    }
}
