---@class timFits.Entry
---@field index integer
---@field chunks table<integer,string>

---@class timFits.Outfit
---@field raw string[]
---@field cacheName string

---@class timFits
---@field maxBuffer integer
---@field resyncTimer integer
---@field Received table<string,timFits.Entry>
---@field cache table<string,Texture>
---@field callback fun(tex: Texture)
---@field receiver fun(chunk: integer, max:integer)
---@field outfits timFits.Outfit[]
---@field index integer
---@field selected integer
---@field scrolled integer
---@field Action Action
local timFits = {
    maxBuffer = 1024,
    resyncTimer = 20,

    Received = {},
    cache = {},
    callback = function(tex) end,
    receiver = function(chunk,max) end,
}

---@param byteArray string
---@return string
local function decode(byteArray)
    local buf = data:createBuffer()
    buf:writeByteArray(byteArray)
    buf:setPosition(0)

    local base64 = buf:readBase64()
    buf:close()
    return base64
end

---@param id string
---@param data string
---@param chunk integer
---@param max integer
function pings.timFits_Receive(id,data,chunk,max)
    if timFits.cache[id] then timFits.callback(timFits.cache[id]) return end
    local entry = timFits.Received[id]
    if not entry then
        timFits.Received[id] = {index = 0,chunks = {}}
        entry = timFits.Received[id]
    end
    entry.chunks[chunk] = data
    entry.index = (1+entry.index%max)
    timFits.receiver(chunk,max)
    if entry.index == max then
        local function fail(err)
            entry.index = 0
            entry.chunks = {}
        end
        local ok,concatResults = pcall(table.concat,entry.chunks)
        if not ok then fail(decodeResults) return end
        local ok,decodeResults = pcall(decode,concatResults)
        if not ok then fail(decodeResults) return end
        local ok,readResults = pcall(textures.read,textures,id,decodeResults)
        if not ok then fail(readResults) return end
        timFits.callback(readResults)
        timFits.cache[id] = readResults
    end
end

---@type fun(str: string, size:integer):string[]
local splitString
---@type fun(path: string):string
local getByteArray


---@param path string path to textures
---@param actionWheel page to put the actionWheel in
function timFits:initialize(path,actionWheel)
    if not host:isHost() then return end
    timFits.outfits = {}
    timFits.Index = 1
    timFits.selected = config:load("timFits_index") or 1
    timFits.scrolled = 1
    assert(actionWheel ~= nil,"§c§l[TimFits]§c Given actionwheel is nil")
    local list = file:list(path)
    assert(list and #list ~= 0,"§c§l[TimFits]§c Path has no files or Path is nil")
    for i,id in pairs(list) do
        if id:match("%.png$") then
            local path = path.."/"..id
            local ok,results = pcall(function() return splitString(getByteArray(path),timFits.maxBuffer) end)
            if ok then
                timFits.outfits[i] = {
                    raw = results,
                    cacheName = path:match("([^/]+)%.png$"),
                }
            else
                log("§c§l[TimFits]§c failed read data from path: "..path)
            end
        end
    end

    local Title = {{text = "Outfits:\n",color = "#df5d40"}}
    for i,Outfits in pairs(timFits.outfits) do
        Title[#Title + 1] = {text = "> ",color = i == 1 and "#df5d40" or "#543630"}
        Title[#Title + 1] = {
            text = Outfits.cacheName .. (i==#timFits.outfits and "" or "\n"),
            color = "#be4242"
        }
    end

    timFits.Action = actionWheel:newAction()
        :item("minecraft:leather_chestplate")
        :title(toJson(Title))
        :setOnScroll(function(dir)
            timFits.scrolled = ((timFits.scrolled- 1 - dir)% #timFits.outfits) + 1
            for i,outfits in pairs(timFits.outfits) do
                local index = Title[(1+(i-1)*2+1)]
                index.color = i == timFits.scrolled and "#dd5a5a" or "#543630"
            end
            timFits.Action:title(toJson(Title))
        end)
        :setOnLeftClick(function()
            timFits.selected = timFits.scrolled
            config:save("timFits_index",timFits.scrolled)
        end)

    events.TICK:register(function()
        if world:getTime() % timFits.resyncTimer == 0 then
            local entry = timFits.outfits[timFits.selected]
            if not entry then return end
            local max = #entry.raw
            pings.timFits_Receive(entry.cacheName,entry.raw[timFits.Index],timFits.Index,max)
            timFits.Index = (1+timFits.Index%max)
        end
    end,"TimFits_Tick")
end

if host:isHost() then
    function splitString(str,size)
        local output = {}
        for i=1,#str,size do
            output[#output + 1] = str:sub(i,i+size-1)
        end
        return output
    end
    function getByteArray(path)
        local buf,stream = data:createBuffer(),file:openReadStream(path)
        buf:readFromStream(stream)
        buf:setPosition(0)
        local output = buf:readByteArray()
        buf:close()
        return output
    end
end

return timFits