-- Read-only diagnostics for the block below a CC:Tweaked turtle.
-- This program does not move, dig, place, suck, drop, or consume items.

local function printValue(label, value)
    print(label .. " = " .. textutils.serialize(value))
end

print("=== HARVESTER DIAGNOSTIC ===")
print("This is read-only: it will not change the world or inventory.")
print("Stand the turtle directly above one crop, then run this program.")
print("")

if _HOST then
    print("Host: " .. tostring(_HOST))
end
if _CC_VERSION then
    print("CC:Tweaked version: " .. tostring(_CC_VERSION))
end

local found, block = turtle.inspectDown()
print("inspectDown found block: " .. tostring(found))

if found then
    printValue("Block name", block.name)
    printValue("Block state", block.state)
    printValue("Block tags", block.tags)
    print("Detected age: " .. tostring(block.state and block.state.age))
else
    print("There is no block directly below the turtle.")
end

print("")
print("=== TURTLE INVENTORY ===")
print("Selected slot: " .. tostring(turtle.getSelectedSlot()))

for slot = 1, 16 do
    local count = turtle.getItemCount(slot)
    if count > 0 then
        local item = turtle.getItemDetail(slot, true)
        print("Slot " .. slot .. " (" .. count .. "): " .. textutils.serialize(item))
    end
end

print("")
print("=== END ===")
print("Send me all the text above. Run separately above an immature crop")
print("and a mature crop if you can, and label which output is which.")
