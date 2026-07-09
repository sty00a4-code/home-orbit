local socket = require "socket"
require "libs"
require "std"

local function mount_partition(dev, mount_point)
    sh(('sudo mkdir -p "%s"'):format(mount_point))
    sh(('sudo mount "%s" "%s"'):format(dev, mount_point))
end

local function basename_dev(dev)
    return dev:match("([^/]+)$") or dev
end

local function get_mountpoint_for_dev(dev)
    -- first non-empty mountpoint (if mounted)
    local out = sh(('lsblk -rno MOUNTPOINT "%s" 2>/dev/null'):format(dev)) or ""
    for line in out:gmatch("[^\r\n]+") do
        if line ~= "" then return line end
    end
    return nil
end

local dev = arg and arg[1]
if not dev or dev == "" then
    print("Usage: server.lua /dev/sdXn")
    os.exit(1)
end

if dev:sub(1, 5) ~= "/dev/" then
    dev = "/dev/" .. dev
end

MOUNT_POINT = ("/mnt/usb/" .. basename_dev(dev))

-- mount if needed
do
    local mp = get_mountpoint_for_dev(dev)
    if mp and mp ~= "" then
        MOUNT_POINT = mp
    else
        -- try mounting to our chosen mount_point
        mount_partition(dev, MOUNT_POINT)
    end
end

-- Ensure uploads exists on the mounted storage, and make ./uploads point to it
local uploads_dir = MOUNT_POINT .. "/uploads"
sh(('sudo mkdir -p "%s"'):format(uploads_dir))

-- Replace local ./uploads with symlink to mounted uploads_dir
if path_type("uploads") ~= "directory" and path_type("uploads") ~= "symlink" then
    sh('rm -rf "uploads" 2>/dev/null || true')
    sh(('ln -s "%s" "uploads"'):format(uploads_dir))
end

local server = assert(socket.bind("*", 8000))
local IP, PORT = server:getsockname()
print(("[SERVE] http://%s:%s"):format(IP, PORT))

local accepted = {
    ["127.0.0.1"] = true,
}
local banned = {}
while true do
    local success, err = pcall(function()
        local client = server:accept()
        if client then
            client:settimeout(30)
            local ip, port = client:getpeername()
            if banned[ip] then
                print(("[BANNED CLIENT] %s:%s"):format(ip, port))
                goto continue
            else
                print(("[CLIENT] %s:%s"):format(ip, port))
            end
            local header_blob, err = recv_crlf(client)
            if not header_blob then
                client:send(response { status = STATUS.not_acceptable, body = err or "ERROR 1" })
                goto continue
            end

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
            if accepted[ip] then
                if req.path == "/" then
                    req.path = "/home"
                end

                local ok, res = route(req, ip, accepted, banned)
                if not ok then
                    client:send(response {
                        status = STATUS.internal_server_error,
                        body = res or "ERROR 2"
                    })
                    goto continue
                end
                client:send(res)
            elseif req.path == "/accept" then
                local ok, res = route(req, ip, accepted, banned)
                if not ok then
                    client:send(response {
                        status = STATUS.internal_server_error,
                        body = res or "ERROR 3"
                    })
                    goto continue
                end
                client:send(res)
            else
                req = {
                    method = "GET",
                    path = "/accept"
                }
                local ok, res = route(req, ip, accepted, banned)
                if not ok then
                    client:send(response {
                        status = STATUS.internal_server_error,
                        body = res or "ERROR 3"
                    })
                    goto continue
                end
                client:send(res)
            end
        end
        ::continue::
        client:close()
    end)
    if not success then
        print("[ERROR] " .. err)
    end
end
