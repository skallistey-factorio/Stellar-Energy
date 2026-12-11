local M = {}
function M.factor(record)
  return record and record.performance or 1
end
return M
