#!/bin/bash
# Toggle window gaps. Gaps off: solid bar, opaque windows. Gaps on: no bar background, transparent windows.

if [[ $(omarchy-hyprland-toggle window-no-gaps) == "on" ]]; then
  omarchy bar background opaque
  omarchy hyprland window transparency opaque
else
  omarchy bar background none
  omarchy hyprland window transparency transparent
fi
