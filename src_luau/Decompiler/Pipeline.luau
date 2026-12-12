local P={}
local C=Modules.Config
local cache,order={},{}
function P.clear() table.clear(cache);table.clear(order) end
function P.open(record,player)
    local source=record.source
    local obj=record.object
    if obj and not source then
        if cache[obj] then return cache[obj],'Cached source' end
        local supplied=obj:GetAttribute('SourceText')
        if type(supplied)=='string' then source=supplied else
            local err
            source,err=Modules.DeltaApisDecompile.read(obj,player)
            if not source then return nil,err end
        end
    end
    if type(source)~='string' then return nil,'Source unavailable' end
    if #source>C.MaxSource then return nil,'Source exceeds mobile limit; not truncated.' end
    if obj then
        if #order>=C.CacheEntries then cache[table.remove(order,1)]=nil end
        order[#order+1]=obj;cache[obj]=source
    end
    return source,'Source ready'
end
function P.rename(source)
    if #source>C.MaxSource then return source,{changed=0,reason='Mobile limit'} end
    local ok,result,report=pcall(Modules.Renamer.run,source)
    if not ok then return source,{changed=0,reason='Original retained: '..tostring(result)} end
    if result==source then return source,report end
    local original=Modules.SyntaxGuard.check(source)
    local valid,err=Modules.SyntaxGuard.check(result)
    if original==false or valid==false then
        return source,{changed=0,reason='Syntax check rejected transformation: '..tostring(err or 'invalid original')}
    end
    if valid then report.reason='Syntax checked; semantic equivalence not proven' end
    return result,report
end
return P
