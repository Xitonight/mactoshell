self:
{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.programs.mactoshell;
  osdVars = lib.filterAttrs (_: v: v != null) {
    MACTOSHELL_VOLUME_UP = cfg.osd.volumeUp;
    MACTOSHELL_VOLUME_DOWN = cfg.osd.volumeDown;
    MACTOSHELL_VOLUME_MUTE = cfg.osd.volumeMute;
    MACTOSHELL_VOLUME_GET = cfg.osd.volumeGet;
    MACTOSHELL_BRIGHTNESS_UP = cfg.osd.brightnessUp;
    MACTOSHELL_BRIGHTNESS_DOWN = cfg.osd.brightnessDown;
    MACTOSHELL_BRIGHTNESS_GET = cfg.osd.brightnessGet;
  };
in
{
  options.programs.mactoshell = {
    enable = lib.mkEnableOption "mactoshell Quickshell desktop shell";

    package = lib.mkOption {
      type = lib.types.package;
      default = self.packages.${pkgs.stdenv.hostPlatform.system}.mactoshell;
      description = "The mactoshell package to install.";
    };

    installFonts = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Install Roboto and Material Symbols Rounded fonts required by mactoshell.";
    };

    systemd = {
      enable = lib.mkOption {
        type = lib.types.bool;
        default = true;
        description = "Run mactoshell as a systemd user service (auto-restarts on rebuild and crash).";
      };

      target = lib.mkOption {
        type = lib.types.str;
        default = "graphical-session.target";
        description = "Systemd target to bind the mactoshell user service to.";
      };
    };

    osd = {
      volumeUp = lib.mkOption {
        type = lib.types.nullOr lib.types.str;
        default = null;
        example = "pamixer -i 5";
        description = "Custom shell command run by `mactoshell osd volume up`.";
      };

      volumeDown = lib.mkOption {
        type = lib.types.nullOr lib.types.str;
        default = null;
        example = "pamixer -d 5";
        description = "Custom shell command run by `mactoshell osd volume down`.";
      };

      volumeMute = lib.mkOption {
        type = lib.types.nullOr lib.types.str;
        default = null;
        example = "pamixer -t";
        description = "Custom shell command run by `mactoshell osd volume mute`.";
      };

      volumeGet = lib.mkOption {
        type = lib.types.nullOr lib.types.str;
        default = null;
        example = "echo \"$(pamixer --get-volume) $(pamixer --get-mute)\"";
        description = "Custom shell command that prints `<percent> <muted:0|1|true|false>` for the volume OSD.";
      };

      brightnessUp = lib.mkOption {
        type = lib.types.nullOr lib.types.str;
        default = null;
        example = "brightnessctl set +5%";
        description = "Custom shell command run by `mactoshell osd brightness up`.";
      };

      brightnessDown = lib.mkOption {
        type = lib.types.nullOr lib.types.str;
        default = null;
        example = "brightnessctl set 5%-";
        description = "Custom shell command run by `mactoshell osd brightness down`.";
      };

      brightnessGet = lib.mkOption {
        type = lib.types.nullOr lib.types.str;
        default = null;
        example = "light -G | cut -d. -f1";
        description = "Custom shell command that prints `<percent>` for the brightness OSD.";
      };
    };
  };

  config = lib.mkIf cfg.enable {
    home.packages =
      [ cfg.package ]
      ++ lib.optionals cfg.installFonts [
        pkgs.roboto
        pkgs.material-symbols
      ];

    fonts.fontconfig.enable = lib.mkIf cfg.installFonts true;

    home.sessionVariables = lib.mkIf (osdVars != { }) osdVars;

    systemd.user.services.mactoshell = lib.mkIf cfg.systemd.enable {
      Unit = {
        Description = "mactoshell Material Design 3 Quickshell desktop shell";
        PartOf = [ cfg.systemd.target ];
        After = [ cfg.systemd.target ];
        ConditionEnvironment = "WAYLAND_DISPLAY";
      };

      Service = {
        ExecStart = "${lib.getExe cfg.package} start";
        Restart = "on-failure";
        RestartSec = 2;
      };

      Install = {
        WantedBy = [ cfg.systemd.target ];
      };
    };
  };
}
