# repo-sessions

Select a repo from `$HOME/repos` and attach via zmx with tools.

## 使用方法

```bash
# listでrepo一覧出力
nix run ~/repos/repo-sessions#repo-sessions -- --list

# 特定repoで起動（--repo必須）
nix run ~/repos/repo-sessions#repo-sessions -- --repo myrepo

# 特定sessionで起動
nix run ~/repos/repo-sessions#repo-sessions -- --repo myrepo --session custom-session

# tool指定（lazygit）
nix run ~/repos/repo-sessions#repo-sessions -- --repo myrepo --tool lazygit

# tool指定（opencode）
nix run ~/repos/repo-sessions#repo-sessions -- --repo myrepo --tool opencode

# ensure mode（全repoのsessionを事前生成）
nix run ~/repos/repo-sessions#repo-sessions -- --ensure

# ensure + prefix（session名にprefixを付けて生成）
nix run ~/repos/repo-sessions#repo-sessions -- --ensure --session-prefix prod
```

## オプション

```bash
--help             ヘルプ表示
--list             利用可能なrepoを一覧表示
--repo             特定repoを指定（必須）
--session          session名を指定（デフォルト: repo basename）
--tool             起動ツール（lazygit, opencode）
--ensure           全repoのsessionを事前生成（非対話）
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

