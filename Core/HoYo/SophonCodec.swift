import CryptoKit
import Foundation
import SophonCodecs

/// The checksums and codecs Sophon's files are checked and unpacked with.
nonisolated enum SophonCodec {
    /// md5 of bytes, lowercase hex: the digest Sophon names every chunk,
    /// file and manifest by.
    static func md5(_ data: Data) -> String {
        Insecure.MD5.hash(data: data).map { String(format: "%02x", $0) }.joined()
    }

    /// md5 of a file, read four megabytes at a time; the largest game file
    /// is over 500 MB.
    static func md5(of file: URL) throws -> String {
        let handle = try FileHandle(forReadingFrom: file)
        defer { try? handle.close() }
        var hasher = Insecure.MD5()
        // Each block is autoreleased; without a pool per block a whole game
        // folder's worth stayed in memory until `sevo hoyo verify` was
        // killed for it (48 GB of 167 GB, 2026-10-06).
        while try autoreleasepool(invoking: {
            guard let block = try handle.read(upToCount: 4 << 20), !block.isEmpty else { return false }
            hasher.update(data: block)
            return true
        }) {}
        return hasher.finalize().map { String(format: "%02x", $0) }.joined()
    }

    /// One zstd chunk or manifest, decompressed to the size it is listed at.
    static func decompress(_ data: Data, expectedSize: Int) throws -> Data {
        try Zstd.decompress(data, expectedSize: expectedSize)
    }

    /// Why a diff could not be applied.
    typealias PatchFailure = HPatch.Failure

    /// Applies one file's diff. `old` is nil for a file the diff creates.
    static func patch(old: URL?, diff: URL, to new: URL) throws {
        try HPatch.apply(old: old, diff: diff, to: new)
    }
}
