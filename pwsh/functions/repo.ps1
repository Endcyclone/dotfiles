# 出典: https://zenn.dev/inovue/articles/gh-ghq-fzf-repository-management
# shell/functions/repo.sh (bash/zsh) と対応するPowerShell版
function repo {
    param(
        [Parameter(ValueFromRemainingArguments = $true)]
        [string[]]$RawArgs
    )

    $action = if ($RawArgs.Count -gt 0) { $RawArgs[0] } else { "list" }
    $arg2 = if ($RawArgs.Count -gt 1) { $RawArgs[1] } else { $null }

    switch ($action) {
        { $_ -in "list", "l" } {
            # List all repositories with fzf selection
            $selected = ghq list | fzf --height=50% --border --preview="echo {}" --preview-window=down:3:wrap
            if ($selected) {
                Write-Host "Selected: $selected"
                Write-Host "Path: $(Join-Path (ghq root) $selected)"
            }
        }
        { $_ -in "cd", "c" } {
            # Change directory to selected repository
            $selected = ghq list | fzf --height=50% --border --preview="echo {}" --preview-window=down:3:wrap
            if ($selected) {
                Set-Location (Join-Path (ghq root) $selected)
            }
        }
        { $_ -in "remove", "rm", "r" } {
            # Remove selected repository
            $selected = ghq list | fzf --height=50% --border --preview="echo {}" --preview-window=down:3:wrap --prompt="Select repository to remove: "
            if ($selected) {
                $confirm = Read-Host "Are you sure you want to remove $selected? [y/N]"
                if ($confirm -match '^[Yy]$') {
                    Remove-Item -Recurse -Force (Join-Path (ghq root) $selected)
                    Write-Host "Removed: $selected"
                } else {
                    Write-Host "Cancelled"
                }
            }
        }
        { $_ -in "get", "g" } {
            # Clone/get a new repository
            if (-not $arg2) {
                # Interactive mode: show remote repositories via gh + fzf
                $selected = gh repo list --limit 100 --json nameWithOwner --jq '.[].nameWithOwner' | fzf --height=50% --border --preview="gh repo view {} --json description,url,pushedAt --template '{{.description}}`n{{.url}}`nLast updated: {{.pushedAt}}'" --preview-window=down:5:wrap --prompt="Select repository to clone: "
                if ($selected) {
                    ghq get "github.com/$selected"
                }
            } else {
                ghq get $arg2
            }
        }
        { $_ -in "create", "new", "n" } {
            # Create a new repository directory
            if (-not $arg2) {
                Write-Host "Usage: repo create <repository_path>"
                Write-Host "Example: repo create github.com/user/new-repo"
                return
            }
            $repoPath = Join-Path (ghq root) $arg2
            New-Item -ItemType Directory -Path $repoPath -Force | Out-Null
            Set-Location $repoPath
            git init
            Write-Host "Created and initialized: $arg2"
        }
        { $_ -in "open", "o" } {
            # Open repository in editor (default: code)
            $editor = if ($arg2) { $arg2 } else { "code" }
            $selected = ghq list | fzf --height=50% --border --preview="echo {}" --preview-window=down:3:wrap
            if ($selected) {
                $repoPath = Join-Path (ghq root) $selected
                if (Get-Command $editor -ErrorAction SilentlyContinue) {
                    & $editor $repoPath
                } else {
                    Write-Host "Editor '$editor' not found. Trying fallback editors..."
                    if (Get-Command code -ErrorAction SilentlyContinue) {
                        & code $repoPath
                    } elseif (Get-Command vim -ErrorAction SilentlyContinue) {
                        & vim $repoPath
                    } else {
                        Write-Host "No suitable editor found (code, vim)"
                    }
                }
            }
        }
        default {
            Write-Host @"
Repository management with ghq and fzf

Usage: repo <command> [args]

Commands:
  list, l         List repositories with fzf selection
  cd, c           Change directory to selected repository
  remove, rm, r   Remove selected repository (with confirmation)
  get, g [url]    Clone repository (interactive if no url)
  create, new, n  Create and initialize a new repository
  open, o [editor] Open repository in editor (default: code)
  help, h         Show this help message

Examples:
  repo                    # List repositories
  repo cd                 # Change to selected repository
  repo get                # Interactive repository selection
  repo get github.com/user/repo
  repo create github.com/user/new-repo
  repo remove             # Remove selected repository
  repo open               # Open repository in code (default)
  repo open vim           # Open repository in vim
  repo open nvim          # Open repository in neovim

Requirements: ghq, fzf, git, gh (for interactive get)
"@
        }
    }
}
