-- Shown by the "watcher" service while a YubiKey is waiting for a touch.
-- A layer draws its own card; this one follows the shell's built-in OSD.

local function render()
  layer.render(ui.column({
    width = 280,
    height = 260,
    align = "center",
    justify = "center",
    gap = 12,
    fill = "surface",
    radius = 24,
    border = "outline_variant",
    borderWidth = 1,
  }, {
    ui.glyph({ name = "fingerprint", size = 160, color = "primary" }),
    ui.label({ text = noctalia.state.get("label") or "", fontSize = 18, color = "on_surface" }),
  }))
end

noctalia.state.watch("label", render)
render()
