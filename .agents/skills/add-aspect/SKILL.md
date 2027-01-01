---
name: add-aspect
description: Add a feature to this nix-config as a den aspect - a program, service, app, language toolchain or system setting. Use when asked to install, enable or configure something on macbook or ideapad, or to move configuration into its own aspect.
---

# Add an aspect

1. **Find the owner.** Search `modules/den/aspects/` for the program first; extend an existing aspect rather than adding a second one. Otherwise pick the namespace folder that fits (`apps`, `dev`, `langs`, `services`, `shell`, …). A new namespace is a new folder and needs nothing else.

2. **Write `modules/den/aspects/<namespace>/<name>.nix`.** Use `<name>/default.nix` with a `_files/` folder when the aspect ships plain files. Include only the keys you need:

   ```nix
   { inputs, lib, ... }:
   {
     flake-file.inputs.foo.url = "github:owner/foo";

     services.foo = {
       settings.port = lib.mkOption {
         type = lib.types.port;
         default = 8080;
         description = "Port that foo listens on.";
       };

       persist.directories = [ "/var/lib/foo" ];
       webApps =
         { host, ... }:
         {
           name = "foo";
           inherit (host.settings.services.foo) port;
         };

       nixos =
         { host, ... }:
         {
           imports = [ inputs.foo.nixosModules.default ];
           services.foo.port = host.settings.services.foo.port;
         };

       homeManager =
         { pkgs, ... }:
         {
           home.packages = [ pkgs.foo ];
         };
     };
   }
   ```

   - Class keys: `nixos`, `darwin`, `os` (both), `homeManager`.
   - Prefer the Home Manager or system module's options over writing files by hand. Check option names against the installed version.
   - Read `modules/den/schema/attributes.nix` for the attributes and their shapes. Copy the form from an aspect that already emits the one you need.
   - On `ideapad`, state that must survive a reboot needs `persist` (backed up) or `cache` (not backed up).
   - A secret is declared as `security.nix-secrets.secrets."<group>/<name>" = { };` and read through its `.path`. Stop there: I create the value.
   - If it needs a new flake input, follow the `add-flake-input` skill.

3. **Include it.** Add `<namespace>.<name>` to `includes` in the host (`modules/den/hosts/<host>/default.nix`), the user (`modules/den/users/devastion.nix`), or `modules/den/defaults.nix`, and add the namespace to that module's arguments. Hosts that include `<namespace>._` get it automatically. Set per-host values under the host's `settings.<namespace>.<name>`.

4. **Check.** `git add` the new files, then `just fmt` and `just check`. Report which hosts were built and which were not.
