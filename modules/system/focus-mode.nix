{ config, lib, pkgs, ... }:

let
  cfg = config.custom.focusMode;

  # --- App wrappers ---
  makeWrapper = { package, binary }:
    pkgs.writeShellScriptBin binary ''
      if systemctl is-active --quiet focus-mode.target; then
        notify-send "Focus Mode" "${binary} is blocked." 2>/dev/null || true
        echo "${binary}: blocked during focus session." >&2
        exit 1
      fi
      exec ${package}/bin/${binary} "$@"
    '';

  wrappers = map makeWrapper cfg.blockedApps;

  # --- CLI toggle command ---
  focusCli = pkgs.writeShellScriptBin "focus" ''
    notify() { notify-send "Focus Mode" "$1" -t 2000 2>/dev/null || echo "$1"; }

    case "''${1:-toggle}" in
      on)
        systemctl start focus-mode.target
        notify "ON — distractions blocked."
        ;;
      off)
        systemctl stop focus-mode.target
        notify "OFF — all systems go."
        ;;
      toggle)
        if systemctl is-active --quiet focus-mode.target; then
          systemctl stop focus-mode.target
          notify "OFF — all systems go."
        else
          systemctl start focus-mode.target
          notify "ON — distractions blocked."
        fi
        ;;
      status)
        if systemctl is-active --quiet focus-mode.target; then
          echo "focus: ON"
        else
          echo "focus: OFF"
        fi
        ;;
      *)
        echo "Usage: focus [on|off|toggle|status]"
        exit 1
        ;;
    esac
  '';

  # --- Desktop file for dmenu drun ---
  focusDesktop = pkgs.makeDesktopItem {
    name = "focus-mode";
    desktopName = "Toggle Focus Mode";
    exec = "${focusCli}/bin/focus toggle";
    icon = "preferences-system-time";
    comment = "Block distracting apps and websites";
    categories = [ "Utility" ];
    terminal = false;
  };

  # --- Web block/unblock scripts (unchanged from original) ---
  blockScript = pkgs.writeShellScript "focus-web-block" (
    lib.concatMapStrings (domain: ''
      ${pkgs.unbound}/bin/unbound-control local_zone "${domain}" always_nxdomain || true
    '') cfg.blockedDomains
  );

  unblockScript = pkgs.writeShellScript "focus-web-unblock" (
    lib.concatMapStrings (domain: ''
      ${pkgs.unbound}/bin/unbound-control local_zone_remove "${domain}" || true
    '') cfg.blockedDomains
  );

  # Device with no GNOME stuff.
  nmcli = "${pkgs.networkmanager}/bin/nmcli";
  unboundCtl = "${pkgs.unbound}/bin/unbound-control";
  ip = "${pkgs.iproute2}/bin/ip";

  # Runs before focus-block-web so DNS is already pointed at unbound
  # before the blocklist is applied.
  #
  # Note: only IPv4 DNS is intercepted and rewritten here; IPv6 DNS is not yet
  # handled, so a v6-only or v6-preferred network won't be blocked/redirected.
  #
  # Unlike the old version, unbound is configured as a FORWARDER to the
  # network's own DHCP resolvers (captured before we overwrite the profile).
  # A recursive resolver cannot reach the root/TLD servers on most guest,
  # hotel, and campus networks, which is what caused the SERVFAILs.
  focusDnsScript = pkgs.writeShellScript "focus-dns-engage" ''
    set -e

    state_dir="/run/focus-mode"
    state_file="$state_dir/dns-state"
    ${pkgs.coreutils}/bin/install -d -m 0700 "$state_dir"

    # Device carrying the default route, plus every active physical device
    # (loopback, tunnels, and container interfaces excluded). Forwarding to
    # all of them means DNS still works if the default path changes.
    default_dev="$(${ip} -4 route get 1.1.1.1 2>/dev/null | sed -n 's/.* dev \([^ ]*\).*/\1/p' || true)"
    devices="$(${nmcli} -t -f DEVICE connection show --active 2>/dev/null | grep -Ev '^(lo|tailscale[0-9]*|docker[0-9]*|veth.*)$' || true)"

    upstreams=""
    for dev in $default_dev $devices; do
      [ -n "$dev" ] || continue
      # Prefer the DHCP-provided resolvers: the live DNS may already have
      # been redirected to 127.0.0.1 if this unit is restarted mid-session.
      dns4="$(${nmcli} -g DHCP4.OPTION device show "$dev" 2>/dev/null | tr '|' '\n' | sed -n 's/^ *domain_name_servers = //p' || true)"
      if [ -z "$dns4" ]; then
        # Static connections have no DHCP option; fall back to the live DNS.
        dns4="$(${nmcli} -g IP4.DNS device show "$dev" 2>/dev/null | tr '\n' ' ' || true)"
      fi
      for a in $dns4; do
        # Plain IPv4 addresses only; never forward back to unbound itself.
        case "$a" in
          127.*|0.*|""|*[!0-9.]*) continue ;;
        esac
        upstreams="$upstreams $a"
      done
    done
    # Dedupe while preserving order: the default route's resolver must stay
    # first, otherwise an unreachable resolver delays every lookup.
    dedup=""
    for a in $upstreams; do
      case " $dedup " in
        *" $a "*) continue ;;
      esac
      dedup="$dedup $a"
    done
    upstreams="$(printf '%s' "$dedup" | sed 's/^ *//;s/ *$//')"

    if [ -z "$upstreams" ]; then
      echo "focus-dns: no upstream DNS found; leaving DNS unchanged" >&2
      exit 0
    fi

    # Forward to the network's resolvers. +i also adds a domain-insecure
    # exception: guest/hotel resolvers often strip or rewrite DNSSEC, and a
    # validation failure would turn every lookup into SERVFAIL.
    ${unboundCtl} forward_remove +i . >/dev/null 2>&1 || true
    if ! ${unboundCtl} forward_add +i . $upstreams >/dev/null; then
      echo "focus-dns: could not configure unbound forwarding; leaving DNS unchanged" >&2
      exit 1
    fi

    for dev in $devices; do
      [ -n "$dev" ] || continue
      conn="$(${nmcli} -g GENERAL.CONNECTION device show "$dev" 2>/dev/null || true)"
      [ -n "$conn" ] || continue

      # Save the profile's exact original DNS once per session, so turning
      # focus off restores static DNS too (not just "auto").
      if [ -f "$state_file" ] && grep -Fq -- "$(printf '%s\t' "$conn")" "$state_file"; then
        :
      else
        saved_dns="$(${nmcli} -g ipv4.dns connection show "$conn" 2>/dev/null | tr '\n' ' ' | sed 's/ *$//' || true)"
        saved_ign="$(${nmcli} -g ipv4.ignore-auto-dns connection show "$conn" 2>/dev/null || true)"
        # A previous session may have crashed before restoring. Never save
        # the sentinel as the "original" value; treat it as plain auto-DNS.
        if [ "$saved_dns" = "127.0.0.1" ] && [ "$saved_ign" = "yes" ]; then
          saved_dns=""
          saved_ign="no"
        fi
        printf '%s\t%s\t%s\n' "$conn" "$saved_dns" "$saved_ign" >> "$state_file"
      fi

      ${nmcli} connection modify "$conn" ipv4.dns 127.0.0.1 ipv4.ignore-auto-dns yes 2>/dev/null || true
      # reapply keeps the DHCP lease (and any captive-portal login) intact.
      ${nmcli} device reapply "$dev" >/dev/null 2>&1 || true
      if ! ${nmcli} -g IP4.DNS device show "$dev" 2>/dev/null | grep -qx '127.0.0.1'; then
        ${nmcli} -nP connection up "$conn" >/dev/null 2>&1 || true
      fi
    done
  '';

  # Restores the exact DNS values saved by the engage script, then sweeps up
  # any profile still carrying the 127.0.0.1 sentinel (the fallback for a
  # power cut or a state file that was lost). Used as ExecStop, ExecStopPost,
  # and as a boot-time cleanup, so it must be idempotent.
  dnsCleanupScript = pkgs.writeShellScript "focus-dns-cleanup" ''
    set -e

    state_dir="/run/focus-mode"
    state_file="$state_dir/dns-state"
    ${pkgs.coreutils}/bin/install -d -m 0700 "$state_dir"

    # Stop forwarding through a previous network's resolvers. The explicit
    # insecure_remove also cleans up the domain-insecure added with +i.
    ${unboundCtl} forward_remove +i . >/dev/null 2>&1 || true
    ${unboundCtl} insecure_remove . >/dev/null 2>&1 || true

    reapply_conn() {
      conn="$1"
      for dev in $(${nmcli} -t -f DEVICE connection show --active 2>/dev/null); do
        active_conn="$(${nmcli} -g GENERAL.CONNECTION device show "$dev" 2>/dev/null || true)"
        [ "$active_conn" = "$conn" ] || continue
        ${nmcli} device reapply "$dev" >/dev/null 2>&1 && return 0
        ${nmcli} -nP connection up "$conn" >/dev/null 2>&1 || true
        return 0
      done
      return 0
    }

    # Preferred path: restore exactly what was saved when focus turned on.
    restored=""
    if [ -f "$state_file" ]; then
      while IFS=$'\t' read -r conn saved_dns saved_ign; do
        [ -n "$conn" ] || continue
        ${nmcli} connection modify "$conn" ipv4.dns "$saved_dns" ipv4.ignore-auto-dns "''${saved_ign:-no}" 2>/dev/null || true
        reapply_conn "$conn"
        restored="$restored$conn"$'\n'
      done < "$state_file"
      rm -f "$state_file"
    fi

    # Fallback: state was lost (power cut, /run wiped). Only reset profiles
    # that match our own sentinel, so a deliberate static DNS is untouched.
    # Profiles restored above are skipped: one of them may legitimately have
    # been configured as 127.0.0.1 before focus was enabled.
    ${nmcli} -t -f NAME connection show 2>/dev/null |
      while IFS= read -r name; do
        [ -n "$name" ] || continue
        if printf '%s' "$restored" | grep -Fxq -- "$name"; then
          continue
        fi
        dns="$(${nmcli} -g ipv4.dns connection show "$name" 2>/dev/null || true)"
        ign="$(${nmcli} -g ipv4.ignore-auto-dns connection show "$name" 2>/dev/null || true)"
        if [ "$dns" = "127.0.0.1" ] && [ "$ign" = "yes" ]; then
          ${nmcli} connection modify "$name" ipv4.dns "" ipv4.ignore-auto-dns no 2>/dev/null || true
          reapply_conn "$name"
        fi
      done
  '';

in {
  options.custom.focusMode = {
    enable = lib.mkEnableOption "focus mode";

    blockedApps = lib.mkOption {
      type = lib.types.listOf (lib.types.submodule {
        options = {
          package = lib.mkOption { type = lib.types.package; };
          binary  = lib.mkOption { type = lib.types.str; };
        };
      });
      default = [];
      example = lib.literalExpression ''
        [ { package = pkgs.discord; binary = "discord"; } ]
      '';
    };

    blockedDomains = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [];
      example = [ "youtube.com" "www.youtube.com" "reddit.com" ];
    };
  };

  config = lib.mkIf cfg.enable {

    # App wrappers + CLI + desktop file
    environment.systemPackages = wrappers ++ [ focusCli focusDesktop ];

    # -------- DNS design --------
    # Normal DNS belongs to NetworkManager: each network's DHCP resolvers are
    # used exactly as handed out, so captive portals and guest WiFi work even
    # when focus mode is OFF.
    #
    # During a focus session, focus-dns turns unbound into a FORWARDER to
    # those same DHCP resolvers (captured before the profile is changed), then
    # points the active connection(s) at 127.0.0.1. That keeps resolution
    # working on networks that block direct recursion, while local_zone
    # entries provide the actual blocking.
    #
    # resolveLocalQueries MUST stay false. nixpkgs defaults it to true, which
    # sets networking.resolvconf.useLocalResolver and prepends 127.0.0.1/::1
    # to the system nameservers — the same global override the old
    # `networking.nameservers = [ "127.0.0.1" ]` line caused, just indirectly.
    services.unbound = {
      enable = true;
      resolveLocalQueries = false;
      settings.remote-control.control-enable = true;
    };

    # Let wheel users toggle focus without a password prompt
    security.polkit.extraConfig = ''
      polkit.addRule(function(action, subject) {
        if (action.id === "org.freedesktop.systemd1.manage-units" &&
            (action.lookup("unit") === "focus-mode.target" ||
             action.lookup("unit") === "focus-block-web.service" ||
             action.lookup("unit") === "focus-dns.service" ||
             action.lookup("unit") === "unbound.service") &&
            subject.isInGroup("wheel")) {
          return polkit.Result.YES;
        }
      });
    '';

    # The master target everything hangs off
    systemd.targets.focus-mode = { description = "Focus Mode"; };

    # Re-point the active connection's DNS towards unbound while focus is on,
    # restoring the exact previous values when it is turned off.
    #
    #   ExecStart    -> capture the network's DHCP resolvers, configure
    #                  unbound forwarding, save each profile's original DNS,
    #                  then point the profile at 127.0.0.1.
    #   ExecStop     -> restore the saved values and remove unbound's
    #                  forward zone.
    #   ExecStopPost -> runs even if ExecStop failed or was skipped. The
    #                  cleanup is idempotent and also sweeps any profile left
    #                  on the 127.0.0.1 sentinel, closing the mid-session
    #                  network-change hole.
    systemd.services.focus-dns = {
      description = "Focus mode: route DNS via unbound only while active";
      after     = [ "unbound.service" ];
      requires  = [ "unbound.service" ];
      before    = [ "focus-block-web.service" ];
      partOf    = [ "focus-mode.target" ];
      wantedBy  = [ "focus-mode.target" ];
      serviceConfig = {
        Type            = "oneshot";
        RemainAfterExit = true;
        ExecStart     = focusDnsScript;
        ExecStop      = dnsCleanupScript;
        ExecStopPost  = dnsCleanupScript;
      };
    };

    # A power cut or hard reboot while focus is on leaves the SAVED profiles
    # pointing at 127.0.0.1 (and /run, where the exact original values were
    # stored, is wiped). Sweep those profiles once NetworkManager is up.
    systemd.services.focus-dns-cleanup = {
      description = "Focus mode: reset DNS profiles left behind by a session";
      after      = [ "NetworkManager.service" "unbound.service" ];
      wantedBy   = [ "multi-user.target" ];
      serviceConfig = {
        Type      = "oneshot";
        ExecStart = dnsCleanupScript;
      };
    };

    # Web blocker — starts only with the focus target, NOT at boot
    systemd.services.focus-block-web = {
      description = "Focus mode: DNS-level web blocking";
      after    = [ "unbound.service" "focus-dns.service" ];
      requires = [ "unbound.service" ];
      partOf   = [ "focus-mode.target" ];
      wantedBy = [ "focus-mode.target" ];

      serviceConfig = {
        Type            = "oneshot";
        RemainAfterExit = true;
        ExecStart       = blockScript;
        ExecStop        = unblockScript;
      };
    };

    # NOTE: do NOT add `networking.nameservers = ["127.0.0.1"]` here, and do
    # not re-enable `services.unbound.resolveLocalQueries`. Either one makes
    # unbound the system resolver again and breaks DNS on captive portals
    # even when focus is off.
  };
}