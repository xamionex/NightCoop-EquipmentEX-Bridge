local P = {}
local function integer(s, lo, hi)
  local n = tonumber(s)
  if not n or n ~= math.floor(n) or n < lo or n > hi then return nil end
  return n
end
function P.encode(flat)
  if #flat > 108 or #flat % 2 ~= 0 then return nil end
  local parts = {}
  for i = 1, #flat, 2 do
    local a, b = flat[i], flat[i + 1]
    parts[#parts + 1] = string.format('%.0f,%d:%.0f,%d;', tonumber(a.hash), tonumber(a.length), tonumber(b.hash), tonumber(b.length))
  end
  return 'NCP5|' .. table.concat(parts)
end
function P.decode(payload)
  if type(payload) ~= 'string' or #payload > 4096 or payload:sub(1, 5) ~= 'NCP5|' then return nil end
  local result, seenSlots, seenItems, pos = {}, {}, {}, 6
  while pos <= #payload do
    if #result >= 108 then return nil end
    local a, b, h, n, stop = payload:match('^(%d+),(%d+):(%d+),(%d+);()', pos)
    if not stop then return nil end
    a, b, h, n = integer(a, 0, 4294967295), integer(b, 1, 255), integer(h, 0, 4294967295), integer(n, 1, 255)
    if not a or not b or not h or not n then return nil end
    local slot, item = a .. ':' .. b, h .. ':' .. n
    if seenSlots[slot] or seenItems[item] then return nil end
    seenSlots[slot], seenItems[item] = true, true
    result[#result + 1], result[#result + 2] = {hash = a, length = b}, {hash = h, length = n}
    pos = stop
  end
  return result
end
function P.unhex(s)
  if type(s) ~= 'string' or #s > 8192 or #s % 2 ~= 0 or s:find('[^%da-fA-F]') then return nil end
  return (s:gsub('..', function(h) return string.char(tonumber(h, 16)) end))
end
function P.event(line)
  if type(line) ~= 'string' then return nil end
  local kind, peer, channel, entity, ref, removed, key, payload = line:match('^(%-?%d+)\t(%-?%d+)\t(%-?%d+)\t([^\t]*)\t([^\t]*)\t([^\t]*)\t([^\t]*)\t([^\t]*)$')
  if tonumber(kind) ~= 2 then return nil end
  return tonumber(peer), tonumber(channel), P.unhex(payload)
end
function P.choose(candidates)
  if #candidates == 1 then return candidates[1].peer end
  local best, second = nil, -1
  for _, c in ipairs(candidates) do
    if not best or c.score > best.score then second, best = best and best.score or -1, c
    elseif c.score > second then second = c.score end
  end
  if best and best.count > 0 and best.score >= math.max(1, math.ceil(best.count * 0.75)) and best.score > second then return best.peer end
  return nil
end
return P
