---@param req Request
---@param ip string
---@param accepted table<string, boolean>?
---@param banned table<string, boolean>?
---@return boolean, string?
function route(req, ip, accepted, banned)
    local path = "route" .. req.path .. ".lua"
    local chunk, err = loadfile(path)
    if not chunk then
        return false, err
    end
    local ok, f = pcall(chunk)
    if not ok then
        return ok, f
    end
    return pcall(f, req, ip, accepted, banned)
end
