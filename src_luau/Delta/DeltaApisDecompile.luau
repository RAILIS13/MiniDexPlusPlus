local Native={busy=false}
function Native.read(obj,player)
    if not Modules.DeltaApis.ownsPlace(player) then
        return nil,'Native viewer is limited to personally owned places.'
    end
    if not Modules.DeltaApis.available().decompile then
        return nil,'Native decompiler unavailable.'
    end
    if Native.busy then return nil,'Decompiler busy.' end
    Native.busy=true
    local ok,source=pcall(decompile,obj)
    Native.busy=false
    if not ok then return nil,tostring(source) end
    if type(source)~='string' or source=='' then return nil,'No source returned.' end
    return source
end
return Native
