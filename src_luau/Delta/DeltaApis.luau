local API={}
function API.available()
    return {decompile=type(decompile)=='function'}
end
function API.ownsPlace(player)
    return player~=nil and game.CreatorType==Enum.CreatorType.User
        and game.CreatorId==player.UserId
end
return API
