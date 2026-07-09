return function(req)
    return response {
        status = STATUS.ok,
        body = WRAPPER {
            h1 { "HOME" },
            a { href = "/file", "File Server" }
        }
    }
end
