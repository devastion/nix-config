---
name: add-host
description: Add a new machine (NixOS or macOS) to this nix-config, or scaffold its configuration before it is installed. Use when asked to set up, add or onboard a host.
---

# Add a host

Only the Nix side is yours. Key generation, secrets, installation and activation are mine; stop and hand over at step 5.

1. **Ask first** if not given: the name, the platform, its role (which existing host it resembles), and whether it has a checkout of this repository.

2. **Create `modules/den/hosts/<name>/default.nix`**, modelled on `macbook` (Darwin) or `ideapad` (NixOS):

   - `den.hosts.<system>.<name>` with `stateVersion` (a string such as `"27.05"` on NixOS, an integer on Darwin: use the current release, and never change it later) and `users.devastion.homeStateVersion`.
   - `den.aspects.<name>.includes` with the aspects for its role, and `"devastion@<name>"` for what the user needs only there.
   - Options are in `modules/den/schema/host.nix` and `user.nix`; per-aspect values go under `settings`.

3. **NixOS only.** Add `disk.nix` (disko layout, as `ideapad/disk.nix`) and `hardware.nix`. `facter.json` comes from the machine itself; leave `hardware.facter.reportPath` pointing at it and tell me to generate it. A host with `storage.impermanence` needs the subvolumes that aspect expects.

4. **Secrets recipient.** In `modules/den/aspects/security/nix-secrets.nix`, add the host under `recipientAliases` with a placeholder and tell me it needs the host's age public key. Don't invent a key.

5. **Hand over.** The configuration won't evaluate fully until I have:

   - generated the host's age identity and put its public key in `recipientAliases`;
   - created the secrets that its aspects declare (`just secrets <name> edit …`);
   - rekeyed existing secrets if other hosts must read them.

   List the secrets the chosen aspects declare, so I know what to create:

   ```sh
   nix eval .#nixosConfigurations.<name>.config.security.nix-secrets.secrets --apply builtins.attrNames
   ```

6. **Check** what can be checked: `just fmt`, and `nix eval .#nixosConfigurations.<name>.config.system.build.toplevel.drvPath` (or `darwinConfigurations.<name>.system.drvPath`) to prove it evaluates. Update the hosts table in `README.md`.
