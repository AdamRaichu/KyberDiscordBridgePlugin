local requestRouter = require "server_router"
local MessageQueue = require "message_queue"
local queue = MessageQueue.new()

local function serializeMessages(messages)
    local parts = {}
    table.insert(parts, "[")
    for i, msg in ipairs(messages) do
        if i > 1 then table.insert(parts, ",") end

        local content = tostring(msg.content)
        content = content:gsub('\\', '\\\\')
        content = content:gsub('"', '\\"')
        content = content:gsub('\n', '\\n')
        content = content:gsub('\r', '\\r')
        content = content:gsub('\t', '\\t')

        table.insert(parts, string.format('{"id":%d,"timestamp":%d,"content":"%s"}',
            msg.id,
            msg.timestamp,
            content
        ))
    end
    table.insert(parts, "]")
    return table.concat(parts)
end

EventManager.Listen("ServerPlayer:SendMessage", function(serverPlayer, message)
    queue:add("[CHAT] **" .. serverPlayer.name .. ":** " .. message)
end)

EventManager.Listen("ServerPlayer:Joined", function(player)
    queue:add("**" .. player.name .. "** joined the server! Current player count: " .. #PlayerManager.GetPlayers())
end)

EventManager.Listen("ServerPlayer:Disconnect", function(player)
    queue:add("**" .. player.name .. "** left the server! Current player count: " .. #PlayerManager.GetPlayers())
end)

EventManager.Listen("ServerPlayer:Killed", function(player, killer, weaponName)
    queue:add("**" ..
        player.name ..
        "** was killed by **" ..
        (killer and killer.name or "_nokiller") .. "** using **" .. (weaponName or "_noweapon") .. "**!")
end)

EventManager.Listen("Level:Complete", function()
    queue:add("Level completed!")
end)

EventManager.Listen("Level:Loaded", function(level, mode)
    queue:add("Level loaded: " .. level .. " (" .. mode .. ")")
end)

EventManager.Listen("Server:Init", function()
    queue:add("----- Server started -----")
end)

requestRouter:handle("GET", "/test", function(req)
    print("Received request for /test")
    queue:add("Test message")
    req:send("Test message", "application/json")
end)

requestRouter:handle("GET", "/messages", function(req)
    local lastId = req.headers["x-last-id"] or 0
    local messages = queue:getSince(lastId)
    local json = serializeMessages(messages)

    req:send(json, "application/json")
end)

requestRouter:handle("GET", "/broadcast", function(req)
    Console.Execute("Kyber.Broadcast " .. req.headers["x-message"])
    req:sendNoContent()
end)

requestRouter:handle("GET", "/other-command", function(req)
    Console.Execute(req.headers["x-command"])
    req:sendNoContent()
end)

require "shutdown"
