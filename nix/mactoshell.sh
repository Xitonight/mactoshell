#!/usr/bin/env bash
set -euo pipefail

QUICKSHELL="@quickshell@"
SHARE_DIR="@shareDir@"
VERSION="@version@"
PROC_PATTERN="^${QUICKSHELL} -p ${SHARE_DIR}"

# Load NixOS / Home Manager generated env files immediately (no re-login required).
# Existing environment variables always take precedence over config files.
for env_file in "${XDG_CONFIG_HOME:-$HOME/.config}/mactoshell/env" "/etc/mactoshell/env"; do
  if [[ -r $env_file ]]; then
    # shellcheck source=/dev/null
    source "$env_file"
  fi
done

BOOST_STATE_FILE="${XDG_RUNTIME_DIR:-/tmp}/mactoshell-vol-boost"
BOOST_MIN_GAP_MS=100
BOOST_TAP_WINDOW_MS=600
BOOST_UNLOCK_WINDOW_MS=2000
BOOST_TAPS_REQUIRED=3

usage() {
  cat <<EOF
mactoshell ${VERSION} — Material Design 3 Quickshell desktop shell

Usage:
  mactoshell [command] [args...]

Lifecycle:
  start                       Start mactoshell (default if no command is given)
  stop                        Stop the running mactoshell instance
  restart                     Restart mactoshell in the background
  status                      Check whether mactoshell is running
  logs [journalctl args...]   Follow systemd user service logs

IPC & Shortcuts:
  ipc <args...>               Forward arguments to 'quickshell -p <shell> ipc'
  theme reload                Reload the matugen color palette
  notifications <cmd>         Shorthand for notification IPC:
                                smart | toggle | dnd | clear
  whichkey <cmd>              Shorthand for WhichKey IPC:
                                toggle | open [menuId] | close | reload
  region [options]            M3 Expressive slurp substitute (alias: slurp):
                                --mode <region|window|screen>  Initial mode (default: region)
                                --format <slurp|gsr>           Output format (default: slurp)
                                Prints "X,Y WxH" (or "WxH+X+Y" for gsr); exits 1 on cancel

OSD:
  osd volume <up|down|mute|show> [-- <cmd...>]
                              Run volume command (configurable via MACTOSHELL_VOLUME_*
                              or inline '-- <cmd...>'), probe level, and show OSD.
                              Soft-caps at 100%; triple-tap at 100% unlocks boost via
                              MACTOSHELL_VOLUME_BOOST_UP (default: wpctl -l 1.5).
  osd brightness <up|down|show> [-- <cmd...>]
                              Run brightness command (configurable via MACTOSHELL_BRIGHTNESS_*
                              or inline '-- <cmd...>'), probe level, and show OSD
  osd show [options]          Display a custom OSD pill directly:
                                --icon <ligature>   Material Symbols icon (default: tune)
                                --value <number>    Current value (default: 0)
                                --max <number>      Max value for progress bar (default: 100)
                                --label <text>      Label text (default: "<value>%" or "Mute")
                                --muted             Use muted/error styling
  osd hide                    Hide the OSD pill immediately

Info:
  path                        Print packaged shell & matugen template paths
  version, -v, --version      Show mactoshell and quickshell versions
  help, -h, --help            Show this help message
EOF
}

ipc_call() {
  "$QUICKSHELL" -p "$SHARE_DIR" ipc call -- "$@"
}

read_volume() {
  if [[ -n ${MACTOSHELL_VOLUME_GET:-} ]]; then
    bash -c "$MACTOSHELL_VOLUME_GET"
    return
  fi
  if ! command -v wpctl >/dev/null 2>&1; then
    echo "mactoshell: 'wpctl' not found. Install wireplumber or set MACTOSHELL_VOLUME_GET." >&2
    exit 1
  fi
  wpctl get-volume @DEFAULT_AUDIO_SINK@ | awk '{
    pct = int(($2 * 100) + 0.5)
    muted = ($0 ~ /\[MUTED\]/) ? 1 : 0
    print pct, muted
  }'
}

read_brightness() {
  if [[ -n ${MACTOSHELL_BRIGHTNESS_GET:-} ]]; then
    bash -c "$MACTOSHELL_BRIGHTNESS_GET"
    return
  fi
  if ! command -v brightnessctl >/dev/null 2>&1; then
    echo "mactoshell: 'brightnessctl' not found. Install brightnessctl or set MACTOSHELL_BRIGHTNESS_GET." >&2
    exit 1
  fi
  brightnessctl -m | awk -F',' '{ gsub(/%/, "", $4); print int($4 + 0.5) }'
}

run_action_cmd() {
  local cmd_str="$1"
  local fallback_bin="$2"
  local env_name="$3"

  if [[ -z $cmd_str ]]; then
    echo "mactoshell: empty command for ${env_name}" >&2
    exit 1
  fi

  # Check default binary availability only when using built-in defaults
  if [[ -n $fallback_bin ]] && ! command -v "$fallback_bin" >/dev/null 2>&1; then
    echo "mactoshell: '${fallback_bin}' not found. Install it or set ${env_name}." >&2
    exit 1
  fi

  bash -c "$cmd_str"
}

handle_osd_volume() {
  local action="${1:-show}"
  if [[ $# -gt 0 ]]; then
    shift
  fi

  if [[ $action == "--" ]]; then
    if [[ $# -eq 0 ]]; then
      echo "mactoshell: missing command after '--'" >&2
      exit 1
    fi
    "$@"
  elif [[ ${1:-} == "--" ]]; then
    shift
    if [[ $# -eq 0 ]]; then
      echo "mactoshell: missing command after '--'" >&2
      exit 1
    fi
    "$@"
  else
    case "$action" in
    up)
      local cur_pct=0 cur_muted=0
      read -r cur_pct cur_muted < <(read_volume)
      cur_pct="${cur_pct:-0}"

      if ((cur_pct < 100)); then
        rm -f "$BOOST_STATE_FILE"
        if [[ -n ${MACTOSHELL_VOLUME_UP:-} ]]; then
          run_action_cmd "$MACTOSHELL_VOLUME_UP" "" "MACTOSHELL_VOLUME_UP"
        else
          run_action_cmd "wpctl set-volume -l 1.0 @DEFAULT_AUDIO_SINK@ 5%+" "wpctl" "MACTOSHELL_VOLUME_UP"
        fi
      else
        # At or above 100%: require rapid triple-tap to unlock boost command
        local boost_cmd="" boost_fallback=""
        if [[ -n ${MACTOSHELL_VOLUME_BOOST_UP:-} ]]; then
          boost_cmd="$MACTOSHELL_VOLUME_BOOST_UP"
        elif [[ -z ${MACTOSHELL_VOLUME_UP:-} ]]; then
          boost_cmd="wpctl set-volume -l 1.5 @DEFAULT_AUDIO_SINK@ 5%+"
          boost_fallback="wpctl"
        fi

        if [[ -n $boost_cmd ]]; then
          local now_ms last_ms=0 taps=0 unlocked=0
          now_ms="$(date +%s%3N)"
          if [[ -r $BOOST_STATE_FILE ]]; then
            read -r last_ms taps unlocked <"$BOOST_STATE_FILE" || true
            last_ms="${last_ms:-0}"
            taps="${taps:-0}"
            unlocked="${unlocked:-0}"
          fi

          local elapsed=$((now_ms - last_ms))
          if ((unlocked == 1 && elapsed <= BOOST_UNLOCK_WINDOW_MS)); then
            printf '%s %s %s\n' "$now_ms" "$taps" "1" >"$BOOST_STATE_FILE"
            run_action_cmd "$boost_cmd" "$boost_fallback" "MACTOSHELL_VOLUME_BOOST_UP"
          elif ((elapsed < BOOST_MIN_GAP_MS)); then
            # Key repeat (held key): reset timestamp without counting as a deliberate tap
            printf '%s %s %s\n' "$now_ms" "$taps" "0" >"$BOOST_STATE_FILE"
          elif ((elapsed <= BOOST_TAP_WINDOW_MS)); then
            taps=$((taps + 1))
            if ((taps >= BOOST_TAPS_REQUIRED)); then
              printf '%s %s %s\n' "$now_ms" "$taps" "1" >"$BOOST_STATE_FILE"
              run_action_cmd "$boost_cmd" "$boost_fallback" "MACTOSHELL_VOLUME_BOOST_UP"
            else
              printf '%s %s %s\n' "$now_ms" "$taps" "0" >"$BOOST_STATE_FILE"
            fi
          else
            printf '%s %s %s\n' "$now_ms" "1" "0" >"$BOOST_STATE_FILE"
          fi
        fi
      fi
      ;;
    down)
      rm -f "$BOOST_STATE_FILE"
      if [[ -n ${MACTOSHELL_VOLUME_DOWN:-} ]]; then
        run_action_cmd "$MACTOSHELL_VOLUME_DOWN" "" "MACTOSHELL_VOLUME_DOWN"
      else
        run_action_cmd "wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-" "wpctl" "MACTOSHELL_VOLUME_DOWN"
      fi
      ;;
    mute)
      rm -f "$BOOST_STATE_FILE"
      if [[ -n ${MACTOSHELL_VOLUME_MUTE:-} ]]; then
        run_action_cmd "$MACTOSHELL_VOLUME_MUTE" "" "MACTOSHELL_VOLUME_MUTE"
      else
        run_action_cmd "wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle" "wpctl" "MACTOSHELL_VOLUME_MUTE"
      fi
      ;;
    show)
      ;;
    *)
      echo "Unknown osd volume action: $action" >&2
      usage
      exit 1
      ;;
    esac
  fi

  local pct muted_num muted_bool icon label
  read -r pct muted_num < <(read_volume)
  pct="${pct:-0}"
  muted_num="${muted_num:-0}"

  if [[ $muted_num == "1" || $muted_num == "true" ]]; then
    muted_bool="true"
    icon="volume_off"
    label="Mute"
  else
    muted_bool="false"
    label="${pct}%"
    if ((pct <= 0)); then
      icon="volume_off"
    elif ((pct < 33)); then
      icon="volume_mute"
    elif ((pct < 66)); then
      icon="volume_down"
    else
      icon="volume_up"
    fi
  fi

  ipc_call osd display "$icon" "$pct" "100" "$label" "$muted_bool"
}

handle_osd_brightness() {
  local action="${1:-show}"
  if [[ $# -gt 0 ]]; then
    shift
  fi

  if [[ $action == "--" ]]; then
    if [[ $# -eq 0 ]]; then
      echo "mactoshell: missing command after '--'" >&2
      exit 1
    fi
    "$@"
  elif [[ ${1:-} == "--" ]]; then
    shift
    if [[ $# -eq 0 ]]; then
      echo "mactoshell: missing command after '--'" >&2
      exit 1
    fi
    "$@"
  else
    case "$action" in
    up)
      if [[ -n ${MACTOSHELL_BRIGHTNESS_UP:-} ]]; then
        run_action_cmd "$MACTOSHELL_BRIGHTNESS_UP" "" "MACTOSHELL_BRIGHTNESS_UP"
      else
        run_action_cmd "brightnessctl set +5%" "brightnessctl" "MACTOSHELL_BRIGHTNESS_UP"
      fi
      ;;
    down)
      if [[ -n ${MACTOSHELL_BRIGHTNESS_DOWN:-} ]]; then
        run_action_cmd "$MACTOSHELL_BRIGHTNESS_DOWN" "" "MACTOSHELL_BRIGHTNESS_DOWN"
      else
        run_action_cmd "brightnessctl set 5%-" "brightnessctl" "MACTOSHELL_BRIGHTNESS_DOWN"
      fi
      ;;
    show)
      ;;
    *)
      echo "Unknown osd brightness action: $action" >&2
      usage
      exit 1
      ;;
    esac
  fi

  local pct icon
  read -r pct < <(read_brightness)
  pct="${pct:-0}"

  if ((pct < 33)); then
    icon="brightness_low"
  elif ((pct < 66)); then
    icon="brightness_medium"
  else
    icon="brightness_high"
  fi

  ipc_call osd display "$icon" "$pct" "100" "${pct}%" "false"
}

handle_osd_show() {
  local icon="tune"
  local value="0"
  local max="100"
  local label=""
  local muted="false"

  while [[ $# -gt 0 ]]; do
    case "$1" in
    --icon)
      icon="${2:?Missing value for --icon}"
      shift 2
      ;;
    --value)
      value="${2:?Missing value for --value}"
      shift 2
      ;;
    --max)
      max="${2:?Missing value for --max}"
      shift 2
      ;;
    --label)
      label="${2:?Missing value for --label}"
      shift 2
      ;;
    --muted)
      muted="true"
      shift
      ;;
    *)
      echo "Unknown option for 'osd show': $1" >&2
      usage
      exit 1
      ;;
    esac
  done

  if [[ -z $label ]]; then
    if [[ $muted == "true" ]]; then
      label="Mute"
    else
      label="${value}%"
    fi
  fi

  ipc_call osd display "$icon" "$value" "$max" "$label" "$muted"
}

handle_osd() {
  local sub="${1:-help}"
  if [[ $# -gt 0 ]]; then
    shift
  fi

  case "$sub" in
  volume | vol)
    handle_osd_volume "$@"
    ;;
  brightness | bright)
    handle_osd_brightness "$@"
    ;;
  show)
    handle_osd_show "$@"
    ;;
  hide)
    ipc_call osd hide
    ;;
  help | -h | --help)
    usage
    ;;
  *)
    echo "Unknown osd subcommand: $sub" >&2
    usage
    exit 1
    ;;
  esac
}

handle_region() {
  local mode="region"
  local format="slurp"

  while [[ $# -gt 0 ]]; do
    case "$1" in
    --mode | -m)
      mode="${2:?Missing value for $1}"
      shift 2
      ;;
    --format | -f)
      format="${2:?Missing value for $1}"
      shift 2
      ;;
    help | -h | --help)
      usage
      exit 0
      ;;
    *)
      echo "Unknown option for 'region': $1" >&2
      usage
      exit 1
      ;;
    esac
  done

  case "$mode" in
  r | region | w | window | s | screen | output | monitor) ;;
  *)
    echo "Invalid mode '$mode' (expected: region, window, or screen)" >&2
    exit 1
    ;;
  esac

  case "$format" in
  slurp | gsr) ;;
  *)
    echo "Invalid format '$format' (expected: slurp or gsr)" >&2
    exit 1
    ;;
  esac

  REGION_TMPDIR="$(mktemp -d "${XDG_RUNTIME_DIR:-/tmp}/mactoshell-region.XXXXXX")"
  local fifo="${REGION_TMPDIR}/out"
  mkfifo -m 600 "$fifo"

  cleanup_region() {
    if [[ -n ${REGION_TMPDIR:-} ]]; then
      rm -rf "$REGION_TMPDIR"
      REGION_TMPDIR=""
    fi
  }
  cancel_and_exit() {
    "$QUICKSHELL" -p "$SHARE_DIR" ipc call region cancel >/dev/null 2>&1 || true
    cleanup_region
    exit 130
  }
  trap cleanup_region EXIT
  trap cancel_and_exit INT TERM

  if ! "$QUICKSHELL" -p "$SHARE_DIR" ipc call region pick "$fifo" "$mode" >/dev/null; then
    exit 1
  fi

  local result=""
  if ! IFS= read -r result <"$fifo"; then
    exit 1
  fi

  if [[ -z $result || $result == "CANCEL" ]]; then
    exit 1
  fi

  if [[ $format == "gsr" ]]; then
    # Convert "X,Y WxH" -> "WxH+X+Y" for gpu-screen-recorder
    local coords dims x y w h
    read -r coords dims <<<"$result"
    IFS=',' read -r x y <<<"$coords"
    IFS='x' read -r w h <<<"$dims"
    printf '%sx%s+%s+%s\n' "$w" "$h" "$x" "$y"
  else
    printf '%s\n' "$result"
  fi
}

cmd="${1:-start}"
if [[ $# -gt 0 ]]; then
  shift
fi

case "$cmd" in
start)
  exec "$QUICKSHELL" -p "$SHARE_DIR" "$@"
  ;;
stop)
  if command -v systemctl >/dev/null 2>&1 && systemctl --user cat mactoshell.service >/dev/null 2>&1; then
    exec systemctl --user stop mactoshell.service
  elif pgrep -f "$PROC_PATTERN" >/dev/null 2>&1; then
    pkill -f "$PROC_PATTERN"
  else
    echo "mactoshell is not running" >&2
    exit 1
  fi
  ;;
restart)
  if command -v systemctl >/dev/null 2>&1 && systemctl --user cat mactoshell.service >/dev/null 2>&1; then
    exec systemctl --user restart mactoshell.service
  fi
  pkill -f "$PROC_PATTERN" >/dev/null 2>&1 || true
  sleep 0.2
  nohup "$QUICKSHELL" -p "$SHARE_DIR" "$@" >/dev/null 2>&1 &
  disown
  ;;
status)
  if command -v systemctl >/dev/null 2>&1 && systemctl --user cat mactoshell.service >/dev/null 2>&1; then
    exec systemctl --user status mactoshell.service --no-pager
  elif pgrep -f "$PROC_PATTERN" >/dev/null 2>&1; then
    echo "mactoshell is running"
  else
    echo "mactoshell is not running" >&2
    exit 1
  fi
  ;;
logs)
  if command -v journalctl >/dev/null 2>&1; then
    exec journalctl --user -u mactoshell.service -f "$@"
  else
    echo "mactoshell: 'journalctl' not found" >&2
    exit 1
  fi
  ;;
ipc)
  exec "$QUICKSHELL" -p "$SHARE_DIR" ipc "$@"
  ;;
theme)
  sub="${1:-reload}"
  case "$sub" in
  reload) exec "$QUICKSHELL" -p "$SHARE_DIR" ipc call theme reload ;;
  *)
    echo "Unknown theme subcommand: $sub" >&2
    usage; exit 1
    ;;
  esac
  ;;
notifications | notif)
  sub="${1:-smart}"
  case "$sub" in
  smart | smartAction) exec "$QUICKSHELL" -p "$SHARE_DIR" ipc call notifications smartAction ;;
  toggle | togglePanel) exec "$QUICKSHELL" -p "$SHARE_DIR" ipc call notifications togglePanel ;;
  dnd | toggleDnd) exec "$QUICKSHELL" -p "$SHARE_DIR" ipc call notifications toggleDnd ;;
  clear | clearAll) exec "$QUICKSHELL" -p "$SHARE_DIR" ipc call notifications clearAll ;;
  *)
    echo "Unknown notifications subcommand: $sub" >&2
    usage; exit 1
    ;;
  esac
  ;;
osd)
  handle_osd "$@"
  ;;
whichkey | wk)
  sub="${1:-toggle}"
  if [[ $# -gt 0 ]]; then
    shift
  fi
  case "$sub" in
  toggle) exec "$QUICKSHELL" -p "$SHARE_DIR" ipc call whichkey toggle ;;
  open) exec "$QUICKSHELL" -p "$SHARE_DIR" ipc call whichkey open "${1:-}" ;;
  close) exec "$QUICKSHELL" -p "$SHARE_DIR" ipc call whichkey close ;;
  reload) exec "$QUICKSHELL" -p "$SHARE_DIR" ipc call whichkey reload ;;
  *)
    echo "Unknown whichkey subcommand: $sub" >&2
    usage
    exit 1
    ;;
  esac
  ;;
region | slurp)
  handle_region "$@"
  ;;
path)
  echo "shell:    $SHARE_DIR"
  echo "matugen:  $(dirname "$SHARE_DIR")/matugen/colors-quickshell.json"
  ;;
version | -v | --version)
  echo "mactoshell ${VERSION}"
  "$QUICKSHELL" --version
  ;;
help | -h | --help)
  usage
  ;;
*)
  echo "Unknown command: $cmd" >&2
  usage
  exit 1
  ;;
esac
