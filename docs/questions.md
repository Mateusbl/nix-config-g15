# Questions for the owner

Decisions the config cannot make on its own. Each one lists the default that is in place now.

## `noctalia-plugins` in CLAUDE.md's list of allowed inputs

Adding the Wallhaven plugin added a flake input, `noctalia-plugins`
(`github:noctalia-dev/official-plugins`, `flake = false`), read by Noctalia as a read-only
plugin source. CLAUDE.md's list of allowed inputs names the Noctalia project's flakes but not this
repository. **Now:** the input is in use and CLAUDE.md is unchanged. **Decide:** add it to the
allowed list in CLAUDE.md, or remove the plugin.
