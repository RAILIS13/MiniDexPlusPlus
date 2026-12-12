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
    local title=label(main,'MINIDEX++  /  LUAU V2',UDim2.new(1,-100,0,36),UDim2.fromOffset(10,0));title.TextColor3=C.text
    local restore=button(gui,'DEX',UDim2.fromOffset(58,40),UDim2.fromOffset(12,60),function() end);restore.Visible=false
    restore.Activated:Connect(function() main.Visible=true;restore.Visible=false end)
    button(main,'–',UDim2.fromOffset(36,30),UDim2.new(1,-78,0,3),function() main.Visible=false;restore.Visible=true end)
    button(main,'X',UDim2.fromOffset(36,30),UDim2.new(1,-39,0,3),function() gui:Destroy() end)
    local tabs=new('Frame',main,{Size=UDim2.new(1,-12,0,34),Position=UDim2.fromOffset(6,38),BackgroundTransparency=1})
    local explorer=new('Frame',main,{Size=UDim2.new(.34,-8,1,-108),Position=UDim2.fromOffset(6,76),BackgroundColor3=C.panel,BorderSizePixel=0});round(explorer)
    local view=new('Frame',main,{Size=UDim2.new(.66,-8,1,-108),Position=UDim2.new(.34,2,0,76),BackgroundColor3=C.panel,BorderSizePixel=0});round(view)
    local status=label(main,'Ready • source supplied by you only',UDim2.new(1,-14,0,28),UDim2.new(0,7,1,-28))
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
        local report;result,report=Modules.Renamer.run(current);status.Text=tostring(report.changed)..' renamed • '..report.reason;switch('result')
    end)
    button(tabs,'Decode HEX',UDim2.new(.25,-3,1,0),UDim2.new(.5,0,0,0),function()
        if mode=='source' then current=code.Text end
        local ok,r,info=pcall(Modules.Bytecode.hex,current);if ok then result=r;status.Text='Bytecode v'..info.version..' • '..info.instructions..' words' else result='-- '..tostring(r);status.Text='Unsupported or invalid bytecode' end;switch('result')
    end)
    button(tabs,'Result',UDim2.new(.25,-3,1,0),UDim2.new(.75,0,0,0),function() switch('result') end)
    button(view,'Use result as source',UDim2.new(1,-10,0,30),UDim2.new(0,5,1,-34),function() current=result;mode='source';code.TextEditable=true;display(current) end)
    local files={{name='Example.luau',source='local v_u_1 = game:GetService("TextService")\nlocal v2 = script.Parent\nlocal v3 = v2:WaitForChild("Base")\nreturn v3'}}
    -- Explicit opt-in folder only. No protected source, bytecode extraction, or executor APIs.
    local root=RS:FindFirstChild('MiniDexSources')
    if root then
        for _,o in ipairs(root:GetChildren()) do
            if #files>=250 then break end
            local s=o:IsA('StringValue') and o.Value or o:GetAttribute('SourceText')
            if type(s)=='string' and #s<=200000 then files[#files+1]={name=o.Name,source=s} end
        end
    end
    local page=1;local function render()
        for _,o in ipairs(list:GetChildren()) do o:Destroy() end
        local selected={};local q=search.Text:lower();for _,f in ipairs(files) do if f.name:lower():find(q,1,true) then selected[#selected+1]=f end end
        local pages=math.max(1,math.ceil(#selected/15));page=math.clamp(page,1,pages);pager.Text=page..' / '..pages
        local n=0;for i=(page-1)*15+1,math.min(page*15,#selected) do local f=selected[i];local b=button(list,f.name,UDim2.new(1,-5,0,32),UDim2.fromOffset(0,n*35),function() current=f.source;result='';mode='source';code.TextEditable=true;display(current);status.Text=f.name end);b.TextTruncate=Enum.TextTruncate.AtEnd;n+=1 end
        list.CanvasSize=UDim2.fromOffset(0,n*35);list.CanvasPosition=Vector2.zero
    end
    button(explorer,'<',UDim2.new(.28,0,0,30),UDim2.new(0,4,1,-33),function() page-=1;render() end)
    button(explorer,'>',UDim2.new(.28,0,0,30),UDim2.new(.72,-4,1,-33),function() page+=1;render() end)
    search:GetPropertyChangedSignal('Text'):Connect(function() page=1;render() end)
    render();current=files[1].source;display(current)
    return gui
end
return UI
