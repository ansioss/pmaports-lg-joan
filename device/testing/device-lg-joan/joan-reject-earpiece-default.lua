-- SPDX-FileCopyrightText: 2026 AnsiOSS <ansioss@posteo.de>
-- SPDX-License-Identifier: MIT
-- Clear any bogus default.configured.audio.sink pointing at HiFi__Earpiece__sink
-- before default-nodes/find-selected-default-node boosts it to priority 30000+.

local EARPIECE = "alsa_output.platform-sound.HiFi__Earpiece__sink"

SimpleEventHook {
  name = "joan/reject-earpiece-default",
  before = { "default-nodes/find-selected-default-node" },
  interests = {
    EventInterest {
      Constraint { "event.type", "=", "select-default-node" },
    },
  },
  execute = function (event)
    local source = event:get_source ()
    local metadata_om = source:call ("get-object-manager", "metadata")
    local metadata = metadata_om:lookup { Constraint { "metadata.name", "=", "default" } }
    if not metadata then
      return
    end
    local obj = metadata:find (0, "default.configured.audio.sink")
    if obj and obj:find (EARPIECE, 1, true) then
      metadata:set (0, "default.configured.audio.sink", nil, nil)
    end
  end
}:register ()
