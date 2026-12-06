import Foundation

/// Raw DEFLATE (RFC 1951) in pure Swift, so template codes (KLT1) work on every platform, Linux tests included.
/// Matches what Android's CompressionStream("deflate-raw") produces/accepts.
public enum Deflate {
    public struct Failure: Error { public var message: String }

    // MARK: inflate
    private struct BitReader {
        let d: [UInt8]; var pos = 0; var bit = 0
        init(_ d: [UInt8]) { self.d = d }
        mutating func bits(_ n: Int) throws -> Int {
            var v = 0
            for i in 0..<n {
                guard pos < d.count else { throw Failure(message: "That code is damaged") }
                v |= Int((d[pos] >> UInt8(bit)) & 1) << i
                bit += 1; if bit == 8 { bit = 0; pos += 1 }
            }
            return v
        }
        mutating func align() { if bit != 0 { bit = 0; pos += 1 } }
    }
    private struct Huff {
        var count = [Int](repeating: 0, count: 16)
        var symbol: [Int]
        init(_ lengths: [Int]) {
            symbol = [Int](repeating: 0, count: lengths.count)
            for l in lengths { count[l] += 1 }
            count[0] = 0
            var offs = [Int](repeating: 0, count: 16)
            for i in 1..<16 { offs[i] = offs[i - 1] + count[i - 1] }
            for (s, l) in lengths.enumerated() where l != 0 { symbol[offs[l]] = s; offs[l] += 1 }
        }
        func decode(_ br: inout BitReader) throws -> Int {
            var code = 0, first = 0, index = 0
            for len in 1..<16 {
                code |= try br.bits(1)
                let c = count[len]
                if code - c < first { return symbol[index + (code - first)] }
                index += c; first += c; first <<= 1; code <<= 1
            }
            throw Failure(message: "That code is damaged")
        }
    }
    private static let lbase = [3,4,5,6,7,8,9,10,11,13,15,17,19,23,27,31,35,43,51,59,67,83,99,115,131,163,195,227,258]
    private static let lext = [0,0,0,0,0,0,0,0,1,1,1,1,2,2,2,2,3,3,3,3,4,4,4,4,5,5,5,5,0]
    private static let dbase = [1,2,3,4,5,7,9,13,17,25,33,49,65,97,129,193,257,385,513,769,1025,1537,2049,3073,4097,6145,8193,12289,16385,24577]
    private static let dext = [0,0,0,0,1,1,2,2,3,3,4,4,5,5,6,6,7,7,8,8,9,9,10,10,11,11,12,12,13,13]

    public static func inflate(_ data: [UInt8]) throws -> [UInt8] {
        var br = BitReader(data)
        var out: [UInt8] = []
        var fixedL: Huff?, fixedD: Huff?
        while true {
            let final = try br.bits(1)
            let type = try br.bits(2)
            if type == 0 {
                br.align()
                guard br.pos + 4 <= data.count else { throw Failure(message: "That code is damaged") }
                let len = Int(data[br.pos]) | Int(data[br.pos + 1]) << 8
                br.pos += 4
                guard br.pos + len <= data.count else { throw Failure(message: "That code is damaged") }
                out.append(contentsOf: data[br.pos..<br.pos + len]); br.pos += len
            } else if type == 1 || type == 2 {
                var lh: Huff, dh: Huff
                if type == 1 {
                    if fixedL == nil {
                        var l = [Int](repeating: 8, count: 288)
                        for i in 144..<256 { l[i] = 9 }; for i in 256..<280 { l[i] = 7 }
                        fixedL = Huff(l); fixedD = Huff([Int](repeating: 5, count: 30))
                    }
                    lh = fixedL!; dh = fixedD!
                } else {
                    let nlen = try br.bits(5) + 257, ndist = try br.bits(5) + 1, ncode = try br.bits(4) + 4
                    let order = [16,17,18,0,8,7,9,6,10,5,11,4,12,3,13,2,14,1,15]
                    var cl = [Int](repeating: 0, count: 19)
                    for i in 0..<ncode { cl[order[i]] = try br.bits(3) }
                    let ch = Huff(cl)
                    var lengths: [Int] = []
                    while lengths.count < nlen + ndist {
                        let sym = try ch.decode(&br)
                        if sym < 16 { lengths.append(sym) }
                        else {
                            var prev = 0, rep = 0
                            if sym == 16 { guard let p = lengths.last else { throw Failure(message: "That code is damaged") }; prev = p; rep = 3 + (try br.bits(2)) }
                            else if sym == 17 { rep = 3 + (try br.bits(3)) } else { rep = 11 + (try br.bits(7)) }
                            lengths.append(contentsOf: [Int](repeating: prev, count: rep))
                        }
                    }
                    guard lengths.count == nlen + ndist else { throw Failure(message: "That code is damaged") }
                    lh = Huff(Array(lengths[0..<nlen])); dh = Huff(Array(lengths[nlen...]))
                }
                while true {
                    let sym = try lh.decode(&br)
                    if sym < 256 { out.append(UInt8(sym)) }
                    else if sym == 256 { break }
                    else {
                        let s = sym - 257
                        guard s < 29 else { throw Failure(message: "That code is damaged") }
                        let len = lbase[s] + (try br.bits(lext[s]))
                        let ds = try dh.decode(&br)
                        guard ds < 30 else { throw Failure(message: "That code is damaged") }
                        let dist = dbase[ds] + (try br.bits(dext[ds]))
                        guard dist <= out.count else { throw Failure(message: "That code is damaged") }
                        let start = out.count - dist
                        for i in 0..<len { out.append(out[start + i]) }
                    }
                }
            } else { throw Failure(message: "That code is damaged") }
            if final == 1 { break }
        }
        return out
    }

    // MARK: deflate (fixed Huffman + hash-chain LZ77)
    private struct BitWriter {
        var out: [UInt8] = []; var cur: UInt32 = 0; var n = 0
        mutating func put(_ v: Int, _ bits: Int) {      // LSB-first
            for i in 0..<bits {
                cur |= UInt32((v >> i) & 1) << UInt32(n); n += 1
                if n == 8 { out.append(UInt8(cur)); cur = 0; n = 0 }
            }
        }
        mutating func putCode(_ code: Int, _ bits: Int) {  // Huffman codes are packed MSB-first
            for i in stride(from: bits - 1, through: 0, by: -1) { put((code >> i) & 1, 1) }
        }
        mutating func finish() -> [UInt8] { if n > 0 { out.append(UInt8(cur)); cur = 0; n = 0 }; return out }
    }
    private static func putLit(_ w: inout BitWriter, _ s: Int) {
        if s < 144 { w.putCode(0x30 + s, 8) }
        else if s < 256 { w.putCode(0x190 + (s - 144), 9) }
        else if s < 280 { w.putCode(s - 256, 7) }
        else { w.putCode(0xC0 + (s - 280), 8) }
    }

    public static func deflate(_ input: [UInt8]) -> [UInt8] {
        var w = BitWriter()
        w.put(1, 1); w.put(1, 2)                  // final block, fixed Huffman
        var head = [Int](repeating: -1, count: 1 << 15)
        var prev = [Int](repeating: -1, count: max(input.count, 1))
        func hash(_ i: Int) -> Int { ((Int(input[i]) << 10) ^ (Int(input[i + 1]) << 5) ^ Int(input[i + 2])) & 0x7FFF }
        var i = 0
        while i < input.count {
            var bestLen = 0, bestDist = 0
            if i + 2 < input.count {
                let h = hash(i)
                var cand = head[h], tries = 0
                while cand >= 0 && i - cand <= 32768 && tries < 64 {
                    var l = 0
                    while l < 258 && i + l < input.count && input[cand + l] == input[i + l] { l += 1 }
                    if l > bestLen { bestLen = l; bestDist = i - cand; if l == 258 { break } }
                    cand = prev[cand]; tries += 1
                }
            }
            func insert(_ p: Int) { if p + 2 < input.count { let h = hash(p); prev[p] = head[h]; head[h] = p } }
            if bestLen >= 3 {
                var li = 0
                for k in 0..<lbase.count where lbase[k] <= bestLen { li = k }
                putLit(&w, 257 + li); w.put(bestLen - lbase[li], lext[li])
                var di = 0
                for k in 0..<dbase.count where dbase[k] <= bestDist { di = k }
                w.putCode(di, 5); w.put(bestDist - dbase[di], dext[di])
                for k in 0..<bestLen { insert(i + k) }
                i += bestLen
            } else {
                putLit(&w, Int(input[i])); insert(i); i += 1
            }
        }
        putLit(&w, 256)
        return w.finish()
    }
}
