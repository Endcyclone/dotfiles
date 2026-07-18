# $PROFILE に pwsh/functions/*.ps1 を読み込むローダーを追記する（冪等）
$DotfilesDir = Split-Path -Parent $PSScriptRoot
$MarkerStart = "# >>> dotfiles (Endcyclone/dotfiles): shell functions >>>"
$MarkerEnd   = "# <<< dotfiles (Endcyclone/dotfiles): shell functions <<<"

if (-not (Test-Path $PROFILE)) {
    New-Item -ItemType File -Path $PROFILE -Force | Out-Null
}

$content = Get-Content $PROFILE -Raw -ErrorAction SilentlyContinue
if ($content -and $content.Contains($MarkerStart)) {
    Write-Host "already installed: $PROFILE"
} else {
    $functionsDir = Join-Path $DotfilesDir "pwsh" | Join-Path -ChildPath "functions"
    $lines = @(
        ""
        $MarkerStart
        "Get-ChildItem -Path `"$functionsDir`" -Filter *.ps1 | ForEach-Object { . `$_.FullName }"
        $MarkerEnd
    )
    Add-Content -Path $PROFILE -Value $lines
    Write-Host "installed: $PROFILE"
}
