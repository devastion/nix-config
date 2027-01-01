host := `hostname -s`
nh := if os() == "macos" { "nh darwin" } else { "nh os" }

[private]
default:
    @just --list

# Format every file with treefmt
fmt:
    nix fmt

# Check formatting and flake.nix, and build this platform's hosts
check:
    nix flake check

# Same as check, for every platform (needs a builder for the other one)
check-all:
    nix flake check --all-systems

# Build a host of this platform without activating it, and show what changes
build host=host:
    {{ nh }} build . --hostname {{ host }}

# Build and activate this machine's configuration
switch:
    {{ nh }} switch .

# Regenerate flake.nix from the flake-file.inputs in modules/
flake:
    nix run .#write-flake

# Update flake.lock: every input, or only the ones named
update *inputs:
    nix flake update {{ inputs }}

# Edit or rekey a host's secrets: just secrets macbook edit api_keys/exa
secrets host *args:
    nix run .#secrets -- {{ host }} {{ args }}
