local v_u_1 = game:GetService("TextService")
local v_u_2 = script.Parent
local v3 = v_u_2:WaitForChild("Base")
local v_u_4 = v3:WaitForChild("ResponsiveScale")
local v_u_5 = v3:WaitForChild("ScrollingCode")
local function UpdateEditor()
    local v6 = v_u_5:GetChildren()
    local v7 = #v6
    return v7, v_u_4.Scale, v_u_1
end
return UpdateEditor
