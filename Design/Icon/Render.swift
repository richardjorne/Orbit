// Run from the project root after editing orbit.icon in Icon Composer.
import Foundation

func run(_ executable: String, _ args: [String]) throws {
    let command = Process()
    command.executableURL = URL(fileURLWithPath: executable)
    command.arguments = args
    try command.run()
    command.waitUntilExit()
    if command.terminationStatus != 0 { exit(command.terminationStatus) }
}

try run("/bin/sh", ["-c", """
"$(xcode-select -p)/../Applications/Icon Composer.app/Contents/Executables/ictool" Design/Icon/orbit.icon --export-image --output-file Design/Icon/Orbit.png --platform macOS --rendition Default --width 1024 --height 1024 --scale 1 --design-generation 26
"""])
try run("/usr/bin/sips", ["-Z","256","Design/Icon/Orbit.png","--out","docs/orbit.png"])
try run("/bin/sh", ["build.sh", "icon"])
