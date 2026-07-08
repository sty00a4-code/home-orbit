local socket = require "socket"
local libs = require "libs"

local server = assert(socket.bind("*", 8080))
local IP, PORT = server:getsockname()
print(("[SERVE] http://%s:%s"):format(IP, PORT))

while true do
    local client = server:accept()
    do
        client:settimeout(5)
        local msg = client:receive()
        if not msg then
            goto continue
        end

        local req, err = request(msg)
        if not req then
            client:send(response {
                status = STATUS.not_acceptable,
                body = err or "ERROR 1"
            })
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
