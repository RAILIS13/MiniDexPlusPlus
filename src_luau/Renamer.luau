local Lexer=Modules.Lexer
local Renamer={}
local function inferred(rhs)
    local n=rhs:match(':GetService%s*%(%s*["\']([%a_][%w_]*)["\']%s*%)') or rhs:match(':WaitForChild%s*%(%s*["\']([%a_][%w_]*)["\']%s*%)') or rhs:match(':FindFirstChild%s*%(%s*["\']([%a_][%w_]*)["\']%s*%)')
    if n then return n end
    n=rhs:match('^Instance%.new%s*%(%s*["\']([%a_][%w_]*)["\']%s*%)$')
    if n then return n end
    if rhs:match('^script%.Parent$') then return 'RootGui' end
    if rhs:match('^string%.split%s*%(') then return 'lines' end
    if rhs:match('^#%s*[%a_][%w_]*$') then return 'count' end
    if rhs:match('^%{%s*%}$') then return 'items' end
    n=Modules.FlowHints.infer(rhs); if n then return n end
    n=rhs:match('%.([%a_][%w_]*)$'); if n then return n end
end
local reserved={['and']=true,['break']=true,['do']=true,['else']=true,['elseif']=true,['end']=true,['false']=true,['for']=true,['function']=true,['if']=true,['in']=true,['local']=true,['nil']=true,['not']=true,['or']=true,['repeat']=true,['return']=true,['then']=true,['true']=true,['until']=true,['while']=true,['continue']=true,['type']=true,['export']=true}
function Renamer.run(source)
    local ok,t=pcall(Lexer.scan,source)
    if not ok then return source,{changed=0,reason=tostring(t)} end
    local sig,used,lines={}, {},{}
    for _,x in ipairs(t) do
        if x.kind~='space' and x.kind~='comment' then
            sig[#sig+1]=x; x.index=#sig
            lines[x.line]=lines[x.line] or {}; table.insert(lines[x.line],x)
            if x.kind=='id' then used[x.text]=true end
        end
    end
    local function at(i) return sig[i] and sig[i].text or '' end
    -- Typed source is not transformed by this deliberately conservative pass.
    for i,x in ipairs(sig) do
        if x.text=='::' or ((x.text=='type' or x.text=='export') and x.kind=='id') or (x.text==':' and at(i+2)~='(') then
            return source,{changed=0,reason='Unsupported type or method syntax; original retained'}
        end
    end
    local candidates={}
    for line=1,(sig[#sig] and sig[#sig].line or 0) do
        local a=lines[line]
        if a then
            if #a<4 or a[1].text~='local' or a[2].kind~='id' or a[3].text~='=' then break end
            local balance=0; local valid=true
            for k=4,#a do
                local v=a[k].text
                if v=='(' or v=='{' or v=='[' then balance+=1 elseif v==')' or v=='}' or v==']' then balance-=1 end
                if balance<0 or v==';' or v=='function' or v=='if' or v=='then' or v=='do' or v=='end' or v=='local' then valid=false end
            end
            if not valid or balance~=0 or a[#a].kind=='symbol' and not ({[')']=true,['}']=true,[']']=true})[a[#a].text] then break end
            local follow=at(a[#a].index+1)
            if follow=='(' or follow=='{' or follow=='.' or follow==':' or follow=='[' or follow=='+' or follow=='-' or follow=='*' or follow=='/' or follow=='..' or follow=='and' or follow=='or' or (sig[a[#a].index+1] and sig[a[#a].index+1].kind=='string') then break end
            local old=a[2].text
            local rhs=source:sub(a[4].a,a[#a].b)
            local name=inferred(rhs)
            if name and (old:match('^v%d+$') or old:match('^v_u_%d+$')) and not candidates[old] then
                candidates[old]={token=a[2],name=name,stop=a[#a].index}
            end
        end
    end
    -- Mark all possible local/for/function binding headers. Ambiguity rejects that name.
    local headers={}
    for i,x in ipairs(sig) do
        if x.text=='local' or x.text=='for' then
            local j=i+1
            if at(j)=='function' then j+=1 end
            while sig[j] and sig[j].kind=='id' do
                headers[j]=true; j+=1
                if at(j)~=',' then break end
                j+=1
            end
        end
        if x.text=='function' then
            local j=i+1
            while sig[j] and at(j)~='(' do headers[j]=true; j+=1 end
            if sig[j] then
                j+=1; local d=1
                while sig[j] and d>0 do
                    if at(j)=='(' then d+=1 elseif at(j)==')' then d-=1 end
                    headers[j]=true; j+=1
                end
            end
        end
    end
    local replacements,report={},{}
    local names={}; for old in pairs(candidates) do names[#names+1]=old end; table.sort(names)
    for _,old in ipairs(names) do
        local c=candidates[old]; local refs={}; local safe=true; local curly=0
        for i,x in ipairs(sig) do
            if x.text=='{' then curly+=1 elseif x.text=='}' then curly-=1 end
            if x.kind=='id' and x.text==old then
                if x==c.token then refs[#refs+1]=x
                elseif at(i-1)=='.' or at(i-1)==':' then -- Member name, not a binding.
                elseif i<=c.stop or headers[i] or (curly>0 and at(i+1)=='=') then safe=false; break
                else refs[#refs+1]=x end
            end
        end
        if safe and not reserved[c.name] then
            local n=c.name; local k=2
            while used[n] or reserved[n] do n=c.name..k; k+=1 end
            used[n]=true
            for _,x in ipairs(refs) do replacements[x.a]=n end
            report[#report+1]=old..' -> '..n
        end
    end
    local out={}; for _,x in ipairs(t) do out[#out+1]=replacements[x.a] or x.text end
    return table.concat(out),{changed=#report,renames=report,reason='Conservative source pass; compiler validation is external'}
end
return Renamer
