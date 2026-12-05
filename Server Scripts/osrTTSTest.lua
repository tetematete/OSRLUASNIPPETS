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

local ttsParams = {voiceID=0, gender='neutral', rate=1.5, volume=ac.getAudioVolume(ac.AudioChannel.Main)+0.25}
--tts.say('TTS Initialized.', ttsParams)
local isBlue = false
local wasBlue = false
function script.update(dt)
  isBlue = sim.raceFlagType == ac.FlagType.FasterCar
    if isBlue and not wasBlue then
        tts.say('Blue Flag! Let them by.', ttsParams)
        setInterval(function ()
            if sim.raceFlagType == ac.FlagType.FasterCar then
                tts.say('Blue Flag! Get out of the way.', ttsParams)
            else
                return clearInterval
            end
        end, 6, 'Blueflag')
    end


    wasBlue = isBlue
end

ui.registerOnlineExtra(ui.Icons.Speaker, 'TTSTest', nil, function ()
    tts.say('BLUE FLAG! Let them by.', ttsParams)
    return true
end, nil, ui.OnlineExtraFlags.None)
