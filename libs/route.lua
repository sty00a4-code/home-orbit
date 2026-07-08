---@param req Request
---@return boolean, string?
function route(req)
    local path = "route" .. req.path .. ".lua"
    local chunk, err = loadfile(path)
    if not chunk then
        return false, err
    end
    local ok, f = pcall(chunk)
    if not ok then
        return ok, f
    end
    print(f, req)
    return pcall(f, req)
end
