-- Original version copyright (c) 2024 Armchair Developers, MIT License
-- Modified by AdamRaichu

local Http = require "http_server"
local HttpServer = Http.Server
local HttpRouter = Http.Router

local requestRouter = HttpRouter.new()
local port = tonumber(os.getenv("DISCORD_PORT")) or 3060

HttpServer.new(port, function(req)
    requestRouter:handleRequest(req)
end)

return requestRouter
