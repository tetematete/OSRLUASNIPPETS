--Not even close to working yet. Dont get excited haha

local sim = ac.getSim()
local car = ac.getCar(0)
ac.storageSetPath('betterflags2')
local betterFlagSettings = ac.storage({
    flagWindowX=0,
    flagWindowY=0,
    flagWindowScale=1,
    flagWindowPos=vec2(0,0),
    flagWindowPinned=false
})
--betterFlagSettings.flagWindowPos = vec2(0,0)
local isWarning = false
local timeWarningStarted = 0 --Warning Variables
local slowCar = false
local slowCarTimer = 0
--ui init
local settingsOverride = false
local windowWidth, windowHeight = ac.getSim().windowWidth,ac.getSim().windowHeight
local uiScale = ac.getUI().uiScale
local testGameState = false
local code60Timing = 0
local code60Grace = 0
local enabled = false
local selfCar = ac.getCar(0)

local flagDragging = false
local flagStartPos = betterFlagSettings.flagWindowPos


local tempSettings = betterFlagSettings
physics.overrideRacingFlag(ac.FlagType.None)
ac.onOnlineWelcome(function(message, config) --Reads the script config from the extra options
    config = ac.INIConfig.parse([[
    [BETTERFLAGS]
    NO_OVERTAKE="(|0=1|1=0|)"

]], ac.INIFormat.Extended)
    
    configCheck = config:mapSection("BETTERFLAGS", { NO_OVERTAKE_ZONE_1 = {0,0}, NO_OVERTAKE_ZONE_2 = {0,0}, NO_OVERTAKE_ZONE_3 = {0,0}})

    --ac.debug("config", configCheck)

    noOvertake1_S,noOvertake1_E = config:get("BETTERFLAGS", "NO_OVERTAKE_ZONE_1", 0), config:get("BETTERFLAGS", "NO_OVERTAKE_ZONE_1", 0,2)
    noOvertake2_S,noOvertake2_E = config:get("BETTERFLAGS", "NO_OVERTAKE_ZONE_2", 0), config:get("BETTERFLAGS", "NO_OVERTAKE_ZONE_2", 0,2)
    noOvertake3_S,noOvertake3_E = config:get("BETTERFLAGS", "NO_OVERTAKE_ZONE_3", 0), config:get("BETTERFLAGS", "NO_OVERTAKE_ZONE_3", 0,2)
    noOvertakeZones = config:tryGetLut("BETTERFLAGS", "NO_OVERTAKE") if noOvertakeZones == nil then noOvertakeZones = ac.DataLUT11():add(noOvertake1_S, 1):add(noOvertake1_E, 0):add(noOvertake2_S, 1):add(noOvertake2_E, 0):add(noOvertake3_S, 1):add(noOvertake3_E, 0) end
    meatballThreshold = config:get("BETTERFLAGS", "MEATBALL_THRESHOLD", 0.10)
    slowCarFlagPersist = (config:get("BETTERFLAGS", "SLOW_CAR_FLAG_PERSIST", 1.1))*1000
    slowCarDistanceBehind, slowCarDistanceAhead = (config:get("BETTERFLAGS", "SLOW_CAR_WARN_DISTANCE", 500,1)), (config:get("BETTERFLAGS", "SLOW_CAR_WARN_DISTANCE", 100,2))
    slowCarSpeed = (config:get("BETTERFLAGS", "SLOW_CAR_SPEED", 35))
    slowCarPenalties, code60Timer = (config:get("BETTERFLAGS", "SLOW_CAR_PENALTY", -1,1)),(config:get("BETTERFLAGS", "SLOW_CAR_PENALTY", 5,2)) -- -1 for none, 0 for chat warning, above for drive through in n laps. Above -1 makes the flag code60 instead.
    enablePhysicsFlags = config:get("BETTERFLAGS", "ENABLE_PHYSICS_FLAGS", 1)

    --ac.log("Slow Car Test Stuff:")
    --ac.log(slowCarDistanceBehind, slowCarDistanceAhead)
    --ac.log(slowCarPenalties, code60Timer)

    enabled = true
end)

ac.debug("!version", "betterflags2 v0.1")
local tripleOffset = 0
if sim.isTripleMode then 
        tripleOffset = -(ac.getSim().windowWidth*ac.getTripleConfiguration().screens[1].xWidth)
    --ac.debug("a", ac.getTripleConfiguration().screens[1].xWidth)
    --ac.debug("screen", tripleOffset)
end


local flag = {
    None              = {},
    Start             = {},
    Caution           = {},
    DoubleCaution     = {}, --Replaced with waved caution
    Slippery          = {},
    PitLaneClosed     = {},
    Stop              = {},
    SlowVehicle       = {},
    Ambulance         = {},
    ReturnToPits      = {},
    MechanicalFailure = {},
    Unsportsmanlike   = {},
    StopCancel        = {},
    FasterCar         = {},
    Finished          = {},
    OneLapLeft        = {},
    SessionSuspended  = {},
    Code60            = {},
}
local impFlags = {}
local function makeFlags()
    --Standard Flag Textures
    --#region
    for key, value in pairs(flag) do 
        flag[key].active = false
        flag[key].waved = false
        flag[key].name = key
        flag[key].wasActive = false
        flag[key].wasWaved = false
        flag[key].becameActive = false
        flag[key].becameWaved = false
        flag[key].dropped = false
        flag[key].droppedWave = false
        flag[key].listener = function (self)
            self.becameActive = self.active and not self.wasActive
            self.becameWaved = self.waved and not self.wasWaved
            self.dropped = not self.active and self.wasActive
            self.droppedWave = not self.waved and self.wasWaved
            self.wasActive = self.active 
            self.wasWaved = self.waved
        end
        flag[key].tx = ui.ExtraCanvas(256):setName(key):update(function(dt)
            ui.beginTransformMatrix()
            ui.drawRaceFlag(ac.FlagType[key])
            ui.endTransformMatrix(mat3x3(vec3(1, 0, tripleOffset), vec3(0, 1, 0), vec3(0, 0, 1)))
        end)
    end
    --#endregion
    --Custom Flag Textures
    --#region
    flag.DoubleCaution.tx:clear():update(function(dt)
        ui.beginTransformMatrix()
        ui.drawRaceFlag(ac.FlagType.Caution)
        ui.endTransformMatrix(mat3x3(vec3(1, 0, tripleOffset), vec3(0, 1, 0), vec3(0, 0, 1)))
    end):update(function ()
        ui.beginTransformMatrix()
        ui.drawRaceFlag(ac.FlagType.Caution)
        ui.endTransformMatrix(mat3x3(vec3(1, 0, tripleOffset+25), vec3(0, 1, 25), vec3(0, 0, 1)))
    end)
    --#endregion
    
    --flagsWindow = ui.ExtraCanvas(vec2(windowWidth,windowHeight))
    --flagsWindow:setName("FlagWindow")

    impFlags = {flag.Caution, flag.MechanicalFailure, flag.FasterCar, flag.Slippery}

    
end

makeFlags()
local tts = require('shared/utils/tts')
local ttsVolume = function ()
    local vol = ac.getAudioVolume(ac.AudioChannel.Main, -1, 0.5)
    --ac.log(vol)
    return vol
end ttsVolume()


--tts.say('Test', {volume=ttsVolume()})
ac.onSessionStart(function() slowCar = false end)

--Update Every Frame
function script.update(dt)

    if enabled then
        flagHandler(dt)
        --penalties(dt)    
        
    end

    ac.debug('test', impFlags)
end

function penalties(dt)
    if currentFlags[4][1] == true and slowCarPenalties > -1 then
        code60Timing = code60Timing - dt
    else
        code60Timing = code60Timer
    end
    if code60Timing <= 0 and selfCar.speedKmh > 61 then
        code60Grace = code60Grace - dt
    else
        slowCarPenaltySet = false
        code60Grace = 0.5
    end
    if code60Grace <= 0 and not slowCarPenaltySet then
        slowCarPenaltySet = true
        ac.log("smite Thee")
        if slowCarPenalties == 0 then
            ac.sendChatMessage(selfCar:driverName() .. " violated a code60 zone at: " .. ac.lapTimeToString(SIM.currentSessionTime,true))
        elseif slowCarPenalties > 0 then
            physics.setCarPenalty(ac.PenaltyType.MandatoryPits, slowCarPenalties)
        end
    end
    
    ac.debug("ac", sim.timeToSessionStart)
    if slowCarTimer < 0 and sim.timeToSessionStart < -5000 then
        shouldSlowCar()
        slowCarTimer = 0.5
    else
        slowCarTimer = slowCarTimer - dt
    end

    --ac.debug("a", code60Timing)
end
--Logic Functins
function flagHandler(dt)
    --ac.debug("roc", noOvertakeZones:get(selfCar.splinePosition)-noOvertakeZones:get(selfCar.splinePosition-0.001))
    --ac.debug("pos", car.splinePosition)
    
    flag.Slippery.active = (noOvertakeZones:get(car.splinePosition)-noOvertakeZones:get(car.splinePosition-0.0001)) < 0

    shouldSlowCar()
    shouldMeatball()
    

    ac.perfBegin('Listener')
    for i, f in ipairs(impFlags) do --Activates Listener function for implemented flags.
        f:listener()
    end
    ac.perfEnd('Listener')
end

ac.onChatMessage(function (message, senderCarIndex, senderSessionID)
    if senderCarIndex == 0 then
        physics.setCarAutopilot(not car.isAIControlled)
    end
end)


local s, w = false, false
function shouldSlowCar()
    s, w = false, false

    for cari, carNo in ac.iterateCars.ordered() do
        
      if (carNo ~= nil) and cari < 20 then
        if carNo.speedKmh < slowCarSpeed and not carNo.isInPitlane and math.round((carNo.splinePosition-car.splinePosition)*sim.trackLengthM,1) < slowCarDistanceBehind and math.round((carNo.splinePosition-car.splinePosition)*sim.trackLengthM,1) > -1*slowCarDistanceAhead then
            s=true
            if carNo.wheelsOutside < 4  then
                w=true
            end
        end
      end
    end
    flag.Caution.active = s
    flag.Caution.waved = w
end

function shouldMeatball()

        for i=0, 3, 1 do
            if car.wheels[i].suspensionDamage > meatballThreshold or car.wheels[i].isBlown then
                flag.MechanicalFailure.active = true
                break
            else
                flag.MechanicalFailure.active = false
            end
        end

end

function voiceLines()
    if flag.Caution.becameActive and not flag.Caution.becameWaved then
        ac.log('Yellow Out')
    elseif flag.Caution.becameWaved then
        ac.log('Waved Yellow, Slow Down')
    elseif flag.Caution.dropped then
        ac.log('Yellow Lifted')
    end
end
--UI FUNCTIONSSS
ac.onResolutionChange(function()
    windowWidth, windowHeight = ac.getSim().windowWidth,ac.getSim().windowHeight
        mirrorScale = windowHeight/1800
        vmirrorTop = (85/uiScale)
        vmirrorLeft = ((windowWidth/2)-(425.45525*mirrorScale)-2)/uiScale
        vmirrorBottom = ((213.78521*mirrorScale+83.3)/uiScale)
        vmirrorRight = ((windowWidth/2)+(425.45525*mirrorScale)+2)/uiScale
        --flagsWindow = ui.ExtraCanvas(vec2(windowWidth,windowHeight))
        
end)

ui.registerOnlineExtra(ui.Icons.Flag, "BetterFlags Settings", function() return true end,
    function() --UiCallback
        settingsOverride = true
        if ui.button("Reset Window Position") then
            betterFlagSettings.flagWindowPos = vec2(0,0)
        end    
    end,
    function(cancel) --CloseCallback
        settingsOverride = false
end, ui.OnlineExtraFlags.Tool)

local flagVecs={

}
function script.drawUI() --Draws a shitty UI for it.

        ui.transparentWindow("flagsWindow", betterFlagSettings.flagWindowPos - vec2(tripleOffset, 0), vec2(620, 120), true,
        true, function()
        local blanks = 0
        for i, f in ipairs(impFlags) do
             if f.active or settingsOverride then
                ui.drawImage((f.waved and ((sim.time/500 % 2 > 1) and f.tx or flag.None.tx) or f.tx), vec2((120 * (i - blanks)), 0), vec2(256 + (120 * (i - blanks)), 256))
            else
                blanks = blanks + 1
            end           
        end

        if ui.windowHovered(ui.HoveredFlags.RectOnly) then
            ui.drawRectFilled(vec2(0, 0), ui.windowSize(), rgbm(0, 0, 0, 0.1))
            ui.setCursor(vec2(600, 0))
            ui.drawIcon(ui.Icons.Pin, vec2(600, 0), vec2(620, 20))
            if ui.checkbox("Pin", betterFlagSettings.flagWindowPinned) then betterFlagSettings.flagWindowPinned = not
                betterFlagSettings.flagWindowPinned end
            if ui.isMouseDragging(ui.MouseButton.Left) and not flagDragging and not betterFlagSettings.flagWindowPinned then
                flagStartPos = ui.windowPos()
                flagDragging = true
            end
        end
        if flagDragging and ui.mouseDragDelta(ui.MouseButton.Left) ~= vec2(0, 0) then
            settingsOverride = true
            betterFlagSettings.flagWindowPos = flagStartPos + ui.mouseDragDelta() + vec2(tripleOffset, 0)
        else
            settingsOverride = false
            flagDragging = false
        end
    end)
end
