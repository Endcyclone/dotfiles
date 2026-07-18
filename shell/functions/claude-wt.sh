# worktreeを選んで `claude -w <worktree-name>` を起動するラッパー（bash/zsh共通）
# 引数なしの場合はfzfでworktree(+対応するopen PR)を選択できる
# 先頭の引数がPR番号/URL/#番号の形式ならそれを対応するworktreeの解決に使う
# それ以外の引数(オプション類)はすべてそのまま `claude` に渡す
# カレントディレクトリがgitリポジトリ(メインworktreeでもリンクworktreeでも可)内である必要がある
# 使い方:
#   claude-wt                        # fzfで選択
#   claude-wt <PR番号|URL>           # 直接指定
#   claude-wt <PR番号|URL> --model opus  # 直接指定 + claudeへのオプション
#   claude-wt --model opus           # fzfで選択 + claudeへのオプション
claude-wt() {
  if ! git rev-parse --is-inside-work-tree &>/dev/null; then
    echo "gitリポジトリ内で実行してください" >&2
    return 1
  fi

  local pr=""
  if [[ "$1" =~ ^[0-9]+$ || "$1" =~ ^# || "$1" == http://* || "$1" == https://* ]]; then
    pr="$1"
    shift
  fi

  local worktree_name

  if [[ -n "$pr" ]]; then
    local branch
    branch=$(gh pr view "$pr" --json headRefName -q .headRefName) || return 1

    local worktree_path
    worktree_path=$(git worktree list --porcelain | awk -v b="refs/heads/$branch" '
      /^worktree / { path = $2 }
      /^branch /   { if ($2 == b) print path }
    ')

    if [[ -z "$worktree_path" ]]; then
      echo "ブランチ '$branch' に対応するworktreeが見つかりません（git worktree list で確認してください）" >&2
      return 1
    fi

    worktree_name="${worktree_path##*/}"
    echo "PR #$pr -> $branch -> $worktree_name"
  else
    if ! command -v fzf &>/dev/null; then
      echo "fzfが必要です。インストールするか claude-wt <PR番号 | PR URL> で直接指定してください" >&2
      return 1
    fi

    # メインworktreeのパス(git-common-dirの親)は選択肢から除外する
    local main_path
    main_path="$(dirname "$(git rev-parse --path-format=absolute --git-common-dir)")"

    # branch -> "#番号 タイトル" のマップをopen PR一覧から1回のAPI呼び出しで作成
    local -A pr_labels
    while IFS=$'\t' read -r b label; do
      pr_labels[$b]="$label"
    done < <(gh pr list --state open --json number,title,headRefName \
      -q '.[] | "\(.headRefName)\t#\(.number) \(.title)"' 2>/dev/null)

    local selection
    selection=$(git worktree list --porcelain | awk -v main="$main_path" '
      /^worktree / { path = substr($0, 10) }
      /^branch refs\/heads\// {
        branch = substr($0, 19)
        if (path != main) print path "\t" branch
      }
    ' | while IFS=$'\t' read -r path branch; do
      printf '%s\t%s\t%s\n' "${pr_labels[$branch]:-(PRなし)}" "$branch" "${path##*/}"
    done | fzf --delimiter=$'\t' --height=50% --border \
      --preview='git log --oneline -8 {2}' --preview-window=down:8:wrap \
      --prompt="worktree選択: ")

    if [[ -z "$selection" ]]; then
      return 1
    fi
    worktree_name="${selection##*$'\t'}"
  fi

  claude -w "$worktree_name" "$@"
}
