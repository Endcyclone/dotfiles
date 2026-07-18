# worktreeを選んで `claude -w <worktree-name>` を起動するラッパー（PowerShell版）
# shell/functions/claude-wt.sh (bash/zsh) と対応する実装
# 引数なしの場合はfzfでworktree(+対応するopen PR)を選択できる
# 先頭の引数がPR番号/URL/#番号の形式ならそれを対応するworktreeの解決に使う
# それ以外の引数(オプション類)はすべてそのまま `claude` に渡す
# カレントディレクトリがgitリポジトリ(メインworktreeでもリンクworktreeでも可)内である必要がある
# 使い方:
#   claude-wt                        # fzfで選択
#   claude-wt <PR番号|URL>           # 直接指定
#   claude-wt <PR番号|URL> --model opus  # 直接指定 + claudeへのオプション
#   claude-wt --model opus           # fzfで選択 + claudeへのオプション
function claude-wt {
    param(
        [Parameter(ValueFromRemainingArguments = $true)]
        [string[]]$RawArgs
    )

    git rev-parse --is-inside-work-tree *> $null
    if ($LASTEXITCODE -ne 0) {
        Write-Error "gitリポジトリ内で実行してください"
        return
    }

    $pr = $null
    $rest = $RawArgs
    if ($RawArgs.Count -gt 0 -and ($RawArgs[0] -match '^[0-9]+$' -or $RawArgs[0] -match '^#' -or $RawArgs[0] -match '^https?://')) {
        $pr = $RawArgs[0]
        $rest = if ($RawArgs.Count -gt 1) { $RawArgs[1..($RawArgs.Count - 1)] } else { @() }
    }

    if ($pr) {
        $branch = gh pr view $pr --json headRefName -q .headRefName
        if ($LASTEXITCODE -ne 0 -or -not $branch) { return }

        $worktreePath = $null
        $currentPath = $null
        foreach ($line in (git worktree list --porcelain)) {
            if ($line -like 'worktree *') {
                $currentPath = $line.Substring(9)
            } elseif ($line -eq "branch refs/heads/$branch") {
                $worktreePath = $currentPath
            }
        }

        if (-not $worktreePath) {
            Write-Error "ブランチ '$branch' に対応するworktreeが見つかりません（git worktree list で確認してください）"
            return
        }

        $worktreeName = Split-Path -Leaf $worktreePath
        Write-Host "PR #$pr -> $branch -> $worktreeName"
    } else {
        if (-not (Get-Command fzf -ErrorAction SilentlyContinue)) {
            Write-Error "fzfが必要です。インストールするか claude-wt <PR番号 | PR URL> で直接指定してください"
            return
        }

        # メインworktreeのパス(git-common-dirの親)は選択肢から除外する
        $mainPath = Split-Path -Parent (git rev-parse --path-format=absolute --git-common-dir)

        # branch -> "#番号 タイトル" のマップをopen PR一覧から1回のAPI呼び出しで作成
        $prLabels = @{}
        $prJson = gh pr list --state open --json number,title,headRefName 2>$null | ConvertFrom-Json
        foreach ($p in $prJson) {
            $prLabels[$p.headRefName] = "#$($p.number) $($p.title)"
        }

        $rows = @()
        $currentPath = $null
        foreach ($line in (git worktree list --porcelain)) {
            if ($line -like 'worktree *') {
                $currentPath = $line.Substring(9)
            } elseif ($line -like 'branch refs/heads/*') {
                $branch = $line.Substring(18)
                if ($currentPath -ne $mainPath) {
                    $label = if ($prLabels.ContainsKey($branch)) { $prLabels[$branch] } else { "(PRなし)" }
                    $worktreeName = Split-Path -Leaf $currentPath
                    $rows += "$label`t$branch`t$worktreeName"
                }
            }
        }

        $selection = $rows | fzf --delimiter="`t" --height=50% --border `
            --preview='git log --oneline -8 {2}' --preview-window=down:8:wrap `
            --prompt="worktree選択: "

        if (-not $selection) { return }
        $worktreeName = ($selection -split "`t")[-1]
    }

    claude -w $worktreeName @rest
}
