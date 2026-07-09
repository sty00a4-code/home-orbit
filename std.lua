function WRAPPER(opts)
    local file = assert(io.open("style.css", "r"))
    local STYLE = file:read("a")
    file:close()
    return "<!DOCTYPE html>" .. tostring(html {
        head {
            meta { charset = "UTF-8" },
            meta { name = "viewport", content = "width=device-width, initial-scale=1.0" },
            style { STYLE },
        },
        body(opts),
    })
end

function string.sepOne(s, sep)
    local i1 = 0
    local i2 = #s + 1
    while i1 < #s do
        if s:sub(i1, i1 + #sep - 1) == sep then
            i1 = i1 - 1
            i2 = i1 + #sep + 1
            break
        end
        i1 = i1 + 1
    end
    return s:sub(1, i1), s:sub(i2)
end
