_:
let
  files = {
    "com.neovide.neovide" = [
      "bash"
      "c"
      "conf"
      "css"
      "csv"
      "cts"
      "diff"
      "env"
      "go"
      "h"
      "ini"
      "java"
      "js"
      "json"
      "jsonc"
      "jsx"
      "lock"
      "log"
      "lua"
      "mjs"
      "mts"
      "nix"
      "patch"
      "php"
      "plist"
      "py"
      "rb"
      "rs"
      "scss"
      "sh"
      "sql"
      "swift"
      "toml"
      "ts"
      "tsv"
      "tsx"
      "txt"
      "xml"
      "yaml"
      "yml"
      "zsh"
      "com.apple.xml-property-list"
      "public.data"
      "public.make-source"
    ];
    "md.obsidian" = [ "md" ];
  };
in
{
  macos.default-apps.homeManager =
    { pkgs, ... }:
    let
      mapping = pkgs.writeText "default-apps.json" (builtins.toJSON files);
    in
    {
      home.packages = [
        (pkgs.writeShellApplication {
          name = "default-apps";
          runtimeInputs = [ pkgs.duti ];
          text = ''
            case $#:''${1-} in
              0:) check=0 ;;
              1:--check) check=1 ;;
              *)
                echo "Usage: default-apps [--check]" >&2
                exit 2
                ;;
            esac

            rows=$(/usr/bin/osascript -l JavaScript - "${mapping}" "$check" <<'JS'
            ObjC.import("AppKit");
            ObjC.import("Foundation");
            function run([mappingPath, checkFlag]) {
              const data = $.NSData.dataWithContentsOfFile(mappingPath);
              const mapping = JSON.parse($.NSString.alloc.initWithDataEncoding(data, $.NSUTF8StringEncoding).js);
              const ws = $.NSWorkspace.sharedWorkspace;
              if (checkFlag === "0") {
                const missing = Object.keys(mapping).filter((id) => ws.URLForApplicationWithBundleIdentifier(id).isNil());
                if (missing.length) {
                  for (const id of missing) $.NSFileHandle.fileHandleWithStandardError.writeData($(id + " isn't installed\n").dataUsingEncoding($.NSUTF8StringEncoding));
                  $.NSFileHandle.fileHandleWithStandardError.writeData($("No default app was changed\n").dataUsingEncoding($.NSUTF8StringEncoding));
                  $.exit(1);
                }
              }
              const utType = $.NSClassFromString("UTType");
              const seen = new Set();
              const out = [];
              for (const [app, exts] of Object.entries(mapping)) {
                for (const name of exts) {
                  const type = name.includes(".") ? name : utType.typeWithFilenameExtension(name).identifier.js;
                  if (seen.has(type)) continue;
                  seen.add(type);
                  out.push(type + "\t" + name + "\t" + app);
                }
              }
              return out.join("\n");
            }
            JS
            )

            different=0
            failed=0
            while IFS=$'\t' read -r type name app <&3; do
              current=$(duti -d "$type" 2>/dev/null) || current=nothing
              if [[ ''${current,,} == "''${app,,}" ]]; then
                continue
              fi
              different=$((different + 1))
              echo "$name ($type): $current -> $app"
              if ((!check)) && ! duti -s "$app" "$type" all; then
                failed=$((failed + 1))
              fi
            done 3<<<"$rows"

            if ((different == 0)); then
              echo "Every file type opens in its app"
            elif ((check)); then
              echo "$different file types open in another app" >&2
              exit 1
            elif ((failed)); then
              echo "$failed of $different changes failed" >&2
              exit 1
            else
              echo "Requested $different changes. Run default-apps --check once you have confirmed them."
            fi
          '';
        })
      ];
    };
}
