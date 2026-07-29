{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.05";
    devenv.url = "github:cachix/devenv";
  };

  outputs = { self, nixpkgs, devenv, ... } @ inputs:
    let
      systems = [ "x86_64-linux" "i686-linux" "x86_64-darwin" "aarch64-linux" "aarch64-darwin" ];
      forAllSystems = f: builtins.listToAttrs (map (name: { inherit name; value = f name; }) systems);
    in
    {
      devShells = forAllSystems
        (system:
          let
            pkgs = import nixpkgs {
              inherit system;
            };
          in
          {
            default = devenv.lib.mkShell {
              inherit inputs pkgs;
              modules = [
                {
                  # https://devenv.sh/reference/options/
                  packages = [
                   # OpenTofu, not terraform - `tf/` is driven with `tofu` and the
                   # pin lives in .tool-versions. Keep the two in step on bumps.
                   pkgs.opentofu
                   pkgs.tflint
                   pkgs.fluxcd
                   pkgs.kubernetes-helm
                   pkgs.kustomize
                   #pkgs.kubernix
                   pkgs.gnumake
                   pkgs.github-cli
                   pkgs.babashka
                   pkgs.grafana-loki
                   pkgs.kubectl
                   pkgs.istioctl
                   # `tools/validate.sh` needs both of these, and used to
                   # assume they were installed out of band (CI still gets them
                   # from .github/actions/tools). Note it wants mikefarah yq
                   # (yq-go), not the python `yq` wrapper - the syntax differs.
                   pkgs.kubeconform
                   pkgs.yq-go
                   # `tools/connect-chaos-infra.sh`. Note nixpkgs does not
                   # stamp the version into the binary, so litmusctl's
                   # ChaosCenter compatibility check prints an empty version
                   # and an empty supported list. It is only a warning.
                   pkgs.litmusctl
                   #pkgs.docker
                   ];

                  enterShell = ''
                    # hello
                  '';
                }
              ];
            };
          });
    };
}
