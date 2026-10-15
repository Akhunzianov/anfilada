param([switch]$DownloadForEducationalDemo)
$ErrorActionPreference = 'Stop'
if (-not $DownloadForEducationalDemo) {
    throw 'Read docs/panorama-demo.md first. Explicitly select -DownloadForEducationalDemo for local educational use.'
}
$repoPath = Split-Path -Parent $PSScriptRoot
$catalogue = Get-Content -Raw -LiteralPath (Join-Path $repoPath 'content/panoramas/hermitage.json') | ConvertFrom-Json
$cachePath = Join-Path $repoPath 'content/.cache/panoramas'
$assetPath = Join-Path $repoPath 'app/assets/panoramas'
New-Item -ItemType Directory -Force -Path $cachePath, $assetPath | Out-Null
Add-Type -AssemblyName System.Drawing
$baseUrl = 'https://pano.hermitagemuseum.org/newpano/ru/main/'
$configPath = Join-Path $cachePath 'pano.xml'
if (-not (Test-Path -LiteralPath $configPath)) {
    Invoke-WebRequest -Uri ($baseUrl + 'pano.xml?ts=16202025') -OutFile $configPath -TimeoutSec 30
}
[xml]$configuration = Get-Content -Raw -LiteralPath $configPath
$provenance = @()
foreach ($location in $catalogue.locations) {
    if ($location.node -notmatch '^node[0-9]+$' -or $location.asset -notmatch '^assets/panoramas/pano-[0-9]{2}\.jpg$') {
        throw 'Unexpected location metadata.'
    }
    $node = $configuration.SelectSingleNode('//panorama[@id="' + $location.node + '"]')
    if ($null -eq $node -or $node.userdata.title -notmatch ('\b' + $location.number + '\b')) {
        throw ('Official room title did not match ' + $location.number)
    }
    $levels = @($node.input.level | Sort-Object { [int]$_.width })
    $levelIndex = 0
    for ($index = 0; $index -lt $levels.Count; $index++) {
        if ([int]$levels[$index].width -le 1024) { $levelIndex = $index }
    }
    $width = [int]$levels[$levelIndex].width
    $tileSize = [int]$node.input.leveltilesize
    $overlap = [int]$node.input.overlap
    $template = [string]$node.input.leveltileurl
    if ($template -notmatch '^tiles/[A-Za-z0-9_/-]+cf_%c/l_%l/c_%x/tile_%y\.jpg$' -or $width -gt 1024 -or $tileSize -lt 1) {
        throw 'Unsupported or unsafe panorama tile layout.'
    }
    $destination = Join-Path $repoPath ('app/' + $location.asset)
    if (-not (Test-Path -LiteralPath $destination)) {
        $atlas = [System.Drawing.Bitmap]::new($width * 6, $width)
        $graphics = [System.Drawing.Graphics]::FromImage($atlas)
        try {
            $count = [int][Math]::Ceiling($width / $tileSize)
            for ($face = 0; $face -lt 6; $face++) {
                for ($row = 0; $row -lt $count; $row++) {
                    for ($column = 0; $column -lt $count; $column++) {
                        $relativeUrl = $template.Replace('%c', "$face").Replace('%l', "$levelIndex").Replace('%x', "$column").Replace('%y', "$row")
                        $cachedTile = Join-Path $cachePath ($location.node + "-$face-$levelIndex-$column-$row.jpg")
                        if (-not (Test-Path -LiteralPath $cachedTile)) {
                            Invoke-WebRequest -Uri ($baseUrl + $relativeUrl) -OutFile $cachedTile -TimeoutSec 30
                            Start-Sleep -Milliseconds 150
                        }
                        $tile = [System.Drawing.Image]::FromFile($cachedTile)
                        try {
                            $copyWidth = [Math]::Min($tileSize, $width - $column * $tileSize)
                            $copyHeight = [Math]::Min($tileSize, $width - $row * $tileSize)
                            if ($tile.Width -lt ($copyWidth + $overlap) -or $tile.Height -lt ($copyHeight + $overlap)) {
                                throw 'Downloaded tile dimensions do not match the official configuration.'
                            }
                            $rectangle = [System.Drawing.Rectangle]::new($face * $width + $column * $tileSize, $row * $tileSize, $copyWidth, $copyHeight)
                            $graphics.DrawImage($tile, $rectangle, $overlap, $overlap, $copyWidth, $copyHeight, [System.Drawing.GraphicsUnit]::Pixel)
                        } finally { $tile.Dispose() }
                    }
                }
            }
            $atlas.Save($destination, [System.Drawing.Imaging.ImageFormat]::Jpeg)
        } finally { $graphics.Dispose(); $atlas.Dispose() }
    }
    $provenance += [pscustomobject]@{room=$location.number; node=$location.node; source=$baseUrl + '#' + $location.node; faceWidth=$width; sha256=(Get-FileHash -LiteralPath $destination -Algorithm SHA256).Hash; usage='Local educational demo only; not an open redistribution licence'}
    Write-Output ('Prepared room ' + $location.number + ' locally (' + $width + ' px per cube face).')
}
$provenance | ConvertTo-Json -Depth 4 | Set-Content -Encoding utf8 -LiteralPath (Join-Path $assetPath 'local-provenance.json')
Write-Output 'Prepared for the private educational repository. Public redistribution requires a separate rights review.'
