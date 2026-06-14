{ pkgs, ... }: {
  # Firebase Studio (Project IDX) environment. Reload via "Rebuild Environment" after edits.
  channel = "stable-24.11";

  packages = [
    pkgs.docker
    pkgs.docker-compose
    pkgs.azure-cli
    # Terraform is unfree in nixpkgs. Use OpenTofu (FOSS, Apache-2.0) as the drop-in,
    # plus a `terraform` shim so docs, examples, and hooks that call `terraform` still work.
    pkgs.opentofu
    (pkgs.writeShellScriptBin "terraform" ''exec ${pkgs.opentofu}/bin/tofu "$@"'')
    pkgs.tflint
    pkgs.kubectl
    pkgs.kubernetes-helm
    pkgs.k3d
    pkgs.k9s
    pkgs.argocd
    pkgs.kubeconform
    pkgs.git
    pkgs.jq
    pkgs.nodejs_20
    pkgs.python3
    pkgs.azure-functions-core-tools
  ];

  # Both vars hold the same floci/Azurite-compatible connection string.
  env = {
    CONN_STR = "DefaultEndpointsProtocol=http;AccountName=devstoreaccount1;AccountKey=Eby8vdM02xNOcqFlqUwJPLlmEtlCDXJ1OUzFT50uSRZ6IFsuFq2UVErCz4I6tq/K1SZFPTOtr/KBHBeksoGMGw==;BlobEndpoint=http://localhost:4577/devstoreaccount1;QueueEndpoint=http://localhost:4577/devstoreaccount1;TableEndpoint=http://localhost:4577/devstoreaccount1;";
    AZURE_STORAGE_CONNECTION_STRING = "DefaultEndpointsProtocol=http;AccountName=devstoreaccount1;AccountKey=Eby8vdM02xNOcqFlqUwJPLlmEtlCDXJ1OUzFT50uSRZ6IFsuFq2UVErCz4I6tq/K1SZFPTOtr/KBHBeksoGMGw==;BlobEndpoint=http://localhost:4577/devstoreaccount1;QueueEndpoint=http://localhost:4577/devstoreaccount1;TableEndpoint=http://localhost:4577/devstoreaccount1;";
  };

  services.docker.enable = true;

  idx = {
    # Only extensions that exist on open-vsx.org. Azure account/AKS extensions are NOT on
    # open-vsx and are intentionally omitted (documented in docs/00-setup.md).
    extensions = [
      "hashicorp.terraform"
      "ms-kubernetes-tools.vscode-kubernetes-tools"
      "redhat.vscode-yaml"
      "ms-azuretools.vscode-docker"
    ];

    previews = { enable = false; };

    workspace = {
      onCreate = {
        # Keep the default stack LIGHT: only pre-pull the emulator image.
        # Do NOT auto-start k3d / prometheus / grafana.
        pull-floci = "docker pull floci/floci-az:latest || true";
        default.openFiles = [ "README.md" "docs/00-setup.md" ".idx/dev.nix" ];
      };
    };
  };
}
