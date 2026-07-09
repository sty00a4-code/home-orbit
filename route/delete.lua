---@param req Request
return function(req)
    if req.method ~= "POST" then
        return response { status = STATUS.method_not_allowed, body = "POST only" }
    end

    local _, err = sh(("rm -rf %q"):format(MOUNT_POINT .. "/uploads/" .. req.body))
    if err then
        return response { status = STATUS.not_found, body = "Not Found: " .. req.body }
    else
        return response { status = STATUS.ok, body = "Deleted: " .. req.body }
    end
end
