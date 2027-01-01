{ lib, ... }:
{
  ai.guards.homeManager =
    { config, ... }:
    let
      homeDir = config.home.homeDirectory;
      xdgConfig = config.xdg.configHome;
      xdgData = config.xdg.dataHome;

      secretFiles = [
        "/etc/sops-nix-key"
        "/private/etc/sops-nix-key"
        "${homeDir}/.netrc"
        "${homeDir}/.git-credentials"
      ];
      systemSecretDirs = [
        "/run/nix-secrets"
        "/run/nix-secrets.d"
        "/private/var/run/nix-secrets"
        "/private/var/run/nix-secrets.d"
      ];
      userSecretDirs = [
        "${homeDir}/.ssh"
        "${xdgConfig}/sops/age"
        "${xdgConfig}/nix-secrets"
        "${xdgData}/gnupg"
        "${homeDir}/.gnupg"
        "${xdgConfig}/rclone"
        "${homeDir}/.aws"
        "${homeDir}/.kube"
      ];

      agentAuthFiles = {
        claude = [
          "${xdgConfig}/claude/.credentials.json"
          "${homeDir}/.claude/.credentials.json"
        ];
        codex = [ "${xdgConfig}/codex/auth.json" ];
        pi = [ "${xdgConfig}/pi/agent/auth.json" ];
        antigravity = [
          "${xdgConfig}/gemini/oauth_creds.json"
          "${xdgConfig}/gemini/google_accounts.json"
          "${xdgConfig}/gemini/antigravity/mcp_oauth_tokens.json"
        ];
      };
      loginFilesOfOthers = self: lib.concatLists (lib.attrValues (removeAttrs agentAuthFiles [ self ]));
      loginFiles = lib.concatLists (lib.attrValues agentAuthFiles);

      githubLogin = "${xdgConfig}/gh/hosts.yml";
      credentialFiles = [
        githubLogin
        "${xdgConfig}/pnpm/rc"
        "${xdgConfig}/npm/npmrc"
        "${homeDir}/.npmrc"
        "${xdgConfig}/nix/access-tokens.conf"
        "${xdgConfig}/docker/config.json"
      ];
      credentialDirs = [ "${xdgConfig}/gws" ];

      vitePlusEnv = "${xdgConfig}/vite-plus/env";

      workspaceCertificates = [
        "*.key"
        "*.pem"
      ];
      workspaceSecretFiles = [
        ".env"
        ".env.*"
        "auth.json"
        "secrets/*.yaml"
        "*.age"
        "*.p12"
        "*.pfx"
      ];
      workspaceSecrets = workspaceSecretFiles ++ workspaceCertificates;

      flagOrders =
        letters:
        [ "" ]
        ++ lib.concatMap (
          letter: map (rest: letter + rest) (flagOrders (lib.remove letter letters))
        ) letters;
      rmOtherFlags = map (letters: "-${letters}") (
        lib.remove "" (flagOrders [
          "f"
          "i"
          "v"
        ])
      );
      rmRecursiveFlags = [
        "--recursive"
      ]
      ++
        lib.concatMap
          (
            r:
            map (letters: "-${letters}") (
              lib.filter (lib.hasInfix r) (flagOrders [
                r
                "f"
                "i"
                "v"
              ])
            )
          )
          [
            "r"
            "R"
          ];

      spellings = lib.foldl' (
        starts: word: lib.concatMap (start: map (choice: start ++ [ choice ]) (lib.toList word)) starts
      ) [ [ ] ];
      prefix =
        words:
        let
          commands = map (lib.concatStringsSep " ") (spellings words);
        in
        {
          antigravity = commands;
          claude = lib.concatMap (command: [
            command
            "${command} *"
          ]) commands;
          codex = builtins.toJSON words;
        };
      prefixAfterOptions =
        words:
        let
          program = lib.head words;
          direct = prefix words;
          rest = prefix (lib.tail words);
        in
        direct
        // {
          antigravity =
            direct.antigravity
            ++ lib.concatMap (command: [
              "regex:${program} -.* ${command}"
              "regex:${program} -.* .* ${command}"
            ]) rest.antigravity;
          claude = direct.claude ++ map (command: "${program} -* ${command}") rest.claude;
        };

      askFirst = [
        (prefixAfterOptions [
          "git"
          [
            "push"
            "please"
            "undo-push"
            "retag"
          ]
        ])
        (prefixAfterOptions [
          "wt"
          [
            "merge"
            "up"
          ]
        ])
        (prefixAfterOptions [
          "wt"
          "step"
          [
            "push"
            "prune"
          ]
        ])
        (prefixAfterOptions [
          "wt"
          "config"
          "approvals"
        ])
        {
          antigravity = map (start: "regex:${start} (-D|-f|--force.*)") [
            "wt remove"
            "wt remove .*"
            "wt remove .* .*"
            "wt -.* remove"
            "wt -.* remove .*"
            "wt -.* .* remove"
            "wt -.* .* remove .*"
          ];
          claude =
            lib.concatMap
              (
                flag:
                lib.concatMap
                  (start: [
                    "${start} ${flag}*"
                    "${start} * ${flag}*"
                  ])
                  [
                    "wt remove"
                    "wt -* remove"
                  ]
              )
              [
                "-D"
                "-f"
                "--force"
              ];
          codex = ''["wt", "remove", ["-D", "-f", "--force-delete", "--force"]]'';
        }
        (prefix [
          [
            "gws"
            "nix-secrets"
            "sudo"
            "sops"
            "ssh"
          ]
        ])
        (prefix [
          "gh"
          "auth"
        ])
        (prefix [
          "just"
          [
            "secrets"
            "switch"
          ]
        ])
        (prefix [
          "nix"
          "run"
          ".#secrets"
        ])
        (prefix [
          [
            "nixos-rebuild"
            "darwin-rebuild"
          ]
          "switch"
        ])
        (
          prefix [
            "nh"
            [
              "os"
              "darwin"
              "home"
            ]
            "switch"
          ]
          // {
            claude = [
              "nh * switch"
              "nh * switch *"
            ];
          }
        )
        {
          antigravity = map (start: "regex:${start} (-[a-zA-Z]*[rR][a-zA-Z]*|--recursive)") [
            "rm"
            "rm .*"
            "rm .* .*"
          ];
          claude =
            lib.concatMap (r: map (start: "rm ${start}${r}*") ([ "-" ] ++ rmOtherFlags) ++ [ "rm * -${r}*" ]) [
              "r"
              "R"
            ]
            ++ [ "rm *--recursive*" ];
          codex = [
            ''["rm", ${builtins.toJSON rmRecursiveFlags}]''
            ''["rm", ${
              builtins.toJSON (
                rmOtherFlags
                ++ [
                  "--force"
                  "--verbose"
                ]
              )
            }, ${builtins.toJSON rmRecursiveFlags}]''
          ];
        }
      ];

      secretDirs = userSecretDirs ++ systemSecretDirs;
    in
    {
      _module.args.agentGuards = {
        inherit
          askFirst
          credentialDirs
          credentialFiles
          githubLogin
          loginFiles
          loginFilesOfOthers
          secretDirs
          secretFiles
          systemSecretDirs
          userSecretDirs
          vitePlusEnv
          workspaceSecretFiles
          workspaceSecrets
          ;
      };
    };
}
