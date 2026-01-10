# repo-sessions

Select a repo from `$HOME/repos` and attach via zmx with tools.

## 使用方法

```bash
# 起動（repo選択 → fzf）
nix run ~/repos/repo-sessions#repo-sessions

# 特定sessionで起動
nix run ~/repos/repo-sessions#repo-sessions -- --session myrepo

# tool指定（lazygit）
nix run ~/repos/repo-sessions#repo-sessions -- --tool lazygit --session myrepo

# tool指定（opencode）
nix run ~/repos/repo-sessions#repo-sessions -- --tool opencode --session myrepo

# ensure mode（全repoのsessionを事前生成）
nix run ~/repos/repo-sessions#repo-sessions -- --ensure

# ensure + prefix（session名にprefixを付けて生成）
nix run ~/repos/repo-sessions#repo-sessions -- --ensure --session-prefix prod
```

## オプション

```bash
--help             ヘルプ表示
--session          session名を指定（デフォルト: repo basename）
--tool             起動ツール（lazygit, opencode）
--ensure           全repoのsessionを事前生成（非対話）
--repo             fzfをスキップして特定repoを指定
--session-prefix   session名にprefixを付与
```

## 環境変数

```bash
RS_REPO_ROOT  repo探索ルート（デフォルト: $HOME/repos）
ZMX_BIN       zmxバイナリのパス（デフォルト: PATHからzmx）
```

## 実行時の要件

**注意**: 実行時には `zmx` が PATH に含まれている必要があります（zmx attach / run を使用するため）。

テストは mock-zmx を使用して軽量に実行可能です（zmx fetch なし）。

## 構成

- `flake.nix`: app-repo-sessions + 8テスト
- `bin/repo-sessions`: CLI実装

## 断言コマンド

```bash
# apps-wireup: --help が Usage を表示するか検証
nix build .#checks.x86_64-linux.apps-wireup

# bb-red-session-attach: zmx attach が呼ばれるか検証
nix build .#checks.x86_64-linux.bb-red-session-attach

# bb-red-tool-lazygit: cd <repo> && lazygit が含まれるか検証
nix build .#checks.x86_64-linux.bb-red-tool-lazygit

# bb-red-tool-opencode: opencode <repo> が含まれるか検証
nix build .#checks.x86_64-linux.bb-red-tool-opencode

# ensure-precreates-sessions: --ensureでrun呼ぶ/attach呼ばない検証
nix build .#checks.x86_64-linux.ensure-precreates-sessions

# ensure-no-fzf: --ensureでfzfが呼ばれない検証
nix build .#checks.x86_64-linux.ensure-no-fzf

# ensure-applies-session-prefix: --session-prefixでprefixが適用される検証
nix build .#checks.x86_64-linux.ensure-applies-session-prefix

# failfast-when-zmx-run-missing: zmx run非対応時failfast検証
nix build .#checks.x86_64-linux.failfast-when-zmx-run-missing
```
