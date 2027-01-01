---
name: update-inputs
description: Update this nix-config's flake.lock, all inputs or selected ones, and report what changes on each host. Use when asked to update, bump or upgrade nixpkgs, den, home-manager or any other input, or to investigate a breakage after an update.
---

# Update inputs

1. **Update.** `just update` for everything, or `just update nixpkgs home-manager` for some. Two inputs are pinned to a tag in their URL and don't move with this: `lanzaboote` and `nix-secrets`. To bump one, change the tag in its `flake-file.inputs` declaration, run `just flake`, then `just update <name>`. Bump those only when asked, one at a time, and read the upstream release notes first: they guard boot and secrets.

2. **Build.** `just build` for this machine; it prints the package diff. Then `just check`. `ideapad` builds on the Mac only through the Linux builder; if it isn't available, say the NixOS side is unverified.

3. **When something breaks**, find which input did it before changing code: `git diff flake.lock` shows the old and new revisions. Look up the renamed or removed option in the current upstream documentation (context7), and fix the configuration at the aspect that owns it. If the fix isn't small, stop and report the input, the change and the options: hold that input back, or adapt the configuration. Don't discard the update yourself.

4. **Report.** The inputs that moved, with old and new dates; notable version changes from the diff (kernel, systemd, Nix, Neovim, desktop apps); evaluation warnings that are new; what was and wasn't built.

5. **Commit** `flake.lock` (and `flake.nix` if a tag changed) on a branch, by itself. Don't push: a push to `main` deploys `ideapad`.
