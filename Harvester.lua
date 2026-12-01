local rowLength = 7
local totalRows = 7
local matureAge = 7

local harvestMysticalCrops = true

-- Extra fuel beyond one complete farming cycle.
local fuelBuffer = 100

-- Only used when the fuel chest is empty.
local fuelRetryDelay = 10


--------------------------------------------------
-- DIRECTION TRACKING
--------------------------------------------------

local NORTH = 0
local EAST = 1
local SOUTH = 2
local WEST = 3

-- Turtle must begin facing toward the top of the diagram.
local heading = NORTH


local function turnLeft()
    turtle.turnLeft()
    heading = (heading + 3) % 4
end


local function turnRight()
    turtle.turnRight()
    heading = (heading + 1) % 4
end


local function turnTo(targetDirection)
    local difference = (targetDirection - heading) % 4

    if difference == 1 then
        turnRight()

    elseif difference == 2 then
        turnRight()
        turnRight()

    elseif difference == 3 then
        turnLeft()
    end
end


local function opposite(direction)
    return (direction + 2) % 4
end


--------------------------------------------------
-- ITEM COLLECTION
--------------------------------------------------

local function collectAvailableDrops()
    while turtle.suckDown() do
        -- Continue until no more items can be collected.
    end
end


local function collectFreshDrops()
    -- Give newly spawned drops time to appear.
    sleep(0.4)

    local emptyAttempts = 0

    while emptyAttempts < 6 do
        local collected = turtle.suckDown()

        if collected then
            emptyAttempts = 0
        else
            emptyAttempts = emptyAttempts + 1
            sleep(0.12)
        end
    end
end


--------------------------------------------------
-- MOVEMENT
--------------------------------------------------

local function moveForward()
    local moved, reason = turtle.forward()

    if not moved then
        print(
            "Could not move: "
            .. (reason or "unknown reason")
        )

        return false
    end

    -- Collect anything scattered onto this tile.
    collectAvailableDrops()

    return true
end


local function moveSteps(amount)
    for step = 1, amount do
        if not moveForward() then
            return false
        end
    end

    return true
end


--------------------------------------------------
-- HARVESTING
--------------------------------------------------

local function harvestBelow()
    -- Collect drops from neighboring plants first.
    collectAvailableDrops()

    local found, crop = turtle.inspectDown()

    if not found then
        return true
    end

    local age = crop.state and crop.state.age
    local isMysticalCrop = harvestMysticalCrops
        and crop.name
        and string.find(crop.name, "mysticalagriculture:", 1, true) == 1
        and string.find(crop.name, "_crop", 1, true) ~= nil

    -- The diagnostic on this turtle confirmed Mystical Agriculture age 0
    -- when immature and age 7 when mature. Wheat also matures at age 7.
    -- Never break a crop if its age is missing or below the mature threshold.
    if age == nil or age < matureAge then
        return true
    end

    local seedName = nil
    if crop.name == "minecraft:wheat" then
        seedName = "minecraft:wheat_seeds"
    elseif isMysticalCrop then
        seedName = string.gsub(crop.name, "_crop$", "_seeds")
    end

    -- Vanilla wheat does not always drop seeds. Require one seed before
    -- harvesting, so the turtle can always replant instead of leaving soil bare.
    local reserveSeedSlot = nil
    if seedName and not isMysticalCrop then
        for slot = 1, 16 do
            local item = turtle.getItemDetail(slot)
            if item and item.name == seedName and turtle.getItemCount(slot) > 0 then
                reserveSeedSlot = slot
                break
            end
        end

        if not reserveSeedSlot then
            print("Skipping " .. crop.name .. ": no seed available to replant.")
            return true
        end
    end

    local harvested, reason = turtle.digDown()

    if not harvested then
        print(
            "Could not harvest "
            .. (crop.name or "crop")
            .. ": "
            .. (reason or "unknown reason")
        )

        -- Do not stop the whole route over one crop.
        return true
    end

    collectFreshDrops()

    if seedName then
        local seedSlot = reserveSeedSlot

        if not seedSlot then
            for slot = 1, 16 do
                local item = turtle.getItemDetail(slot)

                if item and item.name == seedName and turtle.getItemCount(slot) > 0 then
                    seedSlot = slot
                    break
                end
            end
        end

        if seedSlot then
            turtle.select(seedSlot)
            local planted, plantReason = turtle.placeDown()

            if not planted then
                print("Could not replant " .. seedName .. ": " .. (plantReason or "unknown reason"))
            else
                print("Replanted " .. seedName .. ".")
            end
        else
            print("No matching seed to replant " .. (crop.name or "crop") .. ".")
        end
    end

    turtle.select(1)

    return true
end


--------------------------------------------------
-- OUTPUT CHEST
--------------------------------------------------

local function unloadAll()
    print("Unloading into home chest...")

    for slot = 1, 16 do
        turtle.select(slot)

        while turtle.getItemCount(slot) > 0 do
            local countBefore = turtle.getItemCount(slot)
            local dropped, reason = turtle.dropDown()

            if not dropped
                or turtle.getItemCount(slot) == countBefore then

                print(
                    "Could not unload slot "
                    .. slot
                    .. ": "
                    .. (reason or "Chest may be full")
                )

                return false
            end
        end
    end

    turtle.select(1)

    print("Unloading complete.")
    return true
end


--------------------------------------------------
-- AUTOMATIC REFUELING
--------------------------------------------------

local function ensureFuel(targetLevel)
    local fuelLevel = turtle.getFuelLevel()

    if fuelLevel == "unlimited" then
        return true
    end

    turtle.select(1)

    while fuelLevel < targetLevel do
        -- Pull exactly one item from the chest above.
        local pulled, pullReason = turtle.suckUp(1)

        if not pulled then
            print("Fuel chest is empty.")
            print(pullReason or "No fuel available.")
            return false
        end

        -- Test whether the item is valid fuel without consuming it.
        local validFuel = turtle.refuel(0)

        if not validFuel then
            local item = turtle.getItemDetail()

            print(
                "Invalid fuel item: "
                .. (
                    item
                    and item.name
                    or "unknown item"
                )
            )

            -- Put the invalid item back into the upper chest.
            turtle.dropUp()
            return false
        end

        local refueled, refuelReason = turtle.refuel(1)

        if not refueled then
            print(
                "Could not refuel: "
                .. (refuelReason or "unknown reason")
            )

            return false
        end

        fuelLevel = turtle.getFuelLevel()
    end

    print("Fuel level: " .. fuelLevel)
    return true
end


--------------------------------------------------
-- QUADRANT ROUTE
--------------------------------------------------

local function harvestQuadrant(
    quadrantName,
    forwardDirection,
    sideDirection
)
    print("")
    print("Starting " .. quadrantName .. " quadrant.")

    --------------------------------------------------
    -- ENTER QUADRANT
    --------------------------------------------------

    -- Move from the chest onto the cobblestone path.
    turnTo(forwardDirection)

    if not moveForward() then
        return false
    end

    -- Turn into the nearest farm tile.
    turnTo(sideDirection)

    if not moveForward() then
        return false
    end


    --------------------------------------------------
    -- HARVEST 7 x 7 AREA
    --------------------------------------------------

    local rowDirection = forwardDirection

    for row = 1, totalRows do
        print(
            "Harvesting row "
            .. row
            .. " of "
            .. totalRows
        )

        turnTo(rowDirection)

        for position = 1, rowLength do
            if not harvestBelow() then
                return false
            end

            if position < rowLength then
                if not moveForward() then
                    return false
                end
            end
        end

        if row < totalRows then
            -- Move one tile farther from the center path.
            turnTo(sideDirection)

            if not moveForward() then
                return false
            end

            -- Reverse direction for the next row.
            rowDirection = opposite(rowDirection)
        end
    end


    --------------------------------------------------
    -- RETURN HOME
    --------------------------------------------------

    print("Returning home...")

    -- Move back along the final row.
    turnTo(opposite(forwardDirection))

    if not moveSteps(rowLength - 1) then
        return false
    end

    -- Cross the quadrant and enter the center path.
    turnTo(opposite(sideDirection))

    if not moveSteps(totalRows) then
        return false
    end

    -- Move from the path onto the chest.
    turnTo(opposite(forwardDirection))

    if not moveForward() then
        return false
    end

    if not unloadAll() then
        return false
    end

    -- Restore the original home orientation.
    turnTo(NORTH)

    print(quadrantName .. " quadrant complete.")
    return true
end


local function runHarvestCycle()
    if not harvestQuadrant(
        "top-right",
        NORTH,
        EAST
    ) then
        return false
    end

    if not harvestQuadrant(
        "bottom-right",
        SOUTH,
        EAST
    ) then
        return false
    end

    if not harvestQuadrant(
        "bottom-left",
        SOUTH,
        WEST
    ) then
        return false
    end

    if not harvestQuadrant(
        "top-left",
        NORTH,
        WEST
    ) then
        return false
    end

    return true
end


--------------------------------------------------
-- MAIN LOOP
--------------------------------------------------

local function main()
    if totalRows % 2 == 0 then
        print("This route requires an odd number of rows.")
        return
    end

    local harvestingMoves =
        totalRows * (rowLength - 1)
        + (totalRows - 1)

    local returnMoves =
        (rowLength - 1)
        + totalRows
        + 1

    local movesPerQuadrant =
        2
        + harvestingMoves
        + returnMoves

    local requiredFuel = movesPerQuadrant * 4
    local targetFuel = requiredFuel + fuelBuffer

    print("Fuel required per cycle: " .. requiredFuel)
    print("Target fuel level: " .. targetFuel)

    -- Empty anything left inside before beginning.
    if not unloadAll() then
        return
    end

    local cycleNumber = 1

    while true do
        print("")
        print("Preparing cycle " .. cycleNumber)

        -- Wait at home only if more fuel is needed
        -- and the upper chest is empty.
        while not ensureFuel(targetFuel) do
            print(
                "Waiting "
                .. fuelRetryDelay
                .. " seconds for fuel..."
            )

            sleep(fuelRetryDelay)
        end

        print("Beginning harvest cycle " .. cycleNumber)

        if not runHarvestCycle() then
            print("")
            print("Harvest cycle failed.")
            print("Program stopped to prevent getting lost.")
            return
        end

        turtle.select(1)
        turnTo(NORTH)

        print("")
        print("Cycle " .. cycleNumber .. " complete.")
        print("Starting next cycle immediately.")

        cycleNumber = cycleNumber + 1
    end
end


main()
