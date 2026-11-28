{ self }:
{ config, lib, pkgs, ... }:

let
  cfg = config.programs.mic-relay;
in
{
  options.programs.mic-relay = {
    enable = lib.mkEnableOption "Mic Relay (双方向マイク中継)";

    package = lib.mkOption {
      type = lib.types.package;
      default = self.packages.${pkgs.stdenv.hostPlatform.system}.default;
      defaultText = lib.literalExpression "mic-relay flake の default パッケージ";
      description = "使用する mic-relay パッケージ。";
    };

    openFirewall = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = "LAN 自動検出 / 中継用の UDP 48100 / 48101 を開放する。";
    };
  };

  config = lib.mkIf cfg.enable {
    environment.systemPackages = [ cfg.package ];

    # 仮想マイク (pw-loopback) と malgo の PulseAudio バックエンドに必要
    services.pipewire = {
      enable = lib.mkDefault true;
      alsa.enable = lib.mkDefault true;
      pulse.enable = lib.mkDefault true;
    };

    networking.firewall.allowedUDPPorts = lib.mkIf cfg.openFirewall [ 48100 48101 ];
  };
}
