self:
{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.programs.pecule;
in
{
  options.programs.pecule = {
    enable = lib.mkEnableOption "Pécule, an envelope budgeting app";

    package = lib.mkOption {
      type = lib.types.package;
      default = self.packages.${pkgs.stdenv.hostPlatform.system}.pecule;
      defaultText = lib.literalExpression "pecule.packages.\${system}.pecule";
      description = "The Pécule package to install.";
    };

    openFirewall = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = ''
        Whether to let the other devices of the user find this one (mDNS, UDP
        5353) and call it (TCP 47800). Closed, this device can still call them.
      '';
    };
  };

  config = lib.mkIf cfg.enable {
    environment.systemPackages = [ cfg.package ];

    networking.firewall = lib.mkIf cfg.openFirewall {
      allowedTCPPorts = [ 47800 ];
      allowedUDPPorts = [ 5353 ];
    };
  };
}
