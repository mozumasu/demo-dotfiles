{
  config,
  lib,
  pkgs,
  ...
}:
let
  # Dia にパッチを当てて設定を足す非公式のツール (https://github.com/JaceThings/DiaTweaks)
  # パッチを当てた Dia は自分の Mac で署名し直され、hardened runtime が外れ、Dia 本体の自動更新が止まる
  # 上流のコードを確かめずに入れないよう、タグとハッシュで固定する
  version = "v1.2.3";
  src = pkgs.fetchFromGitHub {
    owner = "JaceThings";
    repo = "DiaTweaks";
    rev = version;
    hash = "sha256-XK5Chz1g00qK+FwGkbI1usUpZmQgGUX5xvSWyFm8Suc=";
  };
in
{
  # install.sh は自分のフォルダの中でビルドするので、読み取り専用の nix store ではなく書き込める場所にコピーして実行する
  # install.sh は Dia を終了して開き直すので、固定したバージョンが変わったときと、まだ入っていないときだけ実行する
  # Dia は homebrew の cask で入れ、nix-darwin の homebrew の反映は home-manager より先に走る
  home.activation.diaTweaks = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    DIATWEAKS_DIR="${config.xdg.dataHome}/diatweaks"
    DIAPATCH_BIN="$HOME/Library/Application Support/DiaPatches/bin/diapatch"
    if [ ! -d /Applications/Dia.app ]; then
      echo "DiaTweaks: /Applications/Dia.app がないので入れない"
    elif [ "$(cat "$DIATWEAKS_DIR/.nix-source" 2>/dev/null)" != "${src}" ] || [ ! -x "$DIAPATCH_BIN" ]; then
      run rm -rf "$DIATWEAKS_DIR"
      run mkdir -p "$(dirname "$DIATWEAKS_DIR")"
      run cp -R "${src}" "$DIATWEAKS_DIR"
      run chmod -R u+w "$DIATWEAKS_DIR"
      # diatweaks コマンドのビルドに Rust を使う。nix の rustc は libiconv を自分では見つけないので場所を渡す
      # make や codesign などは Xcode の Command Line Tools のものを使う
      if PATH="${pkgs.cargo}/bin:${pkgs.rustc}/bin:/usr/bin:/bin:/usr/sbin:/sbin:/opt/homebrew/bin" \
        LIBRARY_PATH="${pkgs.libiconv}/lib" \
        run "$DIATWEAKS_DIR/install.sh" -y; then
        run sh -c 'echo "$1" > "$2/.nix-source"' _ "${src}" "$DIATWEAKS_DIR"
      else
        # 反映全体は止めず、次の反映でもう一度試す
        echo "DiaTweaks: install.sh が失敗した。$DIATWEAKS_DIR/install.sh を手で実行して原因を確かめる" >&2
      fi
    fi
  '';
}
