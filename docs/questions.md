# Questions for the owner

Decisions the config cannot make on its own. Each one lists the default that is in place now.

## Umbriel: tiling or a scrolling strip?

`home/umbriel.nix` sets `layout.mode = "dwindle"`, so windows split the screen the way they did
under Hyprland. Umbriel's own default is `"scrolling"`: windows sit in a row of columns that you
scroll through sideways, like niri. Changing that one line and rebuilding switches it.

## Umbriel: where does an external screen go?

Hyprland put an external screen to the left of the panel. Umbriel places screens without a
`position` from left to right, so an external one now lands to the right. To have it on the
left, it needs an `output."<name>"` section with a `position` (the name from `umbriel outputs`
with the screen plugged in), and the panel a `position` after it.
