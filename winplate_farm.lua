local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local player = Players.LocalPlayer

local TARGETS = {
    [1] = {
        holdPosition = Vector3.new(-9459.6621, 389, -254.6677),
        reward = "+200K Wins"
    },
    [2] = {
        holdPosition = Vector3.new(-3605.3828, 154.3405, -9378.4883),
        reward = "+1T Wins"
    },
    [3] = {
        holdPosition = Vector3.new(-8077.6309, 281.5404, 2740.9514),
        reward = "+400Qa Wins"
    },
    [4] = {
        holdPosition = Vector3.new(-7760.1069, 20.5033, 5740.9512),
        reward = "+1Sp Wins"
    }
}

local WORLD_REBIRTH_REQUIREMENTS = {
    [1] = 0,
    [2] = 8,
    [3] = 16,
    [4] = 24,
    [5] = 32
}

local REBIRTH_LEVEL_REQUIREMENTS = {
    15,
    25,
    40,
    60,
    80,
    100,
    125,
    150,
    165,
    175,
    190,
    210,
    230,
    250,
    275,
    300,
    315,
    325,
    340,
    360,
    380,
    400,
    425,
    450,
    465,
    475,
    490,
    510,
    530,
    550,
    575,
    600
}

_G.CelestialMultiWorldWinplateGeneration =
    (_G.CelestialMultiWorldWinplateGeneration or 0) + 1
_G.World1LastWinplateGeneration = (_G.World1LastWinplateGeneration or 0) + 1
_G.CelestialFarmGeneration = (_G.CelestialFarmGeneration or 0) + 1
local generation = _G.CelestialMultiWorldWinplateGeneration

pcall(function()
    if _G.World1LastWinplateUI then
        _G.World1LastWinplateUI:Destroy()
    end
end)

pcall(function()
    if _G.CelestialMultiWorldWinplateUI then
        _G.CelestialMultiWorldWinplateUI:Destroy()
    end
end)

pcall(function()
    if _G.CelestialFarmUI then
        _G.CelestialFarmUI:Destroy()
    end
end)

_G.World1LastWinplateUI = nil
_G.CelestialFarmUI = nil

local loaded, source = pcall(function()
    if isfile("celestial_ui.lua") then
        return readfile("celestial_ui.lua")
    end

    return game:HttpGet(
        "https://raw.githubusercontent.com/mrketa/celestial-autofarm/main/celestial_ui.lua"
    )
end)

if not loaded or type(source) ~= "string" then
    warn("[Winplates] UI library load failed")
    return
end

local Lib = loadstring(source)() or INSui
if not Lib then
    warn("[Winplates] UI library initialization failed")
    return
end

local state = {
    activeWorld = nil,
    entries = { 0, 0, 0, 0 },
    rewards = { 0, 0, 0, 0 },
    lastWins = { nil, nil, nil, nil },
    lastRewardAt = { 0, 0, 0, 0 },
    releaseUntil = { 0, 0, 0, 0 },
    recoveries = { 0, 0, 0, 0 },
    status = { "Ready", "Ready", "Ready", "Ready" },
    shardRunning = false,
    shardStatus = "Ready",
    autoRebirth = false,
    autoShopItems = false,
    rebirthStatus = "Off",
    shopStatus = "Off",
    rebirthAttempts = 0,
    shopPurchases = 0,
    shopEquipRequests = 0,
    rebirthPending = nil,
    shopPendingSlot = nil,
    shopPendingWorld = nil,
    shopPendingCount = 0,
    shopNextSlot = 1,
    shopNeedsEquip = false,
    lastRebirthAttempt = 0,
    lastShopAttempt = 0
}
local handles = {}

local function currentWorld()
    local data = player:FindFirstChild("Data")
    local value = data and data:FindFirstChild("World")
    return value and value.Value or nil
end

local function holdPlate(worldNumber, continuous)
    local target = TARGETS[worldNumber]
    local character = player.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")

    if not target then
        return false
    elseif not root then
        state.status[worldNumber] = "Character unavailable"
        return false
    end

    local wins
    local leaderstats = player:FindFirstChild("leaderstats")
    if leaderstats then
        for _, candidate in ipairs(leaderstats:GetChildren()) do
            if candidate:IsA("NumberValue")
                and string.find(
                    string.lower(candidate.Name),
                    "wins",
                    1,
                    true
                )
            then
                wins = candidate
                break
            end
        end
    end

    if wins and (not continuous or state.lastWins[worldNumber] == nil) then
        state.lastWins[worldNumber] = wins.Value
    end
    local winsBefore = state.lastWins[worldNumber]
    local holdPosition = target.holdPosition
    local pressPosition = holdPosition - Vector3.new(0, 2, 0)
    local pressCFrame = CFrame.new(
        pressPosition.X,
        pressPosition.Y,
        pressPosition.Z
    )
    local corrections = 0
    local rewardConfirmed = false
    local now = tick()
    local nextPulseAt = now + 0.15

    if continuous and winsBefore ~= nil and wins.Value ~= winsBefore then
        winsBefore = wins.Value
        state.lastWins[worldNumber] = winsBefore
        state.lastRewardAt[worldNumber] = now
        state.rewards[worldNumber] = state.rewards[worldNumber] + 1
        rewardConfirmed = true
    end

    if continuous then
        if state.releaseUntil[worldNumber] > now then
            state.status[worldNumber] = "Resetting pressed winplate"
            return true
        elseif state.releaseUntil[worldNumber] > 0 then
            state.releaseUntil[worldNumber] = 0
            state.lastRewardAt[worldNumber] = now
        elseif now - state.lastRewardAt[worldNumber] >= 2.5 then
            local releasePosition = holdPosition + Vector3.new(0, 0, 9)
            state.recoveries[worldNumber] = state.recoveries[worldNumber] + 1
            state.releaseUntil[worldNumber] = now + 0.7
            state.lastRewardAt[worldNumber] = now
            state.status[worldNumber] = "Resetting pressed winplate"
            root.AssemblyLinearVelocity = Vector3.zero
            root.CFrame = CFrame.new(
                releasePosition.X,
                releasePosition.Y,
                releasePosition.Z
            )
            return true
        end
    end

    local deadline = now + 0.6
    state.entries[worldNumber] = state.entries[worldNumber] + 1
    state.status[worldNumber] = rewardConfirmed
            and "Reward confirmed · " .. target.reward
        or "Looping inside " .. target.reward
    root.AssemblyLinearVelocity = Vector3.zero
    root.CFrame = pressCFrame

    repeat
        task.wait(0.05)
        if continuous and state.activeWorld ~= worldNumber then
            break
        end

        if winsBefore ~= nil and wins.Value ~= winsBefore then
            winsBefore = wins.Value
            state.lastWins[worldNumber] = winsBefore
            state.lastRewardAt[worldNumber] = tick()
            rewardConfirmed = true
            state.rewards[worldNumber] = state.rewards[worldNumber] + 1
            state.status[worldNumber] = "Reward confirmed · " .. target.reward
            if not continuous then
                break
            end
        end

        root = player.Character
            and player.Character:FindFirstChild("HumanoidRootPart")
        if not root then
            state.status[worldNumber] = "Character unavailable"
            return false
        elseif tick() >= nextPulseAt then
            nextPulseAt = tick() + 0.15
            corrections = corrections + 1
            root.AssemblyLinearVelocity = Vector3.zero
            root.CFrame = pressCFrame
        end
    until tick() >= deadline
        or (not continuous and corrections >= 3)

    if not rewardConfirmed and state.activeWorld == worldNumber then
        state.status[worldNumber] = "Looping inside " .. target.reward
    end
    if not continuous then
        state.lastWins[worldNumber] = nil
    end
    return true
end

local function stopWorld(worldNumber)
    if state.activeWorld == worldNumber then
        state.activeWorld = nil
    end
    state.status[worldNumber] = "Stopped"
    state.lastWins[worldNumber] = nil
    state.lastRewardAt[worldNumber] = 0
    state.releaseUntil[worldNumber] = 0
end

local function setWorldEnabled(worldNumber, enabled)
    if enabled then
        state.activeWorld = worldNumber
        state.lastWins[worldNumber] = nil
        state.lastRewardAt[worldNumber] = tick()
        state.releaseUntil[worldNumber] = 0
        state.status[worldNumber] = "Running"

        for otherWorld, handle in pairs(handles) do
            if otherWorld ~= worldNumber and handle:Get() then
                handle:Set(false)
            end
        end
    else
        stopWorld(worldNumber)
    end
end

local function collectedShardCount(folder)
    local count = 0
    for id = 1, 9 do
        if folder:FindFirstChild(tostring(id)) then
            count = count + 1
        end
    end
    return count
end

local function collectSunkenShards()
    if state.shardRunning then
        state.shardStatus = "Collection already running"
        return false
    end

    local data = player:FindFirstChild("Data")
    local collected = data and data:FindFirstChild("CollectedShards")
    if not collected then
        state.shardStatus = "Shard progress unavailable"
        Lib:Notify("Sunken Shards", state.shardStatus, 4, "error")
        return false
    end

    local collectedCount = collectedShardCount(collected)
    if collectedCount == 9 then
        state.shardStatus = "Complete · 9/9"
        Lib:Notify("Sunken Shards", "All 9 shards are already collected", 4, "success")
        return true
    end

    for worldNumber, handle in pairs(handles) do
        if handle:Get() then
            handle:Set(false)
        elseif state.activeWorld == worldNumber then
            stopWorld(worldNumber)
        end
    end

    state.shardRunning = true
    state.shardStatus = "Starting · " .. tostring(collectedCount) .. "/9"

    task.spawn(function()
        local character = player.Character
        local root = character and character:FindFirstChild("HumanoidRootPart")
        local shardFolder = workspace:FindFirstChild("SunkenShards")
        local origin = root and root.Position
        local failure

        if not root then
            failure = "Character unavailable"
        elseif not shardFolder then
            failure = "Shard models unavailable"
        end

        for id = 1, 9 do
            if failure or generation ~= _G.CelestialMultiWorldWinplateGeneration then
                break
            end

            local key = tostring(id)
            if not collected:FindFirstChild(key) then
                local confirmed = false
                for attempt = 1, 2 do
                    local model = shardFolder:FindFirstChild("Shard" .. key)
                    local hitbox = model and model:FindFirstChild("Hitbox")
                    root = player.Character
                        and player.Character:FindFirstChild("HumanoidRootPart")

                    if not root then
                        failure = "Character unavailable"
                        break
                    elseif not hitbox then
                        failure = "Shard " .. key .. " unavailable"
                        break
                    end

                    state.shardStatus = "Collecting " .. key .. "/9"
                    root.AssemblyLinearVelocity = Vector3.zero
                    root.Position = hitbox.Position

                    local deadline = tick() + 4
                    repeat
                        task.wait(0.1)
                    until collected:FindFirstChild(key)
                        or tick() >= deadline
                        or generation ~= _G.CelestialMultiWorldWinplateGeneration

                    if collected:FindFirstChild(key) then
                        confirmed = true
                        break
                    elseif attempt < 2 then
                        state.shardStatus = "Retrying shard " .. key
                        task.wait(0.5)
                    end
                end

                if not confirmed and not failure then
                    failure = "Shard " .. key .. " was not confirmed"
                end
                task.wait(0.5)
            end
        end

        root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
        if root and origin then
            root.AssemblyLinearVelocity = Vector3.zero
            root.Position = origin
        end

        state.shardRunning = false
        collectedCount = collectedShardCount(collected)
        if generation ~= _G.CelestialMultiWorldWinplateGeneration then
            return
        elseif failure then
            state.shardStatus = "Stopped · " .. failure
            Lib:Notify("Sunken Shards", failure, 5, "error")
        elseif collectedCount == 9 then
            state.shardStatus = "Complete · 9/9"
            Lib:Notify("Sunken Shards", "All 9 shards collected · x2 treadmill unlocked", 5, "success")
        else
            state.shardStatus = "Stopped · " .. tostring(collectedCount) .. "/9"
        end
    end)

    return true
end

local function highestUnlockedWorld()
    local data = player:FindFirstChild("Data")
    local rebirths = data and data:FindFirstChild("Rebirths")
    if not rebirths then
        return nil
    end

    local highest = 1
    for worldNumber = 2, 5 do
        if rebirths.Value >= WORLD_REBIRTH_REQUIREMENTS[worldNumber] then
            highest = worldNumber
        end
    end
    return highest
end

local function switchToWorld(worldNumber)
    local data = player:FindFirstChild("Data")
    local currentWorldValue = data and data:FindFirstChild("World")
    local rebirths = data and data:FindFirstChild("Rebirths")
    local requirement = WORLD_REBIRTH_REQUIREMENTS[worldNumber]
    if not currentWorldValue or not rebirths then
        Lib:Notify("World Teleport", "World progress unavailable", 4, "error")
        return false
    elseif not requirement then
        Lib:Notify("World Teleport", "World is not supported", 4, "error")
        return false
    elseif rebirths.Value < requirement then
        Lib:Notify(
            "World Teleport",
            "World "
                .. tostring(worldNumber)
                .. " requires "
                .. tostring(requirement)
                .. " Rebirths",
            4,
            "warning"
        )
        return false
    elseif currentWorldValue.Value == worldNumber then
        return true
    elseif player:GetAttribute("InRace") then
        Lib:Notify("World Teleport", "You can't change worlds during a race", 4, "warning")
        return false
    end

    local remotes = ReplicatedStorage:FindFirstChild("Remotes")
    local remote = remotes and remotes:FindFirstChild("TeleportWorld")
    if not remote or not remote:IsA("RemoteEvent") then
        Lib:Notify("World Teleport", "Official world teleport unavailable", 4, "error")
        return false
    end

    local deadline = tick() + 20
    local nextRequestAt = 0
    repeat
        if tick() >= nextRequestAt then
            remote:FireServer(worldNumber)
            nextRequestAt = tick() + 5
        end
        task.wait(0.1)
    until currentWorldValue.Value == worldNumber or tick() >= deadline

    if currentWorldValue.Value ~= worldNumber then
        Lib:Notify(
            "World Teleport",
            "World " .. tostring(worldNumber) .. " was not confirmed",
            4,
            "error"
        )
        return false
    end

    task.wait(2)
    return true
end

local function teleportToSunkenTreadmill()
    for worldNumber, handle in pairs(handles) do
        if handle:Get() then
            handle:Set(false)
        elseif state.activeWorld == worldNumber then
            stopWorld(worldNumber)
        end
    end

    local highest = highestUnlockedWorld()
    local ready = highest and switchToWorld(highest)
    if not ready then
        return false
    end

    local character = player.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    if not root then
        state.shardStatus = "Character unavailable"
        Lib:Notify("Sunken Treadmill", state.shardStatus, 4, "error")
        return false
    end

    local target = Vector3.new(-845.1782, 27.9279, -295.1705)
    local map = workspace:FindFirstChild("Map")
    local world = map and map:FindFirstChild("World1")
    local stages = world and world:FindFirstChild("Stages")
    local stage = stages and stages:FindFirstChild("Stage2")
    local treadmill = stage and stage:FindFirstChild("TreadmillSunken")
    local touchPart = treadmill and treadmill:FindFirstChild("Sunken")

    root.AssemblyLinearVelocity = Vector3.zero
    root.Position = touchPart and touchPart.Position or target
    state.shardStatus = "World " .. tostring(highest) .. " · Sunken treadmill"
    Lib:Notify(
        "Sunken Treadmill",
        "Using highest unlocked world " .. tostring(highest),
        4,
        "success"
    )
    return true
end

local function getQuantumTouchPart()
    local map = workspace:FindFirstChild("Map")
    local container = map and map:FindFirstChild("QuantumTreadmill")
    local spawns = container and container:FindFirstChild("Spawns")
    local treadmill = container and container:FindFirstChild("TreadmillQuantum")
    treadmill = treadmill or (spawns and spawns:FindFirstChild("TreadmillQuantum"))
    local touchPart = treadmill and treadmill:FindFirstChild("Quantum")
    local quantumWorld
    local nearestDistance = math.huge

    if touchPart and spawns then
        local touchPosition = touchPart.Position
        for _, spawn in ipairs(spawns:GetChildren()) do
            local spawnPosition = spawn.Position
            if typeof(spawnPosition) == "Vector3" then
                local spawnWorld = tonumber(spawn:GetAttribute("World"))
                local requirement = spawnWorld
                    and WORLD_REBIRTH_REQUIREMENTS[spawnWorld]
                local distance = (touchPosition - spawnPosition).Magnitude
                if requirement and distance < nearestDistance then
                    quantumWorld = spawnWorld
                    nearestDistance = distance
                end
            end
        end
    end

    if nearestDistance > 50 then
        quantumWorld = nil
    end
    return touchPart, treadmill, quantumWorld
end

local function teleportToQuantumTreadmill()
    local touchPart, _, quantumWorld = getQuantumTouchPart()
    if not touchPart then
        Lib:Notify(
            "Quantum Treadmill",
            "No active Quantum treadmill in this server",
            4,
            "warning"
        )
        return false
    elseif not quantumWorld then
        Lib:Notify(
            "Quantum Treadmill",
            "Active treadmill world could not be identified",
            4,
            "error"
        )
        return false
    end

    for worldNumber, handle in pairs(handles) do
        if handle:Get() then
            handle:Set(false)
        elseif state.activeWorld == worldNumber then
            stopWorld(worldNumber)
        end
    end

    local ready = switchToWorld(quantumWorld)
    if not ready then
        return false
    end

    touchPart, _, quantumWorld = getQuantumTouchPart()
    local character = player.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    if not touchPart or not quantumWorld then
        Lib:Notify("Quantum Treadmill", "Quantum treadmill expired", 4, "warning")
        return false
    elseif currentWorld() ~= quantumWorld then
        Lib:Notify("Quantum Treadmill", "Treadmill world changed", 4, "warning")
        return false
    elseif not root then
        Lib:Notify("Quantum Treadmill", "Character unavailable", 4, "error")
        return false
    end

    root.AssemblyLinearVelocity = Vector3.zero
    root.Position = touchPart.Position
    Lib:Notify(
        "Quantum Treadmill",
        "World " .. tostring(quantumWorld) .. " · x10 Speed",
        4,
        "success"
    )
    return true
end

local function updateAutoRebirth()
    if not state.autoRebirth then
        return
    end

    local data = player:FindFirstChild("Data")
    local rebirths = data and data:FindFirstChild("Rebirths")
    local level = data and data:FindFirstChild("Level")
    local remotes = ReplicatedStorage:FindFirstChild("Remotes")
    local remote = remotes and remotes:FindFirstChild("Rebirth")
    if not rebirths or not level or not remote or not remote:IsA("RemoteEvent") then
        state.rebirthStatus = "Progress data unavailable"
        return
    end

    local now = tick()
    if state.rebirthPending ~= nil then
        if rebirths.Value ~= state.rebirthPending then
            state.rebirthPending = nil
            state.rebirthStatus = "Rebirth confirmed · " .. tostring(rebirths.Value)
        elseif now - state.lastRebirthAttempt < 5 then
            state.rebirthStatus = "Waiting for rebirth confirmation"
            return
        else
            state.rebirthPending = nil
        end
    end

    local requirement = REBIRTH_LEVEL_REQUIREMENTS[rebirths.Value + 1]
    if not requirement then
        state.rebirthStatus = "Maximum rebirth reached"
    elseif level.Value < requirement then
        state.rebirthStatus = "Level "
            .. tostring(level.Value)
            .. "/"
            .. tostring(requirement)
    elseif player:GetAttribute("InRace") then
        state.rebirthStatus = "Waiting for race to end"
    else
        state.rebirthPending = rebirths.Value
        state.lastRebirthAttempt = now
        state.rebirthAttempts = state.rebirthAttempts + 1
        state.rebirthStatus = "Rebirth requested"
        remote:FireServer()
    end
end

local function updateAutoShopItems()
    if not state.autoShopItems then
        return
    end

    local data = player:FindFirstChild("Data")
    local world = data and data:FindFirstChild("World")
    local shopRoot = data and data:FindFirstChild("CharmShop")
    local charms = data and data:FindFirstChild("Charms")
    local remotes = ReplicatedStorage:FindFirstChild("Remotes")
    local buyRemote = remotes and remotes:FindFirstChild("BuyCharm")
    local equipRemote = remotes and remotes:FindFirstChild("EquipBestCharms")
    if not world
        or not shopRoot
        or not charms
        or not buyRemote
        or not buyRemote:IsA("RemoteEvent")
        or not equipRemote
        or not equipRemote:IsA("RemoteEvent")
    then
        state.shopStatus = "Shop data unavailable"
        return
    end

    local shopWorld = world.Value
    local shop = shopRoot:FindFirstChild("World" .. tostring(shopWorld))
    if not shop then
        state.shopStatus = "No item shop in World " .. tostring(shopWorld)
        return
    end

    local now = tick()
    if state.shopPendingSlot then
        local bought = shop:FindFirstChild(
            "Bought" .. tostring(state.shopPendingSlot)
        )
        if state.shopPendingWorld ~= shopWorld then
            state.shopPendingSlot = nil
            state.shopPendingWorld = nil
        elseif (bought and bought.Value)
            or #charms:GetChildren() > state.shopPendingCount
        then
            state.shopPurchases = state.shopPurchases + 1
            state.shopNeedsEquip = true
            state.shopNextSlot = state.shopPendingSlot % 3 + 1
            state.shopPendingSlot = nil
            state.shopPendingWorld = nil
        elseif now - state.lastShopAttempt < 5 then
            state.shopStatus = "Waiting for shop purchase"
            return
        else
            state.shopNextSlot = state.shopPendingSlot % 3 + 1
            state.shopPendingSlot = nil
            state.shopPendingWorld = nil
        end
    end

    if state.shopNeedsEquip and now - state.lastShopAttempt >= 0.5 then
        state.shopNeedsEquip = false
        state.lastShopAttempt = now
        state.shopEquipRequests = state.shopEquipRequests + 1
        state.shopStatus = "Equipping best shop items"
        equipRemote:FireServer()
        return
    end

    for offset = 0, 2 do
        local slotIndex = (state.shopNextSlot + offset - 1) % 3 + 1
        local item = shop:FindFirstChild("Slot" .. tostring(slotIndex))
        local bought = shop:FindFirstChild("Bought" .. tostring(slotIndex))
        if item
            and item.Value ~= ""
            and bought
            and not bought.Value
            and now - state.lastShopAttempt >= 1
        then
            state.shopPendingSlot = slotIndex
            state.shopPendingWorld = shopWorld
            state.shopPendingCount = #charms:GetChildren()
            state.lastShopAttempt = now
            state.shopStatus = "Buying shop item · " .. item.Value
            buyRemote:FireServer(slotIndex)
            return
        end
    end

    state.shopStatus = "Current shop items completed"
end

local function setAutoRebirth(enabled)
    state.autoRebirth = enabled == true
    state.rebirthPending = nil
    state.lastRebirthAttempt = 0
    state.rebirthStatus = state.autoRebirth and "Checking level" or "Off"
end

local function setAutoShopItems(enabled)
    state.autoShopItems = enabled == true
    state.shopPendingSlot = nil
    state.shopPendingWorld = nil
    state.shopNextSlot = 1
    state.shopNeedsEquip = state.autoShopItems
    state.lastShopAttempt = 0
    state.shopStatus = state.autoShopItems and "Checking item shop" or "Off"
end

_G.CelestialMultiWorldWinplateFarm = {
    Hold = holdPlate,
    Start = function(worldNumber)
        setWorldEnabled(worldNumber, true)
    end,
    Stop = function()
        local activeWorld = state.activeWorld
        state.activeWorld = nil
        if activeWorld then
            state.status[activeWorld] = "Stopped"
            state.lastWins[activeWorld] = nil
            state.lastRewardAt[activeWorld] = 0
            state.releaseUntil[activeWorld] = 0
        end
    end,
    State = state,
    Targets = TARGETS,
    CollectSunkenShards = collectSunkenShards,
    TeleportToSunkenTreadmill = teleportToSunkenTreadmill,
    TeleportToQuantumTreadmill = teleportToQuantumTreadmill,
    SetAutoRebirth = setAutoRebirth,
    SetAutoShopItems = setAutoShopItems,
    UpdateProgression = function()
        updateAutoShopItems()
        updateAutoRebirth()
    end
}

local window = Lib:CreateWindow({
    title = "CELESTIAL",
    subtitle = "MULTI-WORLD WINPLATES",
    size = Vector2.new(620, 420),
    menuKey = "delete",
    configName = "multiworld_winplates",
    configFolder = "celestial_winplate_farm",
    accentA = Color3.fromRGB(112, 114, 255),
    accentB = Color3.fromRGB(86, 192, 255),
    neverloseMode = true,
    smartFps = true,
    gameInput = true,
    autoSave = true,
    startOpen = true
})

_G.CelestialMultiWorldWinplateUI = window
Lib:SetPerformance(false)
Lib:Category("WINPLATES")

local function addWorldTab(worldNumber)
    local target = TARGETS[worldNumber]
    local tab = window:Tab("World " .. tostring(worldNumber), "target")
    local controls = tab:Section("Plate Hold", "Left")
    local live = tab:Section("Live", "Right")
    local handle

    handle = controls:Toggle("Loop Plate", false, function(enabled)
        setWorldEnabled(worldNumber, enabled == true)
    end)
    handles[worldNumber] = handle

    controls:Button("Enter Once", function()
        holdPlate(worldNumber, false)
    end):SetStyle("primary"):AddButton("Stop", function()
        stopWorld(worldNumber)
        if handle:Get() then
            handle:Set(false)
        end
    end, "danger")

    live:Label(function()
        return "Status: " .. state.status[worldNumber]
    end)
    live:Label(function()
        return "Entries: " .. tostring(state.entries[worldNumber])
    end)
    live:Label(function()
        return "Rewards: " .. tostring(state.rewards[worldNumber])
    end)
    live:Label(function()
        return "Plate resets: " .. tostring(state.recoveries[worldNumber])
    end)
    live:Label("Target: " .. target.reward .. " final winplate")
    live:Label(function()
        local active = currentWorld()
        return "Current game world: " .. (active and tostring(active) or "Unknown")
    end)
    live:Label("Continuously re-enters after server corrections.")
    live:Label("Only one world hold toggle runs at a time.")
end

addWorldTab(1)
addWorldTab(2)
addWorldTab(3)
addWorldTab(4)

local extrasTab = window:Tab("Extras", "star")
local shardControls = extrasTab:Section("Sunken Treadmill", "Left")
local shardLive = extrasTab:Section("Shard Progress", "Right")

shardControls:Button("Collect Sunken Shards", collectSunkenShards):SetStyle("primary")
shardControls:Button("Teleport to Sunken Treadmill", teleportToSunkenTreadmill)
shardControls:Label("Collects only missing shards and returns to your previous position.")
shardLive:Label(function()
    local data = player:FindFirstChild("Data")
    local collected = data and data:FindFirstChild("CollectedShards")
    local count = collected and collectedShardCount(collected) or 0
    return "Progress: " .. tostring(count) .. "/9"
end)
shardLive:Label(function()
    return "Status: " .. state.shardStatus
end)
shardLive:Label("Reward: Sunken Treadmill · x2 Speed")

local quantumControls = extrasTab:Section("Quantum Treadmill", "Left")
local quantumLive = extrasTab:Section("Quantum Status", "Right")

quantumControls:Button("Teleport to Quantum Treadmill", teleportToQuantumTreadmill):SetStyle(
    "primary"
)
quantumControls:Label("Available only while the server-spawned treadmill is active.")
quantumLive:Label(function()
    local touchPart, _, quantumWorld = getQuantumTouchPart()
    if not touchPart then
        return "Status: Inactive"
    elseif not quantumWorld then
        return "Status: Active · World unknown"
    end

    local data = player:FindFirstChild("Data")
    local rebirths = data and data:FindFirstChild("Rebirths")
    local requirement = WORLD_REBIRTH_REQUIREMENTS[quantumWorld]
    local accessible = rebirths
        and requirement
        and rebirths.Value >= requirement
    return "Status: Active · World "
        .. tostring(quantumWorld)
        .. (accessible and " · Accessible" or " · Locked")
end)
quantumLive:Label("Reward: Quantum Treadmill · x10 Speed · 1:30")

local automationTab = window:Tab("Automation", "refresh")
local automationControls = automationTab:Section("Progression", "Left")
local automationLive = automationTab:Section("Live", "Right")
local autoRebirthHandle = automationControls:Toggle(
    "Auto Rebirth",
    false,
    setAutoRebirth
)
local autoShopHandle = automationControls:Toggle(
    "Auto Buy & Equip Better Item",
    false,
    setAutoShopItems
)
automationControls:Label("Rebirths only at the official level requirement.")
automationControls:Label("Items come only from the current world's item shop.")
automationLive:Label(function()
    return "Rebirth: " .. state.rebirthStatus
end)
automationLive:Label(function()
    return "Item shop: " .. state.shopStatus
end)
automationLive:Label(function()
    return "Rebirth requests: " .. tostring(state.rebirthAttempts)
end)
automationLive:Label(function()
    return "Shop purchases/equip requests: "
        .. tostring(state.shopPurchases)
        .. "/"
        .. tostring(state.shopEquipRequests)
end)

window:autoloadConfig("multiworld_winplates")
for worldNumber, handle in pairs(handles) do
    if handle:Get() then
        handle:Set(false)
    else
        state.status[worldNumber] = "Ready"
    end
end
if autoRebirthHandle:Get() then
    autoRebirthHandle:Set(false)
else
    setAutoRebirth(false)
end
if autoShopHandle:Get() then
    autoShopHandle:Set(false)
else
    setAutoShopItems(false)
end
state.activeWorld = nil

local performanceMode = false
task.spawn(function()
    while generation == _G.CelestialMultiWorldWinplateGeneration do
        local activeWorld = state.activeWorld
        local shouldUsePerformance = activeWorld ~= nil

        if shouldUsePerformance ~= performanceMode then
            performanceMode = shouldUsePerformance
            Lib:SetPerformance(performanceMode)
        end

        if activeWorld then
            holdPlate(activeWorld, true)
        end

        updateAutoShopItems()
        updateAutoRebirth()

        task.wait(0.05)
    end
end)

Lib:Notify(
    "Celestial",
    "World 1-4 winplates and Extras ready · DELETE opens the menu",
    4,
    "success"
)
