local MessageQueue = {}
MessageQueue.__index = MessageQueue

-- CONFIGURATION
local MAX_MESSAGE_COUNT = 1000

function MessageQueue.new()
    local obj = setmetatable({}, MessageQueue)
    obj.messages = {}
    obj.head = 1

    obj.nextId = 1
    obj.buffer = {}

    return obj
end

function MessageQueue:add(content)
    local msg = {
        id = self.nextId,
        timestamp = os.time(),
        content = content
    }
    self.nextId = self.nextId + 1

    table.insert(self.buffer, msg)

    -- Maintain max size
    if #self.buffer > MAX_MESSAGE_COUNT then
        table.remove(self.buffer, 1)
    end
end

function MessageQueue:getSince(lastId)
    lastId = tonumber(lastId) or 0
    local result = {}

    for _, msg in ipairs(self.buffer) do
        if msg.id > lastId then
            table.insert(result, msg)
        end
    end

    return result
end

return MessageQueue
