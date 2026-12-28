# Ghostty

GPU-accelerated terminal emulator. Config: `config`.

- catppuccin-mocha theme, JetBrains Mono at 19pt
- 80% background opacity with a 10px blur (matches WezTerm's transparency)
- Option mapped to Alt (needed for AeroSpace bindings)
- Non-native fullscreen so AeroSpace keeps managing windows
- Blinking 5px bar cursor, Catppuccin text color (`#CDD6F4`), 90% cell height
- Shell integration's cursor override is disabled (`shell-integration-features = no-cursor`)
`shaders/` holds GLSL experiments; `ps.json` is saved palette data.
