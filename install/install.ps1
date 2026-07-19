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

# $PROFILE に mise/config.toml をグローバル設定として指すよう追記する（冪等）
$MiseMarkerStart = "# >>> dotfiles (Endcyclone/dotfiles): mise global config >>>"
$MiseMarkerEnd   = "# <<< dotfiles (Endcyclone/dotfiles): mise global config <<<"

$content = Get-Content $PROFILE -Raw -ErrorAction SilentlyContinue
if ($content -and $content.Contains($MiseMarkerStart)) {
    Write-Host "already installed: $PROFILE (mise)"
} else {
    $miseConfigFile = Join-Path $DotfilesDir "mise" | Join-Path -ChildPath "config.toml"
    $lines = @(
        ""
        $MiseMarkerStart
        "`$env:MISE_GLOBAL_CONFIG_FILE = `"$miseConfigFile`""
        $MiseMarkerEnd
    )
    Add-Content -Path $PROFILE -Value $lines
    Write-Host "installed: $PROFILE (mise)"
}

# ~/.gitconfig に git/aliases.gitconfig を include させる（冪等）
$GitAliasesFile = Join-Path $DotfilesDir "git" | Join-Path -ChildPath "aliases.gitconfig"
$existingIncludes = git config --global --get-all include.path 2>$null
if ($existingIncludes -contains $GitAliasesFile) {
    Write-Host "already installed: git include.path ($GitAliasesFile)"
} else {
    git config --global --add include.path $GitAliasesFile
    Write-Host "installed: git include.path ($GitAliasesFile)"
}
