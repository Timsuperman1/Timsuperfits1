# Minecraft but you put on clothes
Pinging textures/outfits from data folder

# Installation
- 1:setup a data folder (Make a folder in the figura path)
- 2"in the data folder add a folder and put all ur textures in there (for this example I'll use timFits)

### The file structure
├─── figura\
└─── data\
└─── timFits

3: configure the functions in timFits.lua 
### Example
```lua
callback = function(tex) models.model.root:setPrimaryTexture("CUSTOM",tex) end
receiver = function(chunk,max) host:setActionbar(string.format("recieved: %d max: %d",chunk,max)) end
```
- 4:Paste the following snippit into ur `script.lua` u can change the page to any page you desire

```lua
local Timfits = require("timFits")

local page = action_wheel:newPage()
action_wheel:setPage(page)

Timfits:initialize("timFits",page)
```
