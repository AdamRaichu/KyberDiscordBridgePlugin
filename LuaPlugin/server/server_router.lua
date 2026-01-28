-- Original version copyright (c) 2024 Armchair Developers, MIT License
-- Modified by AdamRaichu

local Http = require "http_server"
local HttpServer = Http.Server
local HttpRouter = Http.Router

local requestRouter = HttpRouter.new()

HttpServer.new(3060, function(req)
    requestRouter:handleRequest(req)
end)

return requestRouter
