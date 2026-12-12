local P={}
function P.create(ctx,panel)
    local W,C=Modules.Widgets,ctx.C;local selected;local collapsed={};local rows={}
    W.label(panel,'  Properties',UDim2.new(1,-40,0,28),UDim2.new(),C)
    local title=W.label(panel,'No selection',UDim2.new(1,-8,0,23),UDim2.fromOffset(4,29),C);title.TextColor3=C.muted
    local filter=W.input(panel,UDim2.new(1,-8,0,29),UDim2.fromOffset(4,54),C,'Filter Properties')
    local scroll=W.scroll(panel,UDim2.new(1,0,1,-86),UDim2.fromOffset(0,86),C);scroll.ScrollingDirection=Enum.ScrollingDirection.Y
    local render,refresh
    local virtual=Modules.VirtualList.attach(scroll,29,function(parent)
        local row={};row.frame=W.frame(parent,UDim2.new(1,-5,0,29),UDim2.new(),C.bg)
        row.label=W.label(row.frame,'',UDim2.new(.49,-4,1,0),UDim2.fromOffset(4,0),C)
        row.value=W.label(row.frame,'',UDim2.new(.51,-4,1,0),UDim2.new(.49,4,0,0),C)
        row.value.TextColor3=C.muted
        row.toggle=W.button(row.frame,'',UDim2.fromScale(1,1),UDim2.new(),C,function() local r=row.record;if r and r.header then collapsed[r.category]=not collapsed[r.category];render() end end);row.toggle.TextXAlignment=Enum.TextXAlignment.Left
        row.edit=W.input(row.frame,UDim2.new(.51,-4,1,-2),UDim2.new(.49,4,0,1),C,'Value');row.edit.TextSize=15
        row.edit.FocusLost:Connect(function(enter)
            local r=row.record;if not enter or not r or r.header or not ctx.studio or not selected or row.boundObject~=selected then return end
            local ok,v=Modules.ValueParser.parse(row.edit.Text,r.value);if not ok then ctx.status(v);refresh();return end
            local success,err=pcall(function() if r.attribute then selected:SetAttribute(r.name,v) else selected[r.name]=v end end)
            ctx.status(success and ('Updated '..r.name) or tostring(err));refresh()
        end)
        return row
    end,function(row,r,i)
        if row.edit:IsFocused() then if row.record==r then return end;row.record=nil;row.edit:ReleaseFocus(false) end
        row.record=r;row.boundObject=selected;row.frame.BackgroundColor3=i%2==0 and C.panel or C.bg
        row.toggle.Visible=r.header==true;row.label.Visible=not r.header;row.value.Visible=false;row.edit.Visible=false
        if r.header then row.toggle.Text='  '..(collapsed[r.category] and '▸ ' or '▾ ')..r.category;return end
        row.label.Text=r.name;local text=Modules.PropertyCatalog.format(r.value)
        local editable=ctx.studio and r.writable and r.name~='Parent' and Modules.ValueParser.supports(r.value)
        row.edit.Visible=editable;row.value.Visible=not editable;row.edit.Text=text;row.value.Text=text
    end)
    render=function(reset)
        local visible,last={},nil;local q=filter.Text:lower()
        for _,r in ipairs(rows) do if q=='' or (r.name..' '..r.category):lower():find(q,1,true) then
            if last~=r.category then last=r.category;visible[#visible+1]={header=true,category=last} end
            if not collapsed[last] or q~='' then visible[#visible+1]=r end
        end end
        virtual.set(visible,reset)
    end
    refresh=function() if selected and selected.Parent then rows=Modules.PropertyCatalog.rows(selected);title.Text=selected.Name..' : '..selected.ClassName else rows={};title.Text='No live selection' end;render() end
    W.button(panel,'↻',UDim2.fromOffset(36,26),UDim2.new(1,-37,0,1),C,refresh)
    filter:GetPropertyChangedSignal('Text'):Connect(function() render(true) end)
    local conn;local queued=false
    local function disconnect() if conn then conn:Disconnect();conn=nil end end
    panel.Destroying:Connect(disconnect)
    return {show=function(obj)
        disconnect();selected=obj;refresh();scroll.CanvasPosition=Vector2.zero
        if selected then conn=selected.Changed:Connect(function()
            if queued then return end;queued=true
            task.delay(.4,function() queued=false;if not panel.Parent or not selected then return end
                local focused=game:GetService('UserInputService'):GetFocusedTextBox()
                if focused and focused:IsDescendantOf(scroll) then return end
                refresh()
            end)
        end) end
    end}
end
return P
