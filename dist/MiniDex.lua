-- MiniDex++ V3 | Pure Luau
local Modules = {}
Modules.Config = (function()
return {Version='3.0', MaxObjects=30000, MaxScripts=2000, Batch=100, MaxSource=48000, CacheEntries=12}

end)()
Modules.DeltaApis = (function()
local API={}
function API.available()
    return {decompile=type(decompile)=='function'}
end
function API.ownsPlace(player)
    return player~=nil and game.CreatorType==Enum.CreatorType.User
        and game.CreatorId==player.UserId
end
return API

end)()
Modules.DeltaApisDecompile = (function()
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

end)()
Modules.Scanner = (function()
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

end)()
Modules.Lexer = (function()
local Lexer = {}
function Lexer.scan(s)
    assert(type(s)=="string" and #s<=200000,"Source limit: 200000 bytes")
    local t, i, line = {},1,1
    local function emit(j,kind)
        local x=s:sub(i,j-1)
        t[#t+1]={text=x,kind=kind,a=i,b=j-1,line=line}
        local _,n=x:gsub("\n",""); line+=n; i=j
    end
    local function longAt(p)
        local eq=s:sub(p):match("^%[(=*)%[")
        if eq then
            local _,b=s:find("]"..eq.."]",p+#eq+2,true)
            assert(b,"Unclosed long literal")
            return b+1
        end
    end
    while i<=#s do
        local c=s:sub(i,i); local j=i+1
        if c:match("%s") then
            while j<=#s and s:sub(j,j):match("%s") do j+=1 end
            emit(j,"space")
        elseif s:sub(i,i+1)=="--" then
            j=longAt(i+2) or s:find("\n",i+2,true) or #s+1
            emit(j,"comment")
        elseif c=="`" then error("Interpolated strings: no safe rename in this release")
        elseif c=="'" or c=='"' then
            while j<=#s and s:sub(j,j)~=c do
                if s:sub(j,j)=="\\" then j+=1 end
                j+=1
            end
            assert(j<=#s,"Unclosed string"); emit(j+1,"string")
        elseif c=="[" and longAt(i) then emit(longAt(i),"string")
        elseif c:match("[%a_]") then
            while j<=#s and s:sub(j,j):match("[%w_]") do j+=1 end
            emit(j,"id")
        else
            local two=s:sub(i,i+1)
            if two=="::" or two==".." or two=="==" or two=="~=" or two=="<=" or two==">=" then j+=1 end
            emit(j,"symbol")
        end
    end
    return t
end
return Lexer

end)()
Modules.FlowHints = (function()
local H={}
function H.infer(rhs)
    local methods={GetChildren='children',GetDescendants='descendants',GetTextSize='textBounds',GetBoundingBox='bounds',GetPivot='pivot',Clone='clone',GetPlayers='players',GetFullName='fullName',GetAttribute='attributeValue',GetPropertyChangedSignal='changedSignal'}
    local method=rhs:match(':([%a_][%w_]*)%s*%(')
    if method and methods[method] then return methods[method] end
    if rhs:match('^table%.create%s*%(') then return 'buffer' end
    if rhs:match('^math%.clamp%s*%(') then return 'clampedValue' end
    if rhs:match('^math%.max%s*%(') then return 'maxValue' end
    if rhs:match('^math%.min%s*%(') then return 'minValue' end
    if rhs:match('^Vector2%.new%s*%(') then return 'vector2' end
    if rhs:match('^Vector3%.new%s*%(') then return 'vector3' end
end
return H

end)()
Modules.Renamer = (function()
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

end)()
Modules.Bytecode = (function()
-- Standalone reader for explicitly provided, unencrypted official Luau bytecode.
-- Supported subset: one prototype, straight-line register operations, primitive constants.
local Bytecode={}
function Bytecode.decode(data)
    assert(type(data)=='string' and #data<=262144,'Bytecode size limit')
    local p=1
    local function take(n) assert(n>=0 and p+n-1<=#data,'Truncated bytecode'); local x=data:sub(p,p+n-1);p+=n;return x end
    local function u8() return string.byte(take(1)) end
    local function var()
        local n=0; for k=0,4 do local b=u8(); n+=(b%128)*2^(k*7); if b<128 then assert(n<=4294967295,'Varint overflow'); return n end end; error('Bad varint')
    end
    local function u32() return (string.unpack('<I4',take(4))) end
    local version=u8(); assert(version==6 or version==14,'Unsupported version '..version)
    local tv=u8(); assert(tv>=1 and tv<=3,'Unsupported type version')
    local strings={}; local ns=var(); assert(ns<=10000,'String limit'); for i=1,ns do strings[i]=take(var()) end
    if tv==3 then for i=1,256 do local tag=u8(); if tag==0 then break end; var(); assert(i<256,'Remapping limit') end end
    assert(var()==1,'Only single-prototype chunks supported')
    local protoEnd=nil; if version>=12 then local size=var(); protoEnd=p+size; assert(protoEnd<=#data,'Bad prototype size') end
    local stack,params,ups,va=u8(),u8(),u8(),u8(); assert(params==0 and ups==0,'Parameters/upvalues unsupported'); u8(); take(var())
    local count=var(); assert(count>0 and count<=20000,'Instruction limit')
    local ins={}; for i=1,count do ins[i]=u32() end
    local constants={}; local nk=var(); assert(nk<=10000,'Constant limit')
    for i=1,nk do
        local tag=u8()
        if tag==0 then constants[i]='nil'
        elseif tag==1 then local b=u8(); assert(b<=1,'Bad boolean'); constants[i]=b==1 and 'true' or 'false'
        elseif tag==2 then local n=string.unpack('<d',take(8)); assert(n==n and math.abs(n)<math.huge,'Nonfinite constant'); constants[i]=string.format('%.17g',n); if n==0 and 1/n<0 then constants[i]='-0.0' end
        elseif tag==3 then constants[i]=string.format('%q',assert(strings[var()],'Bad string index'))
        else error('Unsupported constant tag '..tag) end
    end
    assert(var()==0,'Nested prototypes unsupported'); var(); var()
    if u8()~=0 then local gap=u8(); assert(gap<=31,'Bad line gap'); take(count+4*(math.floor((count-1)/2^gap)+1)) end
    if u8()~=0 then local n=var(); assert(n<=10000,'Debug limit'); for _=1,n do var();var();var();u8() end; n=var();assert(n<=10000,'Debug limit');for _=1,n do var() end end
    if protoEnd then assert(p<=protoEnd,'Prototype overflow');take(protoEnd-p) end
    assert(var()==0 and p==#data+1,'Invalid main/trailing bytes')
    local out,regs={},{}
    local function read(r) assert(r<stack and regs[r],'Unknown register '..r); return 'r'..r end
    local function write(r,v) assert(r<stack,'Register outside stack'); out[#out+1]=(regs[r] and '' or 'local ')..'r'..r..' = '..v; regs[r]=true end
    local function k(i) return assert(constants[i+1],'Bad constant index') end
    local ops={[33]='+',[34]='-',[35]='*',[36]='/',[37]='%',[38]='^',[81]='//'}
    local kop={[39]='+',[40]='-',[41]='*',[42]='/',[43]='%',[44]='^',[82]='//'}
    local pc=1; local ended=false
    while pc<=#ins do
        local w=ins[pc]; local op=bit32.band(w,255); local a=bit32.extract(w,8,8); local b=bit32.extract(w,16,8); local c=bit32.extract(w,24,8); local d=bit32.extract(w,16,16)
        if op==0 or op==65 then -- NOP/PREPVARARGS
        elseif op==2 then write(a,'nil')
        elseif op==3 then assert(c==0 and b<=1,'Branching LOADB unsupported');write(a,b==1 and 'true' or 'false')
        elseif op==4 then write(a,tostring(d>=32768 and d-65536 or d))
        elseif op==5 then write(a,k(d))
        elseif op==6 then write(a,read(b))
        elseif ops[op] then write(a,read(b)..' '..ops[op]..' '..read(c))
        elseif kop[op] then write(a,read(b)..' '..kop[op]..' ('..k(c)..')')
        elseif op==50 or op==51 or op==52 then write(a,({[50]='not ',[51]='-',[52]='#'})[op]..read(b))
        elseif op==66 then pc+=1; write(a,k(assert(ins[pc],'Missing AUX')))
        elseif op==22 then
            assert(b>=1,'Variable return unsupported');local ret={};for i=0,b-2 do ret[#ret+1]=read(a+i) end
            out[#out+1]='return'..(#ret>0 and ' '..table.concat(ret,', ') or '');assert(pc==#ins,'Instructions after return unsupported'); ended=true
        else error('Unsupported opcode '..op..' at word '..pc) end
        pc+=1
    end
    assert(ended,'Missing return');return table.concat(out,'\n'),{version=version,instructions=count,constants=nk}
end
function Bytecode.hex(text)
    local h=text:gsub('%s','');assert(#h<=524288 and #h%2==0 and not h:find('[^%da-fA-F]'),'Invalid hex')
    local data=h:gsub('..',function(s) return string.char(tonumber(s,16)) end)
    return Bytecode.decode(data)
end
return Bytecode

end)()
Modules.SyntaxGuard = (function()
local Guard={}
function Guard.check(source)
    if type(loadstring)~='function' then return nil,'Compiler unavailable' end
    -- Compile only: never invoke the returned function.
    local ok,fn,err=pcall(loadstring,source)
    if not ok then return false,tostring(fn) end
    return type(fn)=='function',err
end
return Guard

end)()
Modules.Pipeline = (function()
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

end)()
Modules.UI = (function()
local UI={}
function UI.start()
    local Players=game:GetService('Players')
    local RS=game:GetService('ReplicatedStorage')
    local player=Players.LocalPlayer; assert(player,'Run as a LocalScript in your own experience')
    local parent=player:WaitForChild('PlayerGui',10); assert(parent,'PlayerGui unavailable')
    local old=parent:FindFirstChild('MiniDexV2'); if old then old:Destroy() end
    local C={bg=Color3.fromRGB(20,23,31),panel=Color3.fromRGB(31,37,48),text=Color3.fromRGB(232,239,250),muted=Color3.fromRGB(148,166,191),accent=Color3.fromRGB(55,105,175)}
    local function new(class,p,props)
        local o=Instance.new(class);for k,v in pairs(props) do o[k]=v end;o.Parent=p;return o
    end
    local function round(o) new('UICorner',o,{CornerRadius=UDim.new(0,6)}) end
    local gui=new('ScreenGui',parent,{Name='MiniDexV2',ResetOnSpawn=false,DisplayOrder=20})
    local main=new('Frame',gui,{Size=UDim2.fromScale(.96,.9),Position=UDim2.fromScale(.02,.05),BackgroundColor3=C.bg,BorderSizePixel=0,ClipsDescendants=true});round(main)
    local function button(p,txt,size,pos,fn)
        local b=new('TextButton',p,{Text=txt,Size=size,Position=pos,BackgroundColor3=C.panel,TextColor3=C.text,Font=Enum.Font.GothamMedium,TextSize=13,BorderSizePixel=0});round(b);if fn then b.Activated:Connect(fn) end;return b
    end
    local function label(p,txt,size,pos)
        return new('TextLabel',p,{Text=txt,Size=size,Position=pos,BackgroundTransparency=1,TextColor3=C.muted,Font=Enum.Font.Gotham,TextSize=12,TextXAlignment=Enum.TextXAlignment.Left,TextTruncate=Enum.TextTruncate.AtEnd})
    end
    local title=label(main,'MINIDEX++  /  LUAU V3',UDim2.new(1,-100,0,36),UDim2.fromOffset(10,0));title.TextColor3=C.text
    local restore=button(gui,'DEX',UDim2.fromOffset(58,40),UDim2.fromOffset(12,60),function() end);restore.Visible=false
    restore.Activated:Connect(function() main.Visible=true;restore.Visible=false end)
    button(main,'–',UDim2.fromOffset(36,30),UDim2.new(1,-78,0,3),function() main.Visible=false;restore.Visible=true end)
    button(main,'X',UDim2.fromOffset(36,30),UDim2.new(1,-39,0,3),function() gui:Destroy() end)
    local tabs=new('Frame',main,{Size=UDim2.new(1,-12,0,34),Position=UDim2.fromOffset(6,38),BackgroundTransparency=1})
    local explorer=new('Frame',main,{Size=UDim2.new(.34,-8,1,-108),Position=UDim2.fromOffset(6,76),BackgroundColor3=C.panel,BorderSizePixel=0});round(explorer)
    local view=new('Frame',main,{Size=UDim2.new(.66,-8,1,-108),Position=UDim2.new(.34,2,0,76),BackgroundColor3=C.panel,BorderSizePixel=0});round(view)
    local status=label(main,'Ready • select a script',UDim2.new(1,-14,0,28),UDim2.new(0,7,1,-28))
    local search=new('TextBox',explorer,{Size=UDim2.new(1,-10,0,32),Position=UDim2.fromOffset(5,5),Text='',PlaceholderText='Search files',ClearTextOnFocus=false,TextColor3=C.text,PlaceholderColor3=C.muted,TextSize=13,BackgroundColor3=C.bg,Font=Enum.Font.Gotham,BorderSizePixel=0});round(search)
    local list=new('ScrollingFrame',explorer,{Size=UDim2.new(1,-10,1,-80),Position=UDim2.fromOffset(5,42),CanvasSize=UDim2.new(),ScrollBarThickness=4,BackgroundTransparency=1,BorderSizePixel=0})
    local pager=label(explorer,'1/1',UDim2.new(.42,0,0,30),UDim2.new(.32,0,1,-33));pager.TextXAlignment=Enum.TextXAlignment.Center
    local scroll=new('ScrollingFrame',view,{Size=UDim2.new(1,-10,1,-42),Position=UDim2.fromOffset(5,5),CanvasSize=UDim2.fromOffset(1,1),ScrollingDirection=Enum.ScrollingDirection.XY,ScrollBarThickness=5,BackgroundColor3=C.bg,BorderSizePixel=0})
    local code=new('TextBox',scroll,{Size=UDim2.fromOffset(400,160),Position=UDim2.fromOffset(6,6),Text='',PlaceholderText='Paste source or select a file',ClearTextOnFocus=false,MultiLine=true,TextWrapped=false,TextXAlignment=Enum.TextXAlignment.Left,TextYAlignment=Enum.TextYAlignment.Top,Font=Enum.Font.Code,TextSize=14,TextColor3=C.text,BackgroundTransparency=1})
    local function resize()
        local width,lines=0,0;for l in (code.Text..'\n'):gmatch('(.-)\n') do width=math.max(width,#l);lines+=1 end
        local w=math.max(scroll.AbsoluteWindowSize.X-12,math.min(24000,width*9+20));local h=math.max(scroll.AbsoluteWindowSize.Y-12,math.min(300000,lines*19+20));code.Size=UDim2.fromOffset(w,h);scroll.CanvasSize=UDim2.fromOffset(w+12,h+12)
    end
    local current, result, mode = '', '', 'source'
    local function display(text) code.Text=text;scroll.CanvasPosition=Vector2.zero;resize() end
    local timer=0;code:GetPropertyChangedSignal('Text'):Connect(function() timer+=1;local id=timer;task.delay(.15,function() if gui.Parent and id==timer then resize() end end) end)
    local function switch(nextMode)
        if mode=='source' then current=code.Text end
        mode=nextMode;code.TextEditable=mode=='source';display(mode=='source' and current or result)
    end
    button(tabs,'Source',UDim2.new(.24,-3,1,0),UDim2.new(),function() switch('source') end)
    button(tabs,'Rename',UDim2.new(.25,-3,1,0),UDim2.new(.25,0,0,0),function()
        if mode=='source' then current=code.Text end
        local report;result,report=Modules.Pipeline.rename(current);status.Text=tostring(report.changed)..' renamed • '..report.reason;switch('result')
    end)
    button(tabs,'Decode HEX',UDim2.new(.25,-3,1,0),UDim2.new(.5,0,0,0),function()
        if mode=='source' then current=code.Text end
        local ok,r,info=pcall(Modules.Bytecode.hex,current);if ok then result=r;status.Text='Bytecode v'..info.version..' • '..info.instructions..' words' else result='-- '..tostring(r);status.Text='Unsupported or invalid bytecode' end;switch('result')
    end)
    button(tabs,'Result',UDim2.new(.25,-3,1,0),UDim2.new(.75,0,0,0),function() switch('result') end)
    button(view,'Use result as source',UDim2.new(1,-10,0,30),UDim2.new(0,5,1,-34),function() current=result;mode='source';code.TextEditable=true;display(current) end)
    local files={}
    local page=1
    local busy,scanning=false,false
    local function openRecord(f)
        if busy then status.Text='Viewer busy';return end
        busy=true;status.Text='Opening '..f.name
        task.spawn(function()
            local ok,source,reason=pcall(Modules.Pipeline.open,f,player)
            busy=false
            if not gui.Parent then return end
            if not ok then reason=tostring(source);source=nil end
            current=source or ('-- '..tostring(reason))
            result='';mode='source';code.TextEditable=true
            display(current);status.Text=source and f.path or tostring(reason)
        end)
    end
    local function render()
        for _,o in ipairs(list:GetChildren()) do o:Destroy() end
        local selected={};local q=search.Text:lower()
        for _,f in ipairs(files) do
            if f.path:lower():find(q,1,true) then selected[#selected+1]=f end
        end
        local pages=math.max(1,math.ceil(#selected/15))
        page=math.clamp(page,1,pages);pager.Text=page..' / '..pages
        local n=0
        for i=(page-1)*15+1,math.min(page*15,#selected) do
            local f=selected[i]
            local prefix=f.object and (f.object:IsA('ModuleScript') and '[M] ' or '[L] ') or '[F] '
            local b=button(list,prefix..f.name,UDim2.new(1,-5,0,32),UDim2.fromOffset(0,n*35),function() openRecord(f) end)
            b.TextTruncate=Enum.TextTruncate.AtEnd;n+=1
        end
        list.CanvasSize=UDim2.fromOffset(0,n*35);list.CanvasPosition=Vector2.zero
    end
    local function scan()
        if scanning then return end
        scanning=true;Modules.Pipeline.clear();status.Text='Scanning...'
        task.spawn(function()
            local ok,found,limited=pcall(Modules.Scanner.run,gui,function(n,v)
                if gui.Parent then status.Text=n..' scripts / '..v..' objects' end
            end)
            scanning=false
            if not gui.Parent then return end
            if not ok then status.Text=tostring(found);return end
            files=found
            local root=RS:FindFirstChild('MiniDexSources')
            if root then
                for _,o in ipairs(root:GetChildren()) do
                    if o:IsA('StringValue') then
                        files[#files+1]={name=o.Name,path=o:GetFullName(),source=o.Value}
                    end
                end
            end
            page=1;render()
            status.Text=#files..' scripts'..(limited and ' (scan limit)' or '')
        end)
    end
    search.Size=UDim2.new(1,-48,0,32)
    button(explorer,'R',UDim2.fromOffset(36,32),UDim2.new(1,-41,0,5),scan)
    button(explorer,'<',UDim2.new(.28,0,0,30),UDim2.new(0,4,1,-33),function() page-=1;render() end)
    button(explorer,'>',UDim2.new(.28,0,0,30),UDim2.new(.72,-4,1,-33),function() page+=1;render() end)
    local searchId=0
    search:GetPropertyChangedSignal('Text'):Connect(function()
        searchId+=1;local id=searchId
        task.delay(.2,function() if gui.Parent and id==searchId then page=1;render() end end)
    end)
    display('-- Select a script or paste source');scan()
    return gui
end
return UI

end)()
if game ~= nil then Modules.UI.start() end
return Modules
