-- Photo-edit notifications only. Slot records still use the existing NCP5 map.
local R = { CHANNEL = 3, QUIET = 0.8, SETTLE = 1.0, FOLLOWUP = 2.0 }

function R.new(nonce)
  return {nonce = tostring(nonce), sequence = 0, values = {}}
end

function R.observe(state, key, value, now)
  if type(key) ~= 'number' or key ~= math.floor(key) or key < 0 or key > 4294967295
    or type(value) ~= 'number' or value ~= value or math.abs(value) == math.huge then return false end
  if state.values[key] == value then return false end
  state.values[key], state.sequence, state.changed = value, state.sequence + 1, now
  return true
end

function R.outgoing(state, now)
  if not state.changed or now - state.changed < R.QUIET then return nil end
  local token = 'NCR1:' .. state.nonce .. ':' .. string.format('%.0f', state.sequence)
  if token ~= state.sent then return token end
end

function R.sent(state, token)
  state.sent = token
end

function R.accept(previous, payload, now)
  if type(payload) ~= 'string' or #payload > 40 then return nil end
  local nonce, sequence = payload:match('^NCR1:(%d+):(%d+)$')
  if not nonce or #nonce > 12 or #sequence > 10 then return nil end
  sequence = tonumber(sequence)
  if sequence < 1 or sequence > 2147483647 then return nil end
  if previous and previous.nonce == nonce and sequence <= previous.sequence then return nil end
  return {nonce = nonce, sequence = sequence, token = payload, at = now}
end

-- Two passes per settled edit, independently per actor. A new revision replaces
-- the old schedule; duplicate keepalives never create an endless refresh loop.
function R.due(entry, pulse, now)
  if not pulse then return false end
  if entry.editToken ~= pulse.token then
    entry.editToken, entry.editPasses, entry.editAt = pulse.token, 2, pulse.at + R.SETTLE
  end
  if entry.editPasses == 0 or now < entry.editAt then return false end
  entry.editPasses, entry.editAt = entry.editPasses - 1, now + R.FOLLOWUP
  return true
end

return R
