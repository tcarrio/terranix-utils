{
  description = "Shared scaffolding for unpublished Terraform/OpenTofu provider flakes: tofu filesystem_mirror packaging + terranix required_providers module factory";
  outputs = { self }: {
    lib = {
      # tofu platform naming: two words, underscore-separated (nixpkgs
      # system uses dashes)
      tofuPlatform = {
        "aarch64-darwin" = "darwin_arm64";
        "x86_64-darwin" = "darwin_amd64";
        "x86_64-linux" = "linux_amd64";
        "aarch64-linux" = "linux_arm64";
      };

      # filesystem_mirror tree (HOST/NAMESPACE/TYPE/VERSION/TARGET) for
      # a provider binary: what a consuming tofu CLI config points
      # `init` at so an unpublished provider installs locally with real
      # lock hashes (registry 404s otherwise). The VERSIONED path is
      # the mechanism that makes `tofu init -upgrade` pick up version
      # bumps in initialized stacks — same-version content changes
      # trip the lock hash instead.
      mkMirror = pkgs: { registryPath, version, drv, pname }:
        pkgs.runCommand "tofu-mirror-${pname}" {} ''
          dir=$out/registry.opentofu.org/${registryPath}/${version}/${self.lib.tofuPlatform.${pkgs.system}}
          mkdir -p "$dir"
          cp ${drv}/bin/${pname} "$dir/${pname}_v${version}"
          chmod +w "$dir/${pname}_v${version}"
        '';

      # terranixModules export: { default, mk }. `default` is the
      # ready-to-import module (consumer stack lists it); `mk` is the
      # overridable factory —
      #   inputs.X.terranixModules.mk { localName = "orbi"; }
      # version: pass to pin required_providers (unpublished providers
      # with a mirror SHOULD pin — it couples stacks to the flake's
      # version); omit/null for fork-of-registry providers (the
      # registry's versions govern, the fork rides dev_override).
      mkTerranixModules = { localName, source, version ? null }:
        let
          # aliases: inner pattern defaults must not self-reference
          # (nix resolves `localName ? localName` to the inner arg =>
          # infinite recursion, hit live 2026-12-29)
          l = localName;
          s = source;
          v = version;
          mk = { localName ? l, source ? s, providerVersion ? v }: {
            terraform.required_providers.${localName} =
              if providerVersion == null
              then { inherit source; }
              else { inherit source; version = providerVersion; };
          };
        in
        {
          default = mk { };
          inherit mk;
        };
    };
  };
}
