local sim = ac.getSim()
local car = ac.getCar(0)

local scriptReady = false
ac.onOnlineWelcome(function (message, config)


  scriptReady = true
end)


local wasMenu = true
local abs, tc, bb = 0,0,0
local lockABS, lockTC, lockBB = true, true, true
function script.frameBegin(dt)
  if scriptReady then
    
    if not sim.isInMainMenu and wasMenu  then
        abs, tc, bb = car.absMode, car.tractionControlMode, car.brakeBias
    end
    ac.debug("tc", car.tractionControlMode)
    ac.debug("abs", car.absMode)
    if sim.isInMainMenu and not wasMenu then
      --physics.setCarRestrictor(0, initialRestrictor)
      --physics.setCarBallast(0, initialBallast)
    end
    if not sim.isInMainMenu then
      --ac.log('a')
      if lockTC then
        ac.setTractionControl(tc)
      end
      if lockABS then
      ac.setABS(abs)
      end
      if lockBB then
      ac.setBrakeBias(bb)
      end
    end
  end
  wasMenu = sim.isInMainMenu
end
