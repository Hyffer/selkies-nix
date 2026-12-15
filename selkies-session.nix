# A home-manager module for
# running selkies session as systemd user service

{ config, lib, pkgs, ... }:

let
  # There are 3 systemd units:
  # 1. session unit, the entry point, performs setup and cleanup.
  # 2. gui unit, graphics content to stream (e.g. sway).
  # 3. selkies unit, runs selkies.
  sessionUnit = "selkies-session@%i.service";
  guiUnit = "selkies-session-gui@%i.service";
  selkiesUnit = "selkies-session-selkies@%i.service";

  # Convert attribute set to list of string,
  # which `systemd.user.services.<name>.Service.Environment` consumes.
  # Currently no string escaping, value is preserved as is.
  mkEnvironment = envs:
    lib.mapAttrsToList
      (name: value:
        "${name}=${value}")
      envs;

  # The helper prepares a empty per-instance runtime directory to get deterministic
  # wayland socket, even if some compositors does not allow user to specify one.
  sessionHelper = pkgs.writeShellScript "selkies-session-helper" ''
    set -eu
    action="$1"
    instance="$2"
    base="$3" # original XDG_RUNTIME_DIR

    case "$instance" in
      ""|*[!0-9]*)
        echo "selkies-session: instance must be an integer >= 1, got: $instance" >&2
        exit 64
        ;;
    esac
    if [ "$instance" -lt 1 ]; then
      echo "selkies-session: instance must be >= 1, got: $instance" >&2
      exit 64
    fi
    dir="$base/selkies-$instance" # per-instance runtime directory

    case "$action" in
      start)
        if [ -e "$dir" ] || [ -L "$dir" ]; then
          echo "selkies-session: runtime path already exists: $dir" >&2
          exit 73
        fi
        ${pkgs.coreutils}/bin/install -d -m 0700 -- "$dir"
        ;;
      stop)
        ${pkgs.coreutils}/bin/rm -rf -- "$dir"
        ;;
      *)
        echo "selkies-session: invalid helper action: $action" >&2
        exit 64
        ;;
    esac
  '';

  waitForSocket = pkgs.writeShellScript "selkies-session-wait-socket" ''
    set -eu
    socket="$1"
    until [ -S "$socket" ]; do
      ${pkgs.coreutils}/bin/sleep 1
    done
  '';

  cfg = config.services.selkiesSession;

  selkiesPortSpecified =
    lib.any (arg: lib.hasPrefix "--port=" arg) cfg.selkiesArgs;

in
{
  options.services.selkiesSession = {
    enable = lib.mkEnableOption "Selkies GUI streaming session";

    selkiesPackage = lib.mkPackageOption pkgs "selkies" { };

    selkiesEnvs = lib.mkOption {
      type = lib.types.attrsOf lib.types.str;
      default = { };
      description = "Environment variables passed to selkies.";
    };

    selkiesArgs = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [
        "--enable-basic-auth=false"
        "--wayland=true"
      ];
      description = ''
        Arguments passed to selkies.
        If `--port` is not specified, `--port=%i` will be added automatically,
        where "%i" is the numeric systemd instance name.
      '';
    };

    guiPackage = lib.mkOption {
      type = lib.types.package;
      default = pkgs.sway;
      description = "GUI/compositor package to execute.";
    };

    guiEntry = lib.mkOption {
      type = lib.types.str;
      default = lib.getExe cfg.guiPackage;
      description = ''
        Path to the GUI/compositor executable.
        When explicitly set, this option takes precedence over `guiPackage`.
      '';
    };

    guiEnvs = lib.mkOption {
      type = lib.types.attrsOf lib.types.str;
      default = {
        WAYLAND_DISPLAY = "${cfg.socketFile}";
      };
      description = "Environment variables passed to GUI/compositor.";
    };

    guiArgs = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [ ];
      description = "Arguments passed to GUI/compositor.";
    };

    guiFirst = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = ''
        Selkies can run a wayland compositor, or capture an external one
        (refer to selkies setting `--wayland-host-display`).
        For the latter, external compositor should start first.
      '';
    };

    socketFile = lib.mkOption {
      type = lib.types.str;
      default = "wayland-1";
      description = "Wayland/X11 socket file.";
    };

    X-SwitchMethod = lib.mkOption {
      type = lib.types.enum [
        null
        "reload"
        "restart"
        "stop-start"
        "keep-old"
      ];
      default = "restart";
      description = "Home Manager `systemd.user.services.<name>.Unit.X-SwitchMethod` option";
    };
  };

  config = lib.mkIf cfg.enable {
    # Public lifecycle unit. Start e.g. selkies-session@1.service.
    systemd.user.services."selkies-session@" = {
      Unit = {
        Description = "Selkies GUI streaming session %i";
        Requires = [ guiUnit selkiesUnit ];
        Before = [ guiUnit selkiesUnit ];
      };

      Service = {
        Type = "oneshot";
        RemainAfterExit = true;
        ExecStart = "${sessionHelper} start %i %t";
        ExecStop = "${sessionHelper} stop %i %t";
      };
    };

    systemd.user.services."selkies-session-gui@" = {
      Unit = {
        Description = "GUI of session %i";
        Requires = [ sessionUnit ];
        After = lib.optional (!cfg.guiFirst) selkiesUnit;
        X-SwitchMethod = cfg.X-SwitchMethod;
      };

      Service = {
        Type = "simple";
        Environment = mkEnvironment ({ XDG_RUNTIME_DIR = "%t/selkies-%i"; } // cfg.guiEnvs);
        ExecStartPre = lib.optional (!cfg.guiFirst) "${waitForSocket} %t/selkies-%i/${cfg.socketFile}";
        ExecStart = lib.escapeShellArgs ([ cfg.guiEntry ] ++ cfg.guiArgs);
        TimeoutStopSec = "5s";
      };
    };

    systemd.user.services."selkies-session-selkies@" = {
      Unit = {
        Description = "Selkies of session %i";
        Requires = [ sessionUnit ];
        After = lib.optional cfg.guiFirst guiUnit;
        X-SwitchMethod = cfg.X-SwitchMethod;
      };

      Service = {
        Type = "simple";
        Environment = mkEnvironment ({ XDG_RUNTIME_DIR = "%t/selkies-%i"; } // cfg.selkiesEnvs);
        ExecStartPre = lib.optional cfg.guiFirst "${waitForSocket} %t/selkies-%i/${cfg.socketFile}";
        ExecStart = lib.escapeShellArgs (
          [ (lib.getExe cfg.selkiesPackage) ]
          ++ cfg.selkiesArgs
          ++ lib.optional (!selkiesPortSpecified) "--port=%i"
        );
        TimeoutStopSec = "5s";
      };
    };
  };
}
