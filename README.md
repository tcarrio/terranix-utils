# terranix-utils

Shared nix scaffolding for **unpublished** Terraform/OpenTofu provider
flakes. A provider repo takes an input on this flake and gets, without
copy-paste:

- `lib.mkMirror pkgs { registryPath, version, drv, pname }` — the tofu
  `filesystem_mirror` tree consumers point `tofu init` at (registry
  404s otherwise). Versioned path = `init -upgrade` picks up bumps.
- `lib.mkTerranixModules { localName, source, version ? null }` —
  exports `terranixModules.default` (ready module: sets
  `terraform.required_providers.<localName>`) plus `terranixModules.mk`
  (overridable factory). Pass `version` to pin from the provider
  flake's own version; omit it for fork-of-registry providers.
- `lib.tofuPlatform` — nixpkgs system → tofu platform token.

Consumer side (the eru shape): stacks import
`inputs.<provider>.terranixModules.default`; the machine's tofu CLI
config references `inputs.<provider>.packages.${system}.mirror`.
Nothing here installs binaries — installation method is per-machine
CLI config, inherently consumer-side.

## Usage sketch (provider flake)

```nix
inputs.terranix-utils.url = "github:tcarrio/terranix-utils";

outputs = { self, nixpkgs, terranix-utils }: let
  version = "0.2.0";
in {
  packages = forAllSystems (pkgs: rec {
    terraform-provider-mine = pkgs.buildGoModule { /* ... */ };
    default = terraform-provider-mine;
    mirror = terranix-utils.lib.mkMirror pkgs {
      registryPath = "tcarrio/mine";
      inherit version;
      drv = terraform-provider-mine;
      pname = "terraform-provider-mine";
    };
  });
  terranixModules = terranix-utils.lib.mkTerranixModules {
    localName = "mine";
    source = "tcarrio/mine";
    inherit version;
  };
};
```
