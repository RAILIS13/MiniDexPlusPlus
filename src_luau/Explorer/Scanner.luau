local Scanner={}
local C=Modules.Config
function Scanner.run(gui,progress)
    local found,stack={}, {game}
    local visited=0
    while #stack>0 and visited<C.MaxObjects and #found<C.MaxScripts do
        if not gui.Parent then return found,true end
        local obj=table.remove(stack)
        visited+=1
        if obj~=gui and obj.ClassName~='CoreGui' then
            if obj:IsA('LocalScript') or obj:IsA('ModuleScript') then
                found[#found+1]={name=obj.Name,path=obj:GetFullName(),object=obj}
            end
            local ok,children=pcall(function() return obj:GetChildren() end)
            if ok then
                for i=#children,1,-1 do
                    if #stack+visited>=C.MaxObjects then break end
                    stack[#stack+1]=children[i]
                end
            end
        end
        if visited%C.Batch==0 then
            progress(#found,visited)
            task.wait()
        end
    end
    table.sort(found,function(a,b) return a.path<b.path end)
    return found,#stack>0 or visited>=C.MaxObjects
end
return Scanner
