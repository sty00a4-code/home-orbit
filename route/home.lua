return function(req)
    return response {
        status = STATUS.ok,
        body = "<!DOCTYPE html>" .. tostring(html {
            head {
                meta { charset = "UTF-8" },
                meta { name = "viewport", content = "width=device-width, initial-scale=1.0" },
            },
            body {
                h1 { "HOME" }
            },
        })
    }
end
