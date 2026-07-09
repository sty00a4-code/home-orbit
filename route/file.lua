local function listdir(path)
    local cmd = 'ls -a1 -- "' .. path .. '"'
    local p = io.popen(cmd, 'r')
    if not p then return nil, 'popen failed' end

    local t = {}
    for line in p:lines() do
        if line ~= '.' and line ~= '..' then
            t[#t + 1] = line
        end
    end
    p:close()
    return t
end
local function path_type(p)
    local cmd = 'stat -c "%F" -- "' .. p .. '" 2>/dev/null'
    local f = io.popen(cmd, "r")
    if not f then return nil, "popen failed" end
    local t = f:read("*l")
    f:close()
    if not t or t == "" then return nil, "not found" end
    return t
end

---@param req Request
return function(req)
    local files = {
        class = "dir"
    }
    local params_dir = req.params.path or ""
    local path = "uploads/" .. params_dir
    local dir = listdir(path)
    if dir then
        for _, name in ipairs(dir) do
            if path_type(path .. "/" .. name) == "directory" then
                files[#files + 1] = li {
                    class = "folder",
                    a {
                        href = "/file?path=" .. params_dir .. "/" .. name,
                        "> " .. name
                    }
                }
            end
        end
        for _, name in ipairs(dir) do
            if path_type(path .. "/" .. name) == "regular file" then
                files[#files + 1] = li {
                    class = "file",
                    a {
                        href = "/download?path=" .. params_dir .. "/" .. name,
                        name
                    }
                }
            end
        end
    end
    return response {
        status = STATUS.ok,
        body = WRAPPER {
            h1 { "FILE SERVER" },
            div {
                class = "card",
                label {
                    class = "select",
                    ["for"] = "file",
                    "Upload File"
                },
                input {
                    id = "file",
                    type = "file",
                    hidden = true,
                },
            },
            div {
                class = "card",
                ul(files)
            },
            script { [[
                const fileInput = document.getElementById("file");
                fileInput.addEventListener("change", async () => {
                    const f = fileInput.files[0];
                    const form = new FormData();
                    form.append("file", f, f.name); // key must match server parser: "file"
                    const res = await fetch("/upload", {
                        method: "POST",
                        body: form
                    });
                    alert(await res.text());
                    fileInput.value = "";
                });
            ]] },
        }
    }
end
