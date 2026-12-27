// Writes the name, album, number and cover into a song without touching the sound.
// swiftc -o /tmp/tag game/source/tag_songs.swift && /tmp/tag in.m4a out.m4a "Title" 1 7 cover.jpg
import AVFoundation
let a = CommandLine.arguments
func item(_ id: AVMetadataIdentifier, _ value: any NSCopying & NSObjectProtocol, _ type: CFString) -> AVMetadataItem {
	let one = AVMutableMetadataItem()
	one.identifier = id
	one.value = value
	one.dataType = type as String
	return one
}
let text = kCMMetadataBaseDataType_UTF8
let place = Data([0, 0, 0, UInt8(a[4])!, 0, UInt8(a[5])!, 0, 0])
let export = AVAssetExportSession(asset: AVURLAsset(url: URL(fileURLWithPath: a[1])), presetName: AVAssetExportPresetPassthrough)!
export.shouldOptimizeForNetworkUse = true
export.metadata = [
	item(.iTunesMetadataSongName, a[3] as NSString, text),
	item(.iTunesMetadataArtist, "Clawsh of the Seaborgs" as NSString, text),
	item(.iTunesMetadataAlbumArtist, "Clawsh of the Seaborgs" as NSString, text),
	item(.iTunesMetadataAlbum, "Clawsh of the Seaborgs: Soundtrack" as NSString, text),
	item(.iTunesMetadataUserGenre, "Soundtrack" as NSString, text),
	item(.iTunesMetadataReleaseDate, "2026" as NSString, text),
	item(.iTunesMetadataTrackNumber, place as NSData, kCMMetadataBaseDataType_RawData),
	item(.iTunesMetadataCoverArt, try Data(contentsOf: URL(fileURLWithPath: a[6])) as NSData, kCMMetadataBaseDataType_JPEG),
]
try? FileManager.default.removeItem(atPath: a[2])
try await export.export(to: URL(fileURLWithPath: a[2]), as: .m4a)
