# 入っていないコマンドの実行

- **MUST**: コマンドが入っていないとき（`command not found` など）は、`brew install` などで手元に入れず、nix で一時的に実行する。
  - `nix shell nixpkgs#<pkg> -c <command>`
- **MUST**: リポジトリに `mise.toml` や `.tool-versions` があり、そのコマンドのバージョンが固定されていれば、mise を nix で実行して、固定されたバージョンを使う。
  - 初回: `nix shell nixpkgs#mise -c mise install <tool>`
  - 実行: `nix shell nixpkgs#mise -c mise exec -- <command>`（`make` のように中でツールを呼ぶコマンドも、この形で実行する）
- nixpkgs のパッケージ名が分からなければ、`nix search nixpkgs <name>` で探す。
