ac.storageSetPath('osrTTSutils')
local stor = ac.storage({
    messedAround = false
}, 'osrTTSUtils')
local tts = require('shared/utils/tts')
local sim = ac.getSim()
local car = ac.getCar(0)

if not stor.messedAround then
    ac.INIConfig.cspModule(ac.CSPModuleID.SmallTweaks):setAndSave('MISCELLANEOUS', 'TTS_ENGINE', 2)
    stor.messedAround = true
end
tts.say('TTS Initialized.', {voiceID=0, gender='neutral', rate=1.5, volume=ac.getAudioVolume(ac.AudioChannel.Main)})

local wasBlue = false
function script.update(dt)
    local isBlue = sim.raceFlagType == ac.FlagType.FasterCar

    if isBlue and not wasBlue then
        tts.say('Blue Flag! Let them by.', {voiceID=0, gender='neutral', rate=1.5, volume=ac.getAudioVolume(ac.AudioChannel.Main)})
        setInterval(function ()
            if sim.raceFlagType == ac.FlagType.FasterCar then
                ac.log('a')
                tts.say('Blue Flag! Let them by.', {voiceID=0, gender='neutral', rate=1.5, volume=ac.getAudioVolume(ac.AudioChannel.Main)})
            else
                return clearInterval
            end
        end, 6, 'Blueflag')
    end


    wasBlue = isBlue
end
