-- Shown by the "watcher" service while a YubiKey is waiting for a touch.
-- The layer is a full-height strip so each output can raise the card itself:
-- the glyph is centred a quarter of the output height above the bottom edge.
-- Geometry mirrors the old vanity OSD: a translucent halo around a bordered notifier.

local CARD = 274 -- 25 px of halo around a 224 px notifier
local CARD_PADDING = 25
local NOTIFIER_WIDTH = 224 -- 2 px border, 5 px padding and a 200 px glyph with 5 px padding
local ICON = 200
local LABEL_FONT = 14
local LABEL_LINE = 17

local GLYPH_CENTRE_FROM_CARD_BOTTOM = CARD_PADDING + 2 + 5 + LABEL_LINE + 5 + ICON / 2

local function bottomGap()
  local outputName = layer.outputName()
  if outputName ~= nil then
    for _, output in ipairs(noctalia.outputs()) do
      if output.name == outputName then
        return math.max(0, math.floor(output.height * 0.25 + 0.5) - GLYPH_CENTRE_FROM_CARD_BOTTOM)
      end
    end
  end
  -- an output Noctalia is not reporting yet: a quarter of a 1504 px panel
  return math.max(0, 376 - GLYPH_CENTRE_FROM_CARD_BOTTOM)
end

local function render()
  layer.render(ui.column({
    flexGrow = 1,
    align = "center",
  }, {
    ui.spacer({ flexGrow = 1 }),
    ui.column({
      width = CARD,
      padding = CARD_PADDING,
      fill = "surface/0.4",
      radius = 25,
    }, {
      ui.column({
        width = NOTIFIER_WIDTH,
        align = "center",
        padding = 5,
        fill = "surface",
        radius = 25,
        border = "on_surface",
        borderWidth = 2,
      }, {
        ui.column({ padding = 5 }, {
          ui.glyph({ name = "fingerprint", size = ICON, color = "primary" }),
        }),
        ui.label({ text = noctalia.state.get("label") or "", fontSize = LABEL_FONT, color = "on_surface" }),
      }),
    }),
    ui.box({ height = bottomGap() }),
  }))
end

noctalia.state.watch("label", render)
render()
