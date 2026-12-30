#!/usr/bin/env bash
# Exercise the real Android sharesheet; never dismiss the editor itself.
set -euo pipefail

if [ "$#" -lt 3 ]; then
  echo "Usage: $0 ADB_SERIAL SCREENSHOT_DIR THEME..." >&2
  exit 2
fi
serial=$1
output=$2
shift 2
mkdir -p "$output"

has_focus() {
  local windows
  windows=$(timeout 10s adb -s "$serial" shell dumpsys window windows) || return 1
  grep -Eq "mCurrentFocus.*($1)" <<< "$windows"
}

# A resumed activity can precede its first visible window frame. Wait for
# actual input focus so the screenshot and Back event reach the sharesheet.
chooser_focused() {
  has_focus 'ChooserActivity|ResolverActivity'
}
editor_focused() {
  has_focus 'com\.awasigogera\.votingpro'
}

for theme in "$@"; do
  echo "TAGRA_SHARE_WATCH: waiting for $theme"
  deadline=$((SECONDS + 420))
  while true; do
    if chooser_focused; then
      sleep 1
      if chooser_focused; then break; fi
    fi
    if [ "$SECONDS" -ge "$deadline" ]; then
      echo "::error::No focused Android sharesheet for $theme"
      exit 1
    fi
    sleep 1
  done

  screenshot="$output/tagra-share-$theme.png"
  timeout 15s adb -s "$serial" exec-out screencap -p > "$screenshot"
  test -s "$screenshot"
  echo "TAGRA_SHARE_WATCH: captured $theme"

  # Android can ignore the initial Back while the sheet is animating.
  # Retry only if the chooser still owns focus; do not press Back on the app.
  closed=false
  for attempt in 1 2 3; do
    if chooser_focused; then
      timeout 10s adb -s "$serial" shell input keyevent KEYCODE_BACK
    fi
    for poll in 1 2 3 4 5; do
      if editor_focused; then
        closed=true
        break 2
      fi
      sleep 1
    done
  done
  if [ "$closed" != true ]; then
    echo "::error::Android sharesheet did not return to Voting Pro for $theme"
    exit 1
  fi
  echo "TAGRA_SHARE_WATCH: dismissed $theme"
done
