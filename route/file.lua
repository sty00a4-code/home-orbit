---@param req Request
return function(req)
    local files = {
        class = "dir"
    }
    local params_dir = req.params.path or ""
    local path = MOUNT_POINT .. "/uploads/" .. params_dir
    local dir = listdir(path)
    if dir then
        for _, name in ipairs(dir) do
            if path_type(path .. "/" .. name):sub(1, 9) == "directory" then
                files[#files + 1] = li {
                    class = "folder",
                    button {
                        class = "delete",
                        onclick = ("del('%s')"):format(params_dir .. "/" .. name),
                        "Del"
                    },
                    a {
                        href = "/file?path=" .. params_dir .. "/" .. name,
                        "> " .. name
                    },
                }
            end
        end
        for _, name in ipairs(dir) do
            if path_type(path .. "/" .. name):sub(1, 12) == "regular file" then
                files[#files + 1] = li {
                    class = "file",
                    button {
                        class = "delete",
                        onclick = ("del('%s')"):format(params_dir .. "/" .. name),
                        "Del"
                    },
                    a {
                        href = "/download?path=" .. params_dir .. "/" .. name,
                        name
                    },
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
            script { ([[
                const fileInput = document.getElementById("file");
                fileInput.addEventListener("change", async () => {
                    const f = fileInput.files[0];
                    const form = new FormData();
                    form.append("file", f, f.name); // key must match server parser: "file"
                    const res = await fetch("/upload?dir=%s", {
                        method: "POST",
                        body: form
                    });
                    alert(await res.text());
                    fileInput.value = "";
                });
                async function del(path) {
                    const res = await fetch("/delete", {
                        method: "POST",
                        body: path
                    });
                    alert(await res.text());
                }
            ]]):format(params_dir) },
        }
    }
end
