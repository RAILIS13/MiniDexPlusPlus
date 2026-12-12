local L={}
function L.arrange(ctx)
    local w=ctx.main.AbsoluteSize.X;local h=ctx.main.AbsoluteSize.Y
    local narrow=w<720 or h<285 or ctx.solo==true;local p=ctx.panels;local s=ctx.splitters
    if s then s.vertical.Visible=not narrow;s.horizontal.Visible=not narrow end
    if narrow then
        for name,panel in pairs(p) do panel.Position=UDim2.fromOffset(0,62);panel.Size=UDim2.new(1,0,1,-84);panel.Visible=name==ctx.focus end
    else
        local right=math.clamp(ctx.rightWidth or math.floor(w*.34),240,math.floor(w*.49));local total=math.max(1,h-84);local top=math.floor(total*(ctx.split or .55));local gap=8
        p.Editor.Position=UDim2.fromOffset(0,62);p.Editor.Size=UDim2.new(1,-right-gap,1,-84)
        p.Explorer.Position=UDim2.new(1,-right,0,62);p.Explorer.Size=UDim2.new(0,right,0,top)
        p.Properties.Position=UDim2.new(1,-right,0,62+top+gap);p.Properties.Size=UDim2.new(0,right,0,math.max(0,total-top-gap))
        if s then s.vertical.Position=UDim2.new(1,-right-gap,0,62);s.vertical.Size=UDim2.new(0,gap,1,-84);s.horizontal.Position=UDim2.new(1,-right,0,62+top);s.horizontal.Size=UDim2.new(0,right,0,gap) end
        for _,panel in pairs(p) do panel.Visible=true end
    end
end
return L
