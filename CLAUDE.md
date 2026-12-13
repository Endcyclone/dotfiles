# dotfiles

個人用のシェル関数などを複数マシン（zsh / bash / PowerShell）で共有するためのリポジトリ。
詳細な導入手順は [README.md](./README.md) を参照。

## ディレクトリ構成

- `shell/functions/*.sh` — bash・zsh共通の関数。各マシンの `.zshrc` / `.bashrc` 末尾のローダー（`install.sh` が追記）が全ファイルを自動 `source` する
- `pwsh/functions/*.ps1` — PowerShell版。`shell/functions` と同名のファイルで対応させる（実装はシェル間で共有できないため個別に書く）
- `git/aliases.gitconfig` — git aliasの定義（`[alias]` セクションのみ）。`install.sh` / `install.ps1` が `git config --global --add include.path` でこのファイルを `~/.gitconfig` に include させる（冪等）。`user.email` など個人情報系の設定はこのリポジトリで管理せず、各マシンの `~/.gitconfig` 本体に残す
- `mise/config.toml` — mise（ツールバージョンマネージャ）のグローバル設定。`[tools]` で新しいマシンのオンボーディングで揃えたいCLIツール一覧を、`[settings]` でmise自体の設定を管理する。`install.sh` / `install.ps1` が環境変数 `MISE_GLOBAL_CONFIG_FILE` でこのファイルをmiseのグローバル設定として指すようにする（冪等）。mise自体のインストールはこのリポジトリの管轄外
- `install/install.sh` — `~/.zshrc` と `~/.bashrc` にローダーブロックを追記し、`~/.gitconfig` に `git/aliases.gitconfig` を include させ、`MISE_GLOBAL_CONFIG_FILE` で `mise/config.toml` を指すようにする（冪等）
- `install/install.ps1` — `$PROFILE` にローダーブロックを追記し、`~/.gitconfig` に `git/aliases.gitconfig` を include させ、`MISE_GLOBAL_CONFIG_FILE` で `mise/config.toml` を指すようにする（冪等）

## 関数を追加・変更するときの注意

- **`shell/functions/*.sh` は bash と zsh の両方で動く書き方にすること**: zsh専用の展開修飾子（`${var:t}` など）は使わず、`${var##*/}` のような bash/zsh 共通の記法を使う。連想配列（`local -A`）・`=~` 正規表現・プロセス置換 `<(...)` はどちらでも動くので問題ない
- **新しい関数を追加したら、可能なら `pwsh/functions/<同名>.ps1` も用意する**: ロジックはコピーできないため個別実装になるが、ファイル名を揃えることで対応関係を明示する。PowerShell非対応の関数（Windowsで使わない/移植コストが見合わない）は無理に作らなくてよい
- **動作確認は関係する全シェルで行うこと**: このリポジトリに自動テストはないので、`bash -c '...'` / `zsh -c '...'` / `pwsh -NoProfile -Command '...'` で実際にsourceして手動でdry-run確認する。`claude` コマンドなど実行に副作用があるものを呼ぶ関数は、最終呼び出し部分を除いた内部ロジックだけを切り出して検証するとよい
- **`install.sh` / `install.ps1` はマーカーコメント（`# >>> dotfiles (Endcyclone/dotfiles): shell functions >>>` 等）で冪等性を担保している**: 編集する際はこのマーカー文字列を変更しないこと（変更すると各マシンで二重に追記されてしまう）
- パス結合は `Join-Path` （PowerShell）/ `${var##*/}` や `dirname`（bash/zsh）など、プラットフォーム非依存の書き方を使うこと。バックスラッシュ直書きはLinux上のpwshで壊れる

## git aliasを追加・変更するときの注意

- `git/aliases.gitconfig` の `[alias]` セクションに追記・編集する。`~/.gitconfig` 本体には書かない（include されているファイルに書けば全マシンに自動反映される）
- 動作確認は `git config --global --add include.path <このファイルの絶対パス>` を一時的に通してから `git <alias名>` を実行するか、`git config --file git/aliases.gitconfig --get-regexp alias` で構文を確認する

## miseで管理するツールを追加・変更するときの注意

- `mise/config.toml` の `[tools]` セクションに追記・編集する。バージョンは基本的に `"latest"` を使う（固定したい場合のみ具体的なバージョンを指定する）
- 動作確認は `MISE_GLOBAL_CONFIG_FILE=<このファイルの絶対パス> mise ls` などで一時的に読み込ませて構文・解決結果を確認する
- ツールがmiseのレジストリに存在するかは `mise registry <name>` または https://mise.jdx.dev/registry.html で事前に確認する（全てのCLIツールがmiseでカバーできるわけではない）
- `[settings]` の `idiomatic_version_file_enable_tools = ["node"]` により、`.node-version` / `.nvmrc` のあるリポジトリではその版のNodeを使う（無ければ `[tools]` の `latest`）。pnpmを使うリポジトリでは、Nodeの版ごとに一度 `corepack enable` を実行する

## 現在の関数一覧

- **`claude-wt`**（`shell/functions/claude-wt.sh`, `pwsh/functions/claude-wt.ps1`）: worktreeを選んで `claude -w <worktree-name>` を起動するラッパー
  - `claude-wt <PR番号|URL>` — 指定したPRに対応するworktreeを直接解決
  - `claude-wt` — fzfでworktree（+対応するopen PRタイトル）を選択
  - どちらも先頭のPR識別子以外の引数はすべて `claude` にそのまま渡す（例: `claude-wt 321 --model opus`）
  - `git worktree list --porcelain` と `gh pr list` / `gh pr view` を組み合わせて解決する

## Git

- コミットメッセージは日本語 + Conventional Commits（`feat:` / `fix:` / `refactor:` / `docs:` / `chore:` 等）
