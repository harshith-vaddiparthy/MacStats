"""Finder layout for the MacStats installer. Run through make prepare-dmg."""

import os

app = defines["app"]
files = [app]
symlinks = {"Applications": "/Applications"}
icon = os.path.join(app, "Contents", "Resources", "MacStats.icns")
background = "MacStats/Supporting Files/background.png"
window_rect = ((160, 140), (660, 400))
icon_locations = {"MacStats.app": (165, 228), "Applications": (495, 228)}
icon_size = 108
text_size = 14
format = "UDZO"
