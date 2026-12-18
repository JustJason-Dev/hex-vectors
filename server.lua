RegisterCommand('vectors', function(source)
    if source > 0 then TriggerClientEvent('hex-vectors:toggle', source) end
end, true)
