-- Optional detours on an express run. Send the same actions and widget clicks as
-- the player. In particular, leave two broken-and-restored encounters in one scene.
local click=require("_proc.SurveyTest").press
return function()
    local step,elapsed,guard=1,0.,0.
    local function done(g,event)
        g.report("VH/REVISIT "..event)
        step,elapsed=step+1,0.
        return true
    end
    ---@param g ArkSession
    ---@param c ArkCommand
    ---@param dt number
    return function(g,c,dt)
        local j,p,d=g.journey,g.player,g.dial
        local n=j.step
        local ui=assert(g.visor)
        guard=guard+dt
        assert(guard<270,"Journey timeout during revisit "..step)
        local last=elapsed
        elapsed=elapsed+dt
        local function at(t) return last<t and elapsed>=t end
        local function repair()
            if at(.09) then c.inspect=true end
            if at(.63) then
                assert(ui.open and not p.physics.updateEnabled)
                click("repair")
            end
            if at(1.02) then c.inspect=true end
            return elapsed>1.49
        end
        if step==1 and n==4 and j.timer>.86 then
            c.reset=true
            return done(g,"riding-reset")
        elseif step==2 then
            if elapsed<.51 then return true end
            assert(p.riding and g.herd[1].rider and g.watchers[1].owned)
            return done(g,"mounted")
        elseif step==3 and n==6 and g.damage.door:WorldToLocal(p:point()).z> -1.4 then
            assert(not g.damage.lock:GetChild("SignalReturn").enabled)
            return done(g,"in-gate")
        elseif step==4 then
            if repair() then
                assert(n==5 and not g.damage.opened and g.damage.lock.enabled)
                assert(p.physics.updateEnabled and g.damage.door:WorldToLocal(p:point()).z< -4.)
                assert(g.damage.lock:GetChild("SignalReturn").enabled)
                return done(g,"restored-outside lamp=true")
            end
            return true
        elseif step==5 and n==7 and d.active then
            c.inspect=true
            return done(g,"receiver-tab")
        elseif step==6 then
            if at(.44) then
                assert(d.active and ui.open and not p.physics.updateEnabled)
                c.menu=true
            elseif at(.96) then
                assert(d.active and not ui.open and not p.physics.updateEnabled)
                c.menu=true
            elseif elapsed>1.32 then
                assert(not d.active and p.physics.updateEnabled and not d.received[1] and not d.received[2])
                return done(g,"receiver-resumed")
            end
            return true
        elseif step==7 and n==14 then
            local keeper=g.herd[3]
            assert(keeper.defeated and j.coreReady and keeper.wreck)
            local sleeves=0
            for _,part in ipairs(g.damage.shards) do
                local name=part.node.name
                if (name=="Sleeve" or name=="Port") and part.rigid.mass>0 then sleeves=sleeves+1 end
            end
            assert(sleeves==4*keeper.damage,"each cell must leave four physical shell pieces")
            local crown=keeper.bone.RuffL
            assert((crown.position-keeper.mesh.skeleton:GetBone("RuffL").initialPosition).length>.1,"crown still attached")
            return done(g,"protocol-read")
        elseif step==8 then
            if repair() then
                assert(n==12 and not j.coreReady and d.received[3] and j.key and j.warp==0.)
                assert(not g.herd[3].defeated and p.physics.updateEnabled)
                assert(not g.herd[3].wreck and #g.damage.shards==0 and #g.damage.failures==0)
                local crown=g.herd[3].mesh.skeleton:GetBone("RuffL")
                assert((crown.node.position-crown.initialPosition).length<.001,"detached crown after repair")
                c.reset=true
                return done(g,"keeper-restored")
            end
            return true
        elseif step==9 and n==16 then
            assert(g.network.count==100 and j.coreReady and j.key and g.herd[3].damage==3 and g.herd[3].wreck)
            c.reset=true
            return done(g,"recenter")
        elseif step==10 then
            if repair() then
                assert(g.network.count==100 and j.up and d.received[1] and d.received[2] and d.received[3])
                return done(g,"archive-intact")
            end
            return true
        elseif step==11 then
            if j.timer>5.94 then
                c.use=true
                return done(g,"new-run")
            end
            return true
        elseif step==12 then
            if elapsed<.66 then return true end
            assert(n==1 and not j.up and not j.key and not j.coreReady and j.warp==0.)
            assert(not d.received[1] and not d.received[2] and not d.received[3])
            assert(not g.boarded and not g.tagged and g.network.count==0 and g.network.height==0.)
            assert(g.focus.count==0 and g.flowers.count==0 and g.relay.shots==0 and g.relay.hits==0)
            assert(g.weather.mode=="dusk" and p.physics.updateEnabled and not p.locked)
            return done(g,"restart-clean")
        elseif step==13 and n==4 and j.timer>.71 then
            assert(g.boarded and p.riding and g.tagged)
            g.report(string.format("VH/JOURNEY finished=true revisit=13 remounted=true seconds=%.3f",guard))
            g.exiting=true
            return true
        end
        return false
    end
end
