-- BarVault saved-data schema guard.

local _, Helper = ...

Helper.SCHEMA = 1

function Helper.Migrate(db, fresh)
  Helper.savedTooNew = nil
  if fresh then
    db.schema = Helper.SCHEMA
    return true
  end
  local raw = tonumber(db.schema)
  local from = (raw and raw == raw and raw ~= math.huge and raw ~= -math.huge) and raw or 1
  if from > Helper.SCHEMA then
    Helper.savedTooNew = from
    return false
  end
  db.schema = Helper.SCHEMA
  return true
end
