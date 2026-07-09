local socket = require "socket"
require "libs"
require "std"

local server = assert(socket.bind("*", 8000))
local IP, PORT = server:getsockname()
print(("[SERVE] http://%s:%s"):format(IP, PORT))

while true do
    local client = server:accept()
    do
        client:settimeout(30)
        local header_blob, err = recv_crlf(client)
        if not header_blob then
            client:send(response { status = STATUS.not_acceptable, body = err or "ERROR 1" })
            goto continue
        end

        -- parse Content-Length from the header_blob (so we know how many bytes to read next)
        local cl = header_blob:match("[Cc]ontent%-[Ll]ength:%s*(%d+)")
        local content_len = cl and tonumber(cl) or 0

        local body = ""
        if content_len > 0 then
            local remaining = content_len
            while remaining > 0 do
                local chunk = client:receive(math.min(65536, remaining))
                if not chunk then
                    goto continue
                end
                body = body .. chunk
                remaining = remaining - #chunk
            end
        end

        local msg = header_blob .. body
        local req, err = request(msg)
        if not req then
            client:send(response { status = STATUS.not_acceptable, body = err or "ERROR 1" })
            goto continue
        end
        if req.path == "/favicon.ico" then
            client:send(response {
                status = STATUS.ok,
                body = ""
            })
            goto continue
        end
        if req.path == "/" then
            req.path = "/home"
        end

        local ok, res = route(req)
        if not ok then
            client:send(response {
                status = STATUS.internal_server_error,
                body = res or "ERROR 2"
            })
            goto continue
        end
        client:send(res)
    end
    ::continue::
    client:close()
end
