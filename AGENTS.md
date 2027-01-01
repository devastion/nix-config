# nix-config

Nix configuration for two machines: `macbook` (aarch64-darwin, nix-darwin) and `ideapad` (x86_64-linux, NixOS). Both use Home Manager as a system module. The flake is built with flake-parts and [den](https://github.com/denful/den).

## Layout

- `modules/` — every `.nix` file here is a flake-parts module, imported automatically by import-tree. Paths containing `/_` are skipped, so `_files/` folders hold plain files (Lua, zsh) that aspects link or read.
- `modules/flake/` — flake outputs: checks, dev shell, formatter, the `secrets` app.
- `modules/den/defaults.nix` — what every host and user gets, and the host policy.
- `modules/den/schema/` — options of hosts and users, and the attributes that aspects exchange.
- `modules/den/aspects/<namespace>/` — the features. Each folder is a den namespace.
- `modules/den/hosts/<name>/` — a host's entity, its aspects, and its encrypted secrets.
- `modules/den/users/` — users and the aspects they include everywhere.
- `packages/<name>/package.nix` — packages, exposed as `packages.<system>.<name>`.

## Generated and protected files

- `flake.nix` is generated. Declare an input as `flake-file.inputs.<name>` in the module that uses it, then run `just flake`. Use the `add-flake-input` skill.
- `modules/den/hosts/*/facter.json` is hardware data written by nixos-facter. Don't edit it.
- `modules/den/hosts/*/secrets/**/*.enc` are age-encrypted. Don't open, create, move or delete them. Declaring a secret in Nix is fine; I create its value.

## Conventions

- An aspect is `<namespace>.<name>`, in `aspects/<namespace>/<name>.nix` or `<name>/default.nix`. Modules take namespaces as arguments (`{ shell, git, ... }:`); `shell._` means every aspect in the namespace.
- Inside an aspect, configuration goes under a class key: `nixos`, `darwin`, `os` (both systems), `homeManager`. Class modules receive `host`, and `user` where one applies.
- A value that differs per host is an option under the aspect's `settings`, set in the host as `settings.<namespace>.<name>.<option>` and read as `host.settings.<namespace>.<name>`. Facts about the host or user themselves belong in `schema/host.nix` or `schema/user.nix`.
- Aspects don't reach into each other. They emit attributes declared in `schema/attributes.nix` (`persist`, `cache`, `backupExcludes`, `openPorts`, `webApps`, `homebrewCasks`, `treesitterParsers`, `userSecrets`, `healthProbes`), and the aspect named in the attribute's description reads them. A new aspect that writes state on `ideapad` must declare `persist` or `cache`, because `/` and `/home` are wiped on every boot.
- Hosts enforce policies strictly and deny by default (`den.schema.host` in `defaults.nix`). Read that before adding a policy, a battery or an attribute.
- An aspect is included by a host (`hosts/<name>/default.nix`), by a user (`users/devastion.nix`), or by `defaults.nix` for all hosts.
- Nix only sees files that Git tracks. `git add` a new file before evaluating.

## Checking a change

1. `just fmt`
2. `just check` — formatting, that `flake.nix` is current, and a full build of this platform's host.

`just build <host>` is the quicker loop for one host and prints the package diff. `ideapad` can't be built on the Mac without the Linux builder; say so when a change to it is unverified.

## Boundaries

These add to my personal defaults.

- Never activate: no `just switch`, `nh … switch`, or `*-rebuild switch`. I do that.
- Never run `just secrets` or `nix run .#secrets`.
- Never push. `ideapad` deploys `origin/main` by itself through comin, ten minutes after the build, and only commits signed with my key.
- Don't change `stateVersion` or `homeStateVersion`.
