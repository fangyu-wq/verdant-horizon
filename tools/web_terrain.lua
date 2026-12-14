-- Appended to the staged Web entry only. WorldPartition has no background
-- loader in the single-thread player. All cell files are already preloaded.
if opt.syncTerrain then
    local start=Start
    function Start()
        start()
        scene_:RemoveComponent("WorldPartitionComponent")
        local side=coast_.world.regionsPerSide
        for z=0,side-1 do
            for x=0,side-1 do
                local cell=string.format("WorldTerrain/cells/r_%d_%d.xml",x,z)
                assert(scene_:InstantiateXML(cell,Vector3.ZERO,Quaternion.IDENTITY,LOCAL),cell)
            end
        end
        Meadow.refresh(scene_)
    end
end
