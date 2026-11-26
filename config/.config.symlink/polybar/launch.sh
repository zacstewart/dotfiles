#!/usr/bin/env bash

killall -q polybar
while pgrep -x polybar >/dev/null; do killall -q polybar; done

# How many outputs are actually connected?
# TODO: This isn't working when I use the input select on my monitor,
# because it still shoes as connected in xrandr
mon_count=$(xrandr --query | grep -c ' connected')

log() {
  echo $1 | systemd-cat -t polybar
}

# Helper: is this the built-in panel?
is_laptop_panel() {
  log "Checking if '$1' is laptop panel"
  [[ $1 =~ ^eDP(-[0-9])?$ ]]
}
is_primary() { 
  log "Checking if '$1' is primary"
  [[ $1 =~ .*primary.* ]]
}

xrandr --query | grep ' connected' | while read -r line; do
    log "Handling output '$line'"
    output=$(echo "$line" | awk '{print $1}')

    if is_laptop_panel "$output" && is_primary "$line"; then
        bar="sole"
        log "Laptop panel is primary"
    elif is_primary "$line"; then
        bar="primary"
        log "Primary, but not laptop panel"
    elif is_laptop_panel "$output"; then
        bar="secondary"
        log "Laptop panel is secondary"
    else
        log "Not launching a polybar for '$output'"
        # Avoid starting a bar for non-primary external screen because that
        # probably means the screen is plugged in, but I have switched it to
        # another input.
        continue
    fi

    log "Starting bar '$bar' on $output"
    systemd-cat -t polybar \
      env MONITOR=$output polybar --reload "$bar" \
      & disown

done

echo "Polybar launched..." | systemd-cat -t polybar
