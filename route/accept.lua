---@param req Request
return function(req, ip, accepted, banned)
    if req.method == "GET" then
        return response {
            status = STATUS.ok,
            body = WRAPPER {
                div {
                    class = "card",
                    input {
                        type = "password",
                        id = "pass",
                        name = "password",
                        required = true,
                    },
                    button {
                        id = "login",
                        onclick = "login()",
                        "Enter"
                    }
                },
                script { [[
                    const passInput = document.getElementById("pass");
                    async function login() {
                        const res = await fetch("/accept", {
                            method: "POST",
                            body: passInput.value
                        });
                        alert(await res.text());
                    }
                ]] }
            }
        }
    elseif req.method == "POST" then
        local file = assert(io.open("PASSWORD", "r"))
        local password = file:read("a")
        file:close()
        if password == req.body then
            accepted[ip] = true
        else
            banned[ip] = true
        end
        return response { status = STATUS.ok, body = "Logged In" }
    end
end
