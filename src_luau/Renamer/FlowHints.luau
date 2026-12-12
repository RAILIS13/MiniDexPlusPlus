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
