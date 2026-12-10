-- v5 candidate: exact source slots via NightCoop SDK, remote-photo simulation clock.
local P = require('protocol')
local R = require('pose_refresh')
local ID, CHANNEL = 'eulaliaworks.eex_photo', 1
local M = {elapsed = 0, wallStart = os.time(), nextPoll = 0, actors = {}, snapshots = {}, edits = {}, registered = false, nextSend = 0, nextStats = 0, incoming = 0, messages = 0, accepted = 0, errors = {}}
M.sourceEdits = R.new(M.wallStart)
local reason
local function log(message)
  print('[PhotoReceiver v5.6] ' .. message)
  local f = io.open('photo-receiver.log', 'a')
  if f then f:write(os.date('%Y-%m-%d %H:%M:%S'), ' v5.6 ', message, '\n'); f:close() end
end
local function protect(key, fn)
  local ok, result = pcall(fn)
  if not ok and M.errors[key] ~= tostring(result) then M.errors[key] = tostring(result); log(key .. ': ' .. tostring(result)) end
  return ok, result
end
local function release(entry)
  if entry.clock then protect('clock cleanup', function()
    local live = Game.FindEntityByID(entry.id)
    if IsDefined(live) then live:UnsetIndividualTimeDilation(reason) end
  end) end
end
local function track(actor)
  if not IsDefined(actor) then return end
  local id = actor:GetEntityID()
  local key = tostring(id.hash)
  if not M.actors[key] then M.actors[key] = {id = id, start = M.elapsed, refresh = M.elapsed, settled = true}; log('Photo component attached ' .. key) end
end
local function sourcePayload()
  local player = Game.GetPlayer()
  if not IsDefined(player) then return nil end
  return P.encode(player:NightCoopPhotoConfiguredSlotsFromPhoto())
end
local function receive()
  for _ = 1, 32 do
    -- SDK's scripted event class is available because this addon ships REDS.
    -- Read typed fields directly; do not infer a text serialization layout.
    local event = NightCoopSdk.PollEvent(ID)
    if not IsDefined(event) then break end
    M.incoming = M.incoming + 1
    local peer, channel, payload = tonumber(event.peer), tonumber(event.a), event.data
    if tonumber(event.kind) == 2 then
      M.messages = M.messages + 1
      if peer and peer ~= NightCoopSdk.LocalPeer() and NightCoopSdk.PeerHasMod(ID, peer) == 1 then
      if channel == 2 then M.nextSend = 0
      elseif channel == R.CHANNEL then
        local pulse = R.accept(M.edits[peer], payload, M.elapsed)
        if pulse then
          M.edits[peer] = pulse
          for _, entry in pairs(M.actors) do entry.refresh = math.min(entry.refresh, M.elapsed + R.SETTLE) end
          log('Received photo edit from peer ' .. peer .. '; attachment refresh scheduled')
        end
      elseif channel == CHANNEL then
        local values = P.decode(payload)
        if values then
          local typed = {}
          for _, value in ipairs(values) do typed[#typed + 1] = ToTweakDBID(value) end
          M.accepted = M.accepted + 1
          local previous = M.snapshots[peer]
          M.snapshots[peer] = {values = typed, payload = payload, count = #values / 2}
          if not previous or previous.payload ~= payload then
            log('Received exact slot map from peer ' .. peer .. ': ' .. (#values / 2) .. ' EX items')
            -- EEX rebuilds the photo puppet's slots in several steps. Wait a
            -- short quiet window so the partner sees the settled outfit once.
            for _, entry in pairs(M.actors) do
              entry.refresh = M.elapsed + 0.2
              entry.settled = true
            end
          end
        else log('Rejected malformed slot payload from peer ' .. peer) end
      end
      end
    end
  end
end
local function updateActors()
  for key, entry in pairs(M.actors) do
    protect('actor ' .. key, function()
      local actor = Game.FindEntityByID(entry.id)
      if not IsDefined(actor) then release(entry); M.actors[key] = nil; return end
      if not actor:NightCoopIsReceivedPhoto() then
        if M.elapsed - entry.start > 20 then release(entry); M.actors[key] = nil end
        return
      end
      -- The native photo mixer pins the received clip time; root movers stay off.
      -- Ignore global zero dilation only for this verified remote photo NPC.
      if not entry.clock then
        actor:SetIndividualTimeDilation(reason, 1.0, -1.0, CName.new('None'), CName.new('None'), true, true)
        entry.clock = true
        log('Actor-only simulation clock enabled ' .. key .. '; global freeze unchanged')
      end
      if M.elapsed < entry.refresh then return end
      entry.refresh = M.elapsed + 2
      local candidates, active = {}, 0
      for _, peer in ipairs(NightCoopSdk.Peers()) do
        if peer ~= NightCoopSdk.LocalPeer() and NightCoopSdk.PeerInOurWorld(peer) then
          active = active + 1
          local snapshot = M.snapshots[peer]
          if snapshot then candidates[#candidates + 1] = {peer = peer, count = snapshot.count, score = actor:NightCoopPhotoMatchSlots(snapshot.values)} end
        end
      end
      -- Do not treat one received map as the only player in a larger session.
      local peer = (#candidates == active) and P.choose(candidates) or nil
      if not peer then
        if not entry.waitLogged then log('Actor ' .. key .. ': waiting for an unambiguous peer slot map'); entry.waitLogged = true end
        return
      end
      local settled = entry.settled == true
      entry.settled = false
      if R.due(entry, M.edits[peer], M.elapsed) then
        if actor:NightCoopPhotoInvalidateAttachments() then
          log('Actor ' .. key .. ' peer ' .. peer .. ': refreshing attachments after photo edit')
        end
      end
      local source = Game.FindEntityByID(NightCoopSdk.PartnerBody(peer))
      local report
      if IsDefined(source) then
        if settled then
          report = tostring(actor:NightCoopPhotoApplySlotsSettled(M.snapshots[peer].values, source))
        else
          report = tostring(actor:NightCoopPhotoApplySlots(M.snapshots[peer].values, source))
        end
      else
        if settled then
          report = tostring(actor:NightCoopPhotoApplySlotsSettled(M.snapshots[peer].values))
        else
          report = tostring(actor:NightCoopPhotoApplySlots(M.snapshots[peer].values))
        end
      end
      if report ~= entry.report then entry.report = report; log('Actor ' .. key .. ' peer ' .. peer .. ': ' .. report) end
    end)
  end
end
registerForEvent('onInit', function()
  reason = CName.new('NCoopPhotoHairClockV5')
  -- NativeDB: gameuiPhotoModeMenuController.OnAttributeUpdated(Uint32, Float,
  -- opt Bool). Observe only: leave the native/UI/pose pipeline untouched. This
  -- also covers pose-category and visibility edits. doApply may be false for
  -- backend-to-UI updates; equal key/value notifications are deduplicated.
  ObserveAfter('gameuiPhotoModeMenuController', 'OnAttributeUpdated', function(_, key, value)
    protect('photo edit', function()
      if M.registered and NightCoopSdk.InSession() then
        R.observe(M.sourceEdits, tonumber(key), tonumber(value), M.elapsed)
      end
    end)
  end)
  ObserveAfter('PhotoModePlayerEntityComponent', 'OnGameAttach', function(self) protect('discovery', function() track(self:GetOwner()) end) end)
  ObserveAfter('PhotoModePlayerEntityComponent', 'OnGameDetach', function(self) protect('detach', function()
    local owner = self:GetOwner()
    if IsDefined(owner) then
      local key = tostring(owner:GetEntityID().hash)
      if M.actors[key] then release(M.actors[key]); M.actors[key] = nil end
    end
  end) end)
  log('v5.6 active: exact slots, remote-photo clock, debounced photo-edit attachment recovery. Install v5.6 on both PCs.')
end)
registerForEvent('onUpdate', function(delta)
  M.elapsed = math.max(M.elapsed + math.max(0, delta or 0), os.difftime(os.time(), M.wallStart))
  if M.elapsed < M.nextPoll then return end
  M.nextPoll = M.elapsed + 0.25
  protect('SDK update', function()
    if not M.registered then
      if NightCoopSdk.Version() <= 0 then return end
      M.registered = NightCoopSdk.RegisterMod(ID, 'Equipment-EX photo slot bridge', '0.2.2-photo.5.6', 1, 257)
      if not M.registered then return end
      log('SDK channel registered')
    end
    if not NightCoopSdk.InSession() then
      for _, entry in pairs(M.actors) do release(entry) end
      M.actors, M.snapshots, M.edits, M.lastSent = {}, {}, {}, nil
      M.sourceEdits = R.new(M.wallStart)
      return
    end
    receive()
    local editToken = R.outgoing(M.sourceEdits, M.elapsed)
    if editToken then
      if NightCoopSdk.Send(ID, -2, R.CHANNEL, editToken, true) >= 0 then
        R.sent(M.sourceEdits, editToken)
      end
    end
    if M.elapsed >= M.nextStats then
      M.nextStats = M.elapsed + 15
      log('SDK delivery: events ' .. M.incoming .. '; messages ' .. M.messages .. '; accepted slot maps ' .. M.accepted)
    end
    local payload = sourcePayload()
    if payload and (payload ~= M.lastSent or M.elapsed >= M.nextSend) then
      local result = NightCoopSdk.Send(ID, -2, CHANNEL, payload, true)
      if result >= 0 then M.lastSent, M.nextSend = payload, M.elapsed + 5 end
    end
    updateActors()
  end)
end)
registerForEvent('onShutdown', function()
  for _, entry in pairs(M.actors) do release(entry) end
  protect('SDK shutdown', function() if M.registered then NightCoopSdk.UnregisterMod(ID) end end)
  M.actors, M.snapshots, M.edits = {}, {}, {}
end)
return M
