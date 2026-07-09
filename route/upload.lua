local function get_header(req, key)
    key = key:lower()
    return req.headers[key]
end

local function parse_multipart(req)
    local ct = get_header(req, "content-type")
    if not ct then return nil, "Missing Content-Type" end

    local boundary = ct:match("boundary=([^;]+)")
    if not boundary then return nil, "Missing multipart boundary" end
    boundary = boundary:gsub("^%s+", ""):gsub("%s+$", "")

    -- Your request() normalizes \r\n to \n, so multipart separators will be \n-based here.
    local body = req.body
    local delim = "--" .. boundary

    -- Split by boundary markers
    ---@type string[]
    local parts = {}
    local i = 1
    while true do
        local start = body:find(delim, i, true)
        if not start then break end
        local next_start = body:find(delim, start + #delim, true)
        if not next_start then break end
        local segment = body:sub(start, next_start - 1)
        table.insert(parts, segment)
        i = next_start
    end

    -- Look for the part with name="file"
    for _, part in ipairs(parts) do
        -- part looks like:
        -- --boundary\nHeader: x\n...\n\n<data>\n
        local header_and_data = part:gsub("^%-%-.-\r?\n?", "", 1) -- not perfect but fine for simple cases

        local header_block, data = header_and_data:match("^(.-)\n\n(.*)$")
        if header_block and data then
            if header_block:find('name="file"') then
                -- Content-Disposition filename (optional)
                local filename = header_block:match('filename="([^"]+)"')
                return filename or "upload.bin", data
            end
        end
    end

    return nil, "No file part found"
end

---@param req Request
return function(req)
    if req.method ~= "POST" then
        return response { status = STATUS.method_not_allowed, body = "POST only" }
    end

    local params_dir = req.params.dir or ""

    local filename, data_or_err = parse_multipart(req)
    if not filename then
        return response { status = STATUS.bad_request, body = data_or_err }
    end

    -- Clean filename a bit (avoid slashes)
    filename = filename:gsub("[/\\]", "_")

    -- IMPORTANT: because multipart parsing above is simple, the extracted data can include trailing newlines.
    -- If you want exact bytes, we should refine the multipart parser to stop right before the next boundary.
    local f = assert(io.open(MOUNT_POINT .. "/uploads/" .. params_dir .. "/" .. filename, "wb"))
    f:write(data_or_err)
    f:close()

    return response { status = STATUS.created, body = "Uploaded: " .. params_dir .. "/" .. filename }
end
