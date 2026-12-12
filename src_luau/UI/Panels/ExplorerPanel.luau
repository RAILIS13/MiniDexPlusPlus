local E={}
function E.create(ctx,panel)
    local W,C=Modules.Widgets,ctx.C;local records,expanded,stars={}, {},setmetatable({},{__mode='k'});local chosen;local scanning=false;local filter='All';local fi=1;local filters={'All','Scripts','LocalScript','ModuleScript','Stars'}
    W.label(panel,'  Explorer',UDim2.new(1,-76,0,28),UDim2.new(),C)
    local search=W.input(panel,UDim2.new(1,-8,0,30),UDim2.fromOffset(4,30),C,'Search Explorer')
    local footer=W.label(panel,'',UDim2.new(1,-8,0,24),UDim2.new(0,4,1,-24),C)
    local list=W.scroll(panel,UDim2.new(1,0,1,-119),UDim2.fromOffset(0,95),C);list.ScrollingDirection=Enum.ScrollingDirection.Y
    local render,scan;local tapObj,tapTime
    local virtual=Modules.VirtualList.attach(list,30,function(parent)
        local row={};row.frame=W.frame(parent,UDim2.new(1,-5,0,30),UDim2.new(),C.bg)
        row.arrow=W.button(row.frame,'',UDim2.fromOffset(26,30),UDim2.new(),C,function() local r=row.record;if r and r.hasChildren then expanded[r.object]=not expanded[r.object];render() end end);row.arrow.BackgroundTransparency=1
        row.icon=W.new('ImageLabel',row.frame,{Size=UDim2.fromOffset(18,18),BackgroundTransparency=1,ZIndex=3})
        row.fallback=W.label(row.frame,'',UDim2.fromOffset(18,30),UDim2.new(),C);row.fallback.ZIndex=2
        row.name=W.button(row.frame,'',UDim2.new(),UDim2.new(),C,function()
            local r=row.record;if not r or not r.object.Parent then return end
            local now=os.clock();local double=tapObj==r.object and now-(tapTime or 0)<.45;tapObj=r.object;tapTime=now;chosen=r.object;ctx.select(r,double);render()
        end);row.name.TextXAlignment=Enum.TextXAlignment.Left;row.name.BackgroundTransparency=1;row.name.TextTruncate=Enum.TextTruncate.AtEnd
        return row
    end,function(row,r)
        row.record=r;local depth=(search.Text=='' and filter=='All') and math.min(12,r.depth)*13 or 0
        row.frame.BackgroundColor3=chosen==r.object and C.accent or C.bg
        row.arrow.Position=UDim2.fromOffset(depth,0);row.arrow.Text=r.hasChildren and (expanded[r.object] and '▾' or '▸') or ''
        row.icon.Position=UDim2.fromOffset(depth+26,6);row.fallback.Position=UDim2.fromOffset(depth+26,0);Modules.Icons.apply(row.icon,row.fallback,r.class,ctx.studio)
        row.name.Position=UDim2.fromOffset(depth+48,0);row.name.Size=UDim2.new(1,-depth-48,1,0);row.name.Text=(stars[r.object] and '★ ' or '')..r.name
    end)
    render=function(reset)
        local rows=Modules.Tree.visible(records,expanded,search.Text,filter,stars);virtual.set(rows,reset);footer.Text=string.format('%d visible / %d objects',#rows,#records)
    end
    scan=function()
        if scanning then return end;scanning=true;ctx.status('Scanning project…')
        task.spawn(function()
            local roots=Modules.Roots.get(ctx.studio);local ok,items,limited=pcall(Modules.Tree.collect,roots,function() return ctx.gui.Parent~=nil end,function(n) ctx.status('Scanned '..n) end)
            scanning=false;if not ctx.gui.Parent then return end
            if not ok then ctx.status(items);return end
            records=items;for _,r in ipairs(roots) do if expanded[r]==nil then expanded[r]=true end end;render(true)
            ctx.status(#roots==0 and 'Create ExpPlusProject in your own experience' or (#records..' objects'..(limited and ' (limit)' or '')))
        end)
    end
    W.button(panel,'↻',UDim2.fromOffset(36,26),UDim2.new(1,-36,0,1),C,scan)
    W.button(panel,'Open',UDim2.fromOffset(42,26),UDim2.new(1,-80,0,1),C,function() for _,r in ipairs(records) do if r.object==chosen then ctx.select(r,true);break end end end)
    local fb;fb=W.button(panel,'All',UDim2.new(.55,-5,0,28),UDim2.fromOffset(4,64),C,function() fi=fi%#filters+1;filter=filters[fi];fb.Text=filter;render(true) end)
    W.button(panel,'☆',UDim2.new(.2,-3,0,28),UDim2.new(.55,0,0,64),C,function() if chosen then stars[chosen]=not stars[chosen];render() end end)
    W.button(panel,'Collapse',UDim2.new(.25,-4,0,28),UDim2.new(.75,0,0,64),C,function() table.clear(expanded);render(true) end)
    local token=0;search:GetPropertyChangedSignal('Text'):Connect(function() token+=1;local n=token;task.delay(.18,function() if ctx.gui.Parent and n==token then render(true) end end) end)
    return {scan=scan,render=render}
end
return E
