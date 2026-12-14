-- rules and binds specifically for noctalia shell

-- binds
hl.bind("SUPER + E", hl.dsp.exec_cmd("noctalia msg panel-toggle control-center"))
hl.bind("SUPER + I", hl.dsp.exec_cmd("noctalia msg caffeine-toggle"))
hl.bind("SUPER + N", hl.dsp.exec_cmd("noctalia msg panel-toggle control-center notifications"))
hl.bind("SUPER + A", hl.dsp.exec_cmd("noctalia msg notification-invoke-latest"))
hl.bind("SUPER + D", hl.dsp.exec_cmd("noctalia msg notification-clear-active"))

-- layer rules
-- noctalia animates its own surfaces, hyprland layer animations glitch on top of them
hl.layer_rule({
  match = { namespace = "^noctalia-(bar-.+|notification|dock|panel|attached-panel|osd|window-switcher)$" },
  no_anim = true,
})
hl.layer_rule({
  match = { namespace = "^noctalia-bar-.+$" },
  order = 99,
})
hl.layer_rule({
  match = { namespace = "^noctalia-(notification|panel|attached-panel)$" },
  no_screen_share = true,
})
-- panels, osd, and notifications all have blur applied at runtime, ignore those requests.
hl.layer_rule({
  match = { namespace = "^noctalia-(notification|panel|attached-panel|osd)$" },
  ignore_alpha = 1.0,
})
-- the yubikey touch osd is a plugin layer: noctalia does not animate it, and it must stay visible over hyprlock
hl.layer_rule({
  match = { namespace = "^noctalia-plugin:hyperparabolic/yubikey-touch:osd$" },
  animation = "popin",
  above_lock = 1,
  no_screen_share = true,
})
