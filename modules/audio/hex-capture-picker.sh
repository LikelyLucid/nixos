# Answers xdg-desktop-portal-hyprland's share picker for Hex's own capture
# without opening a window, so Annotate (F9) starts recording at once, as it
# does on Windows. Every other requester still gets the portal's real picker.
#
# The portal runs this in place of hyprland-share-picker. Printing
# "[SELECTION]r/screen:<name>" picks that output, and the "r" flag asks for a
# restore token so later captures skip the picker even without this script.
# xdg-desktop-portal-hyprland 1.5 lists its outputs in
# XDPH_OUTPUT_SHARING_LIST; the 1.4 build this machine runs passes nothing, so
# hyprctl is the fallback. The focused monitor wins, then the one under the
# pointer, matching Annotate's own default of recording the screen you are on.
set -euo pipefail

# Hex asks the portal mid-capture, so its capture is running while this runs.
# Anything else (a browser's screen share, a screenshot tool) keeps the picker.
annotating=""
state="$(hex annotate status --json 2>/dev/null | jq -r '.state // empty' || true)"
case "$state" in
  starting | recording | stopping) annotating=1 ;;
esac
if [[ -z "$annotating" ]]; then
  exec hyprland-share-picker "$@"
fi

names=()
if [[ -n "${XDPH_OUTPUT_SHARING_LIST:-}" ]]; then
  while IFS= read -r entry; do
    [[ -n "$entry" ]] || continue
    name="${entry#*:}"
    names+=("${name%%:*}")
  done < <(tr ';' '\n' <<<"$XDPH_OUTPUT_SHARING_LIST")
fi

monitors="$(hyprctl -j monitors 2>/dev/null || true)"
if [[ ${#names[@]} -eq 0 && -n "$monitors" ]]; then
  while IFS= read -r name; do
    [[ -n "$name" ]] && names+=("$name")
  done < <(jq -r '.[].name // empty' <<<"$monitors" 2>/dev/null || true)
fi

has() {
  local candidate
  for candidate in "${names[@]}"; do
    [[ "$candidate" == "$1" ]] && return 0
  done
  return 1
}

pick=""
if [[ -n "$monitors" ]]; then
  focused="$(jq -r '([.[] | select(.focused == true)][0].name) // empty' <<<"$monitors" 2>/dev/null || true)"
  if [[ -n "$focused" ]] && has "$focused"; then
    pick="$focused"
  fi

  if [[ -z "$pick" ]]; then
    cursor="$(hyprctl -j cursorpos 2>/dev/null || echo '{}')"
    cx="$(jq -r '.x // empty' <<<"$cursor" 2>/dev/null || true)"
    cy="$(jq -r '.y // empty' <<<"$cursor" 2>/dev/null || true)"
    if [[ -n "$cx" && -n "$cy" ]]; then
      under="$(jq -r --argjson cx "$cx" --argjson cy "$cy" '
        [ .[] | select(
            .x <= $cx and .y <= $cy and
            $cx < (.x + (.width / (.scale // 1))) and
            $cy < (.y + (.height / (.scale // 1)))
          ) ][0].name // empty' <<<"$monitors" 2>/dev/null || true)"
      if [[ -n "$under" ]] && has "$under"; then
        pick="$under"
      fi
    fi
  fi
fi

# Nothing matched: take the first output the portal offered.
if [[ -z "$pick" && ${#names[@]} -gt 0 ]]; then
  pick="${names[0]}"
fi

if [[ -z "$pick" ]]; then
  # No output to offer: say nothing and let the portal report the refusal.
  exit 1
fi

printf '[SELECTION]r/screen:%s\n' "$pick"
