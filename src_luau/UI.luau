local UI={}
function UI.start()
    local C,W=Modules.Theme(),Modules.Widgets;local gui,main,studio=Modules.Host.create(C)
    local ctx={C=C,gui=gui,main=main,studio=studio,focus='Explorer',panels={}}
    local status=W.label(main,'Ready',UDim2.new(1,-8,0,21),UDim2.new(0,4,1,-21),C);status.TextColor3=C.muted
    ctx.status=function(message) if gui.Parent then status.Text=tostring(message) end end
    W.label(main,'  Exp++  |  Studio workspace',UDim2.new(1,-120,0,30),UDim2.new(),C)
    W.button(main,'×',UDim2.fromOffset(40,28),UDim2.new(1,-40,0,0),C,function() if studio then gui.Enabled=false else gui:Destroy() end end)
    local solo=W.button(main,'▣',UDim2.fromOffset(40,28),UDim2.new(1,-80,0,0),C,function() ctx.solo=not ctx.solo;Modules.Layout.arrange(ctx) end)
    if not studio then
        local reopen=W.button(gui,'Exp++',UDim2.fromOffset(78,36),UDim2.fromOffset(8,8),C,function() main.Visible=true;gui.ExpRestore.Visible=false end);reopen.Name='ExpRestore';reopen.Visible=false
        W.button(main,'−',UDim2.fromOffset(40,28),UDim2.new(1,-120,0,0),C,function() main.Visible=false;reopen.Visible=true end)
    end
    local nav={}
    for i,name in ipairs({'Editor','Explorer','Properties'}) do
        ctx.panels[name]=W.frame(main,UDim2.new(),UDim2.new(),C.panel)
        nav[name]=W.button(main,name,UDim2.new(1/3,-1,0,29),UDim2.new((i-1)/3,0,0,31),C,function() ctx.focus=name;for k,b in pairs(nav) do b.BackgroundColor3=k==name and C.accent or C.surface end;Modules.Layout.arrange(ctx) end)
    end
    nav.Explorer.BackgroundColor3=C.accent
    ctx.toggleFocus=function(name) ctx.focus=name;ctx.solo=not ctx.solo;Modules.Layout.arrange(ctx) end
    local props=Modules.PropertiesPanel.create(ctx,ctx.panels.Properties);local editor=Modules.EditorPanel.create(ctx,ctx.panels.Editor)
    ctx.select=function(record,open)
        props.show(record.object)
        if open and record.object:IsA('LuaSourceContainer') then editor.open(record);ctx.focus='Editor' elseif open then ctx.focus='Properties' end
        for k,b in pairs(nav) do b.BackgroundColor3=k==ctx.focus and C.accent or C.surface end
        Modules.Layout.arrange(ctx)
    end
    local explorer=Modules.ExplorerPanel.create(ctx,ctx.panels.Explorer)
    Modules.Splitters.attach(ctx);main:GetPropertyChangedSignal('AbsoluteSize'):Connect(function() Modules.Layout.arrange(ctx) end)
    Modules.Layout.arrange(ctx);explorer.scan();return gui
end
return UI
