-- Read-only diagnostics. Does not move, dig, place, suck, drop, or consume.
local lines = {}

local function add(value)
    lines[#lines + 1] = tostring(value)
end

local function addValue(label, value)
    add(label .. " = " .. textutils.serialize(value))
end

add("=== HARVESTER DIAGNOSTIC ===")
add("READ ONLY: the world and inventory will not be changed.")
add("Run while the turtle is directly above a crop.")
add("")
if _HOST then add("Host: " .. tostring(_HOST)) end
if _CC_VERSION then add("CC:Tweaked version: " .. tostring(_CC_VERSION)) end

local found, block = turtle.inspectDown()
add("inspectDown found block: " .. tostring(found))
if found then
    addValue("Block name", block.name)
    addValue("Block state", block.state)
    addValue("Block tags", block.tags)
    add("Detected age: " .. tostring(block.state and block.state.age))
else
    add("There is no block directly below the turtle.")
end

add("")
add("=== TURTLE INVENTORY ===")
add("Selected slot: " .. tostring(turtle.getSelectedSlot()))
for slot = 1, 16 do
    local count = turtle.getItemCount(slot)
    if count > 0 then
        add("Slot " .. slot .. " (" .. count .. "): " .. textutils.serialize(turtle.getItemDetail(slot, true)))
    end
end
add("")
add("=== END ===")
add("Use UP/DOWN to scroll one line.")
add("Use LEFT/RIGHT for previous/next page.")
add("Press Q or ENTER to quit.")

-- Wrap long serialized values so they fit the terminal width.
local width, height = term.getSize()
local wrapped = {}
for _, line in ipairs(lines) do
    if line == "" then
        wrapped[#wrapped + 1] = ""
    else
        while #line > width do
            wrapped[#wrapped + 1] = string.sub(line, 1, width)
            line = string.sub(line, width + 1)
        end
        wrapped[#wrapped + 1] = line
    end
end

local pageHeight = math.max(1, height - 2)
local firstLine = 1
local maxFirst = math.max(1, #wrapped - pageHeight + 1)

local function draw()
    term.setCursorPos(1, 1)
    term.clear()
    for row = 1, pageHeight do
        local index = firstLine + row - 1
        term.setCursorPos(1, row)
        term.write(wrapped[index] or "")
    end
    term.setCursorPos(1, height)
    term.clearLine()
    term.write("Lignes " .. firstLine .. "-" .. math.min(firstLine + pageHeight - 1, #wrapped)
        .. "/" .. #wrapped .. " | Haut/Bas: defiler | Q: quitter")
end

draw()
while true do
    local _, key = os.pullEvent("key")
    if key == keys.q or key == keys.enter then
        term.clear()
        term.setCursorPos(1, 1)
        print("Diagnostic termine. Tu peux relancer test pour revoir le resultat.")
        break
    elseif key == keys.up then
        firstLine = math.max(1, firstLine - 1)
        draw()
    elseif key == keys.down then
        firstLine = math.min(maxFirst, firstLine + 1)
        draw()
    elseif key == keys.left then
        firstLine = math.max(1, firstLine - pageHeight)
        draw()
    elseif key == keys.right then
        firstLine = math.min(maxFirst, firstLine + pageHeight)
        draw()
    end
end
