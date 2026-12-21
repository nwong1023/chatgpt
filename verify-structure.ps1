$ErrorActionPreference = 'Stop'
$root = $PSScriptRoot
$project = Get-Content -LiteralPath (Join-Path $root 'MusicAlarm.xcodeproj/project.pbxproj') -Raw
$paths = [regex]::Matches($project, 'path = "([^"]+\.swift)";')
if ($paths.Count -ne 10) { throw "Unexpected Swift reference count: $($paths.Count)" }
foreach ($match in $paths) {
    $path = Join-Path $root $match.Groups[1].Value
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { throw "Missing $path" }
}
foreach ($file in @('Config/App-Info.plist','Config/Widget-Info.plist','MusicAlarm.xcodeproj/xcshareddata/xcschemes/MusicAlarm.xcscheme')) {
    $null = [xml](Get-Content -LiteralPath (Join-Path $root $file) -Raw)
}
foreach ($id in @('000000000000000000000004','000000000000000000000006')) {
    if ($project -notmatch "$id = \{ isa = PBXNativeTarget") { throw "Missing scheme target $id" }
}
foreach ($relative in @('iphoneos/arm64','iphonesimulator/arm64','iphonesimulator/x86_64')) {
    $path = Join-Path $root "RustLib/$relative/libmusic_alarm_rules.a"
    $stream = [System.IO.File]::OpenRead($path)
    try {
        $header = [byte[]]::new(8)
        if ($stream.Read($header, 0, 8) -ne 8 -or
            [System.Text.Encoding]::ASCII.GetString($header) -ne "`!<arch>`n") {
            throw "Invalid Rust archive: $path"
        }
    } finally { $stream.Dispose() }
}
Write-Output 'Source references, plist XML and scheme target references verified.'


