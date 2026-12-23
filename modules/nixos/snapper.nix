# Snapshots of the data subvolumes: hourly, and right before every switch. The system needs none:
# it is rebuilt from the config, and older generations stay in the boot menu. / is blank at every
# boot and /nix is reproducible.
{
  config,
  lib,
  pkgs,
  ...
}:
let
  # snapper config name -> subvolume
  subvolumes = {
    home = "/home";
    persist = "/persist";
  };

  # The same settings for each subvolume. mkDefault, so a host can change a single value.
  settings = subvolume: {
    SUBVOLUME = subvolume;

    # Timeline: against your own mistakes. Recent ones are caught within the hour; older ones
    # only need a rough point in time.
    TIMELINE_CREATE = true;
    TIMELINE_CLEANUP = true;
    TIMELINE_LIMIT_HOURLY = lib.mkDefault 24;
    TIMELINE_LIMIT_DAILY = lib.mkDefault 7;
    TIMELINE_LIMIT_WEEKLY = lib.mkDefault 4;
    TIMELINE_LIMIT_MONTHLY = lib.mkDefault 3;
    TIMELINE_LIMIT_YEARLY = lib.mkDefault 0;

    # Pre-switch snapshots (below) are numbered: keep the last ten.
    NUMBER_CLEANUP = true;
    NUMBER_LIMIT = lib.mkDefault 10;
  };
in
{
  config = lib.mkIf config.my.snapper.enable {
    # Snapshots need /home and /persist to be btrfs subvolumes of their own.
    assertions = [
      {
        assertion = config.my.disk.enable;
        message = "my.snapper.enable needs the disk layout: set my.disk.enable.";
      }
    ];

    services.snapper = {
      configs = lib.mapAttrs (_: settings) subvolumes // {
        # The main user may list and restore their own snapshots without sudo. SYNC_ACL gives
        # them read access to .snapshots through an ACL, despite its 0750 below.
        home = settings subvolumes.home // {
          ALLOW_USERS = [ config.my.user.name ];
          SYNC_ACL = true;
        };
      };
      # A machine that was off at the full hour still gets its snapshot when it starts.
      persistentTimer = true;
    };

    # snapper stores snapshots in a .snapshots subvolume inside each subvolume, but doesn't create
    # it. `v` makes one (a plain directory on non-btrfs); 0750, so other users can't read them.
    systemd.tmpfiles.settings.snapper = lib.mapAttrs' (
      _: subvolume: lib.nameValuePair "${subvolume}/.snapshots" { v.mode = "0750"; }
    ) subvolumes;

    # An update can convert data to a format the previous version can't read (a browser profile,
    # a database). Rolling back the generation then needs the data from before the switch too.
    # Runs for every switch-to-configuration, also during an install: skip what isn't set up yet.
    # Only warns on failure: a broken snapper must not block deploying a fix. Goes through
    # snapperd (no --no-dbus): snapperd caches its list and wouldn't see a snapshot made past it.
    system.preSwitchChecks.snapper = ''
      new_system=$1
      action=$2
      case $action in
        switch | boot | test) ;;
        *) exit 0 ;;
      esac

      # Nothing changes if it already runs. nh follows a switch with a boot of the same system,
      # which would otherwise take a second snapshot.
      if [[ $(${pkgs.coreutils}/bin/realpath /run/current-system) == "$new_system" ]]; then
        exit 0
      fi

      # One snapshot per subvolume that is set up for it.
      ${lib.concatStrings (
        lib.mapAttrsToList (name: subvolume: ''
          if [[ -d ${subvolume}/.snapshots && -e /etc/snapper/configs/${name} ]]; then
            if ! ${pkgs.snapper}/bin/snapper -c ${name} create \
              --cleanup-algorithm number --description "before nixos $action" \
              --userdata "system=''${new_system##*/}"; then
              echo "warning: no pre-switch snapshot of ${subvolume}" >&2
            fi
          fi
        '') subvolumes
      )}
    '';
  };
}
