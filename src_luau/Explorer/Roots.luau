local R={}
local public={'Workspace','ReplicatedStorage','ReplicatedFirst','StarterGui','StarterPack','StarterPlayer','Lighting','SoundService'}
function R.get(studio)
    local roots={};local players=game:GetService('Players');local player=players.LocalPlayer
    local rs=game:GetService('ReplicatedStorage')
    local owned=player~=nil and game.CreatorType==Enum.CreatorType.User and game.CreatorId==player.UserId
    local authorized=studio or owned or rs:GetAttribute('ExpPlusInspectProject')==true
    if authorized then
        for _,name in ipairs(public) do local o=game:FindFirstChild(name);if o then roots[#roots+1]=o end end
        if studio then for _,name in ipairs({'ServerScriptService','ServerStorage'}) do local o=game:FindFirstChild(name);if o then roots[#roots+1]=o end end end
    else
        for _,container in ipairs({rs,workspace}) do local o=container:FindFirstChild('ExpPlusProject') or container:FindFirstChild('MiniDexProject');if o then roots[#roots+1]=o end end
    end
    return roots
end
return R
