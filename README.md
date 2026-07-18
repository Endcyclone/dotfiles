# dotfiles

個人用のシェル関数などを複数マシン（zsh / bash / PowerShell）で共有するためのリポジトリ。

```
shell/functions/*.sh   bash・zsh共通の関数
pwsh/functions/*.ps1   PowerShell版（shell/functions と同名で対応）
install/install.sh     ~/.zshrc, ~/.bashrc にローダーを追記（冪等）
install/install.ps1    $PROFILE にローダーを追記（冪等）
```

## セットアップ

### macOS / Linux / WSL (bash, zsh)

```sh
ghq get https://github.com/Endcyclone/dotfiles
bash "$(ghq root)/github.com/Endcyclone/dotfiles/install/install.sh"
# 新しいシェルを開くか、~/.zshrc / ~/.bashrc を再読み込み
```

### Windows (PowerShell)

```powershell
git clone https://github.com/Endcyclone/dotfiles.git
pwsh -File dotfiles\install\install.ps1
# 新しいセッションを開くか、$PROFILE を再読み込み
```

## 関数を追加するとき

`shell/functions/<name>.sh` を追加すれば自動的に読み込まれる。PowerShellでも使いたい場合は同名で `pwsh/functions/<name>.ps1` を用意する（実装はシェル間で共有できないため個別に書く）。
