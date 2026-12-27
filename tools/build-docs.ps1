#requires -Version 7.0
param([Parameter(Mandatory)][string]$OutDir)
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
$repo = 'https://github.com/CptNope/Skydive'
$chapters = [ordered]@{
    overview     = @('README.md', 'Overview', 'Get started')
    setup        = @('docs/SETUP.md', 'Setup and saves', 'Get started')
    playing      = @('docs/PLAYING.md', 'Player guide', 'Survival')
    armory       = @('docs/ARMORY.md', 'Loadouts and armory', 'Survival')
    sprites      = @('docs/SPRITES.md', 'Wardrobe and sprites', 'Survival')
    fieldcraft   = @('docs/FIELDCRAFT.md', 'Fieldcraft and trading', 'Survival')
    online       = @('docs/ONLINE.md', 'Play online', 'Survival')
    multiplayer  = @('docs/MULTIPLAYER.md', 'Multiplayer', 'Survival')
    media        = @('docs/MEDIA.md', 'Sound and art', 'Survival')
    roadmap      = @('ROADMAP.md', 'Roadmap', 'Project')
    changelog    = @('CHANGELOG.md', 'Changelog', 'Project')
    architecture = @('docs/ARCHITECTURE.md', 'Developer guide', 'Development')
    testing      = @('docs/TESTING.md', 'Test plan', 'Development')
    contributing = @('CONTRIBUTING.md', 'Contributing', 'Development')
}
$routes = @{}
foreach ($id in $chapters.Keys) { $routes[$chapters[$id][0]] = $id }
function Get-PngData([string]$Path) {
    'data:image/png;base64,' + [Convert]::ToBase64String([IO.File]::ReadAllBytes($Path))
}

$group = ''
$menu = ''
$body = foreach ($id in $chapters.Keys) {
    $file, $label, $category = $chapters[$id]
    if ($group -ne $category) {
        $group = $category
        $menu += "<h2>$group</h2>"
    }
    $menu += '<a href="#{0}">{1}</a>' -f $id, $label
    $full = Join-Path $root $file
    $html = (ConvertFrom-Markdown -InputObject (Get-Content -LiteralPath $full -Encoding utf8 -Raw)).Html
    $html = $html -replace ' id="([^"]+)"', (' id="' + $id + '--$1"')
    $html = [regex]::Replace($html, '(href|src)="([^"]+)"', {
        param($m)
        $attr = $m.Groups[1].Value
        $url = $m.Groups[2].Value
        if ($url -eq 'https://cptnope.github.io/Skydive/') { return 'href="#overview" data-search="true"' }
        if ($attr -eq 'href' -and $url -match '^https://') { return $m.Value }
        $path, $anchor = $url -split '#', 2
        $target = if ($path) {
            [IO.Path]::GetFullPath((Join-Path (Split-Path $full -Parent) $path))
        } else { $full }
        $rel = [IO.Path]::GetRelativePath($root, $target).Replace('\','/')
        if ($rel.StartsWith('../') -or [IO.Path]::IsPathRooted($rel) -or !(Test-Path -LiteralPath $target)) {
            throw "Invalid local link in $file -> $url"
        }
        if ($attr -eq 'src') {
            if ($rel -notmatch '^docs/images/[^/]+\.png$') { throw "Unsupported image $rel" }
            return 'src="' + (Get-PngData $target) + '"'
        }
        if ($routes.ContainsKey($rel)) {
            $route = $routes[$rel]
            if ($anchor) { $route += '--' + $anchor }
            return 'href="#' + $route + '"'
        }
        if ($rel.EndsWith('.md')) { throw "Unregistered chapter $rel" }
        $kind = if (Test-Path -LiteralPath $target -PathType Container) { 'tree' } else { 'blob' }
        return 'href="' + $repo + '/' + $kind + '/main/' + $rel + '"'
    })
    '<article id="{0}" data-group="{1}" data-title="{2}">{3}</article>' -f $id, $category, $label, $html
}
$template = Get-Content -LiteralPath (Join-Path $PSScriptRoot 'handbook.html') -Raw -Encoding utf8
$site = $template.Replace('@@MENU@@',$menu).Replace('@@BODY@@',($body -join [Environment]::NewLine)).Replace('@@ICON@@',(Get-PngData (Join-Path $root 'art/dawn/icon.png')))
$ids = [Collections.Generic.HashSet[string]]::new()
foreach ($m in [regex]::Matches($site, ' id="([^"]+)"')) {
    if (!$ids.Add($m.Groups[1].Value)) { throw "Duplicate ID $($m.Value)" }
}
foreach ($m in [regex]::Matches($site, 'href="#([^"]+)"')) {
    if (!$ids.Contains($m.Groups[1].Value)) { throw "Broken link $($m.Value)" }
}
if ($site.Contains('@@') -or ([regex]::Matches($site,'<article id=').Count -ne $chapters.Count)) {
    throw 'Incomplete handbook template'
}
$folder = [IO.Path]::GetFullPath($OutDir, $PWD.Path)
[IO.Directory]::CreateDirectory($folder) | Out-Null
[IO.File]::WriteAllText((Join-Path $folder 'index.html'),$site)
Write-Host "Built $($chapters.Count) chapters with $($ids.Count) unique targets in $folder"
