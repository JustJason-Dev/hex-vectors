local active, frozen = false, false
local colors = {{'Red',255,20,20},{'Lime green',128,255,0},{'Yellow',255,255,0},{'Blue',0,136,255},{'Purple',160,32,255},{'Hot pink',255,20,147},{'White',255,255,255},{'Black',0,0,0}}
local color, heading, height = 2, 0.0, 0.0
local point, valid, pending, lastUI = nil, false, nil, 0
local lastPayload, lastRay, session = nil, 0, 0
local orbSize, mode, preview = 0.03, "orb", nil
local rotationStep = 0.5
local propPitch, propRoll = 0.0, 0.0
local typing = false
local cameraLook = false
local propModel = "prop_strip_pole_01"
local freeMode, rawPoint = true, nil
local previewLights = true
local function applyPreviewLights(entity)
    if entity and entity ~= 0 and DoesEntityExist(entity) then
        SetEntityLights(entity, not previewLights)
    end
end
local surfaceMode, opacity, gizmo, collision = false, 180, false, false
local pedModel = 'a_m_m_business_01'
local recentProps, recentPeds, copied = {}, {}, {}
local undo, redo = {}, {}
local offsetX, offsetY = 0, 0
local function remember(list,value,limit)
    for i=#list,1,-1 do if list[i]==value then table.remove(list,i) end end
    table.insert(list,1,value); if #list>limit then table.remove(list) end
end
local function savePrefs()
    SetResourceKvp('preferences',json.encode({color=color,orbSize=orbSize,rotationStep=rotationStep,freeMode=freeMode,surfaceMode=surfaceMode,opacity=opacity,gizmo=gizmo,recentProps=recentProps,recentPeds=recentPeds,copied=copied}))
end
local ok,prefs=pcall(json.decode,GetResourceKvpString('preferences') or '{}')
if ok and type(prefs)=='table' then
    color=math.max(1,math.min(8,math.floor(tonumber(prefs.color) or 2)))
    orbSize=math.max(.01,math.min(.30,tonumber(prefs.orbSize) or .03)); rotationStep=math.max(.1,math.min(5,tonumber(prefs.rotationStep) or .5))
    freeMode=prefs.freeMode~=false; surfaceMode=prefs.surfaceMode==true; opacity=math.max(30,math.min(255,tonumber(prefs.opacity) or 180)); gizmo=prefs.gizmo==true
    recentProps=type(prefs.recentProps)=='table' and prefs.recentProps or {}; recentPeds=type(prefs.recentPeds)=='table' and prefs.recentPeds or {}; copied=type(prefs.copied)=='table' and prefs.copied or {}
end
local function snapshot() return {raw=rawPoint,h=heading,p=propPitch,r=propRoll,height=height,ox=offsetX,oy=offsetY} end
local function checkpoint()
    undo[#undo+1]=snapshot(); if #undo>60 then table.remove(undo,1) end; redo={}
end
local function restore(v) rawPoint=v.raw; heading=v.h; propPitch=v.p; propRoll=v.r; height=v.height; offsetX=v.ox; offsetY=v.oy end
local groundProbe, groundBase, groundReady = nil, nil, false
local function resetGround() groundProbe=nil; groundBase=nil; groundReady=false end
local loadingModel, requestedAt = nil, 0
local function positionPed(ped, target, h)
    -- SET_ENTITY_COORDS applies the ped radius offset to ground coordinates.
    -- Keep the selected vector unchanged; only position the preview entity.
    SetEntityCoords(ped,target.x,target.y,target.z,false,false,false,false)
    SetEntityHeading(ped,h)
end
local function clearPreview()
    if preview and DoesEntityExist(preview) then DeleteEntity(preview) end
    preview=nil
    if loadingModel then SetModelAsNoLongerNeeded(loadingModel); loadingModel=nil end
end
local keys = {38,20,177,172,173,174,175}
local function snapping() return not freeMode and not surfaceMode end
local function resolvePoint()
    if not rawPoint then return end
    if not snapping() then point=rawPoint; valid=true; return end
    if not groundBase or #(rawPoint-groundBase)>0.025 then
        resetGround(); groundBase=rawPoint
        groundProbe=StartShapeTestLosProbe(rawPoint.x,rawPoint.y,rawPoint.z+0.15,rawPoint.x,rawPoint.y,rawPoint.z-30.0,17,PlayerPedId(),7)
    end
    if groundProbe then
        local status, hit, coords, normal=GetShapeTestResult(groundProbe)
        if status==2 or status==0 then
            groundProbe=nil
            groundReady=status==2 and (hit==1 or hit==true) and normal.z>0.35
            if groundReady then point=coords end
        end
    end
    valid=groundReady
end
local function publish()
    local signature = string.format("%s:%s:%d:%.3f:%.3f:%.3f:%.3f", tostring(frozen), tostring(valid), color, point and point.x or 0, point and point.y or 0, point and point.z or 0, heading)
    signature=signature .. ":" .. mode .. ":" .. tostring(orbSize) .. ":" .. tostring(freeMode) .. ":" .. propModel .. ":" .. tostring(rotationStep) .. ":" .. tostring(propPitch) .. ":" .. tostring(propRoll)
    local distance=point and #(point-GetEntityCoords(PlayerPedId())) or 0
    signature=signature..tostring(previewLights)
    signature=signature..string.format(':%s:%s:%s:%s:%s:%.1f:%d:%d',tostring(surfaceMode),opacity,tostring(gizmo),tostring(collision),pedModel,distance,#undo,#redo)
    if signature == lastPayload then return end
    lastPayload = signature
    SendNUIMessage({action='update', previewLights=previewLights, surfaceMode=surfaceMode, opacity=opacity, gizmo=gizmo, collision=collision, pedModel=pedModel, distance=distance, pitch=propPitch, roll=propRoll, rotationStep=rotationStep, propModel=propModel, freeMode=freeMode, mode=mode, orbSize=orbSize, frozen=frozen, valid=valid, color=colors[color][1], rgb={colors[color][2],colors[color][3],colors[color][4]}, x=point and point.x or 0, y=point and point.y or 0, z=point and point.z or 0, h=heading})
end
local function close()
    cameraLook=false
    typing=false
    clearPreview(); resetGround(); rawPoint=nil
    session=session+1; lastPayload=nil; active=false; frozen=false; pending=nil; point=nil; valid=false
    SetNuiFocusKeepInput(false)
    SetNuiFocus(false,false)
    SendNUIMessage({action='close'})
end
local function toggleFreeze()
    if not active then return end
    if not frozen and not valid then return end
    frozen=not frozen
    if not frozen and collision then collision=false; if preview then SetEntityCollision(preview,false,false) end end
    cameraLook=false
    pending=nil; lastRay=0
    SetNuiFocus(frozen,frozen)
    typing=false
    SetNuiFocusKeepInput(frozen)
    publish()
end
local function cycle()
    color=color % #colors + 1; savePrefs(); publish()
end
local repeatAt = {}
local function adjust(dh,dz)
    heading=(heading+dh)%360
    if not snapping() then
        height=height+dz
        if rawPoint then rawPoint=vector3(rawPoint.x,rawPoint.y,rawPoint.z+dz); resolvePoint() end
    end
    publish()
end
local function adjustHeld()
    local now=GetGameTimer()
    for _,k in ipairs({172,173,174,175}) do
        if not typing and IsDisabledControlPressed(0,k) then
            if not repeatAt[k] or now>=repeatAt[k] then
                local first=not repeatAt[k]
                if first and frozen then checkpoint() end
                repeatAt[k]=now+(first and 250 or 50)
                if frozen and (IsControlPressed(0,36) or IsDisabledControlPressed(0,36)) then
                    local step=rotationStep*.01; local dx,dy=0,0
                    if k==172 then dy=step elseif k==173 then dy=-step elseif k==174 then dx=-step else dx=step end
                    offsetX=offsetX+dx; offsetY=offsetY+dy
                    if rawPoint then rawPoint=rawPoint+vector3(dx,dy,0); resolvePoint() end
                    publish()
                elseif (IsControlPressed(0,21) or IsDisabledControlPressed(0,21)) then
                    if k==172 then propPitch=(propPitch+rotationStep)%360 elseif k==173 then propPitch=(propPitch-rotationStep)%360 elseif k==174 then propRoll=(propRoll-rotationStep)%360 else propRoll=(propRoll+rotationStep)%360 end
                    publish()
                elseif k==172 then adjust(0,rotationStep*0.01) elseif k==173 then adjust(0,-rotationStep*0.01) elseif k==174 then adjust(-rotationStep,0) else adjust(rotationStep,0) end
            end
        else repeatAt[k]=nil end
    end
end
RegisterNetEvent('hex-vectors:toggle',function()
    if source ~= 65535 then return end
    if active then close(); return end
    propPitch=0.0; propRoll=0.0; offsetX=0; offsetY=0; undo={}; redo={}; collision=false
    active=true; frozen=false; valid=false; point=nil; pending=nil; height=0; heading=GetEntityHeading(PlayerPedId())
    session=session+1; local currentSession=session
    lastPayload=nil; lastRay=0; lastUI=0; repeatAt={}
    SendNUIMessage({action='open',recentProps=recentProps,recentPeds=recentPeds,copied=copied}); publish()
    CreateThread(function()
        while active and session==currentSession do
            if not frozen then
                if pending then
                    local status, hit, coords, normal=GetShapeTestResult(pending)
                    if status==2 then
                        pending=nil; valid=hit==1 or hit==true
                        if valid then rawPoint=vector3(coords.x+offsetX,coords.y+offsetY,coords.z+height)
                            if surfaceMode and normal then
                                -- Transform normal into heading-local coordinates for ZXY rotation.
                                local a=math.rad(heading); local nx=normal.x*math.cos(a)+normal.y*math.sin(a); local ny=-normal.x*math.sin(a)+normal.y*math.cos(a)
                                propRoll=math.deg(math.asin(math.max(-1,math.min(1,nx))))
                                propPitch=math.deg(math.atan(-ny,normal.z))
                            end else rawPoint=nil; resetGround() end
                    elseif status==0 then pending=nil; valid=false; rawPoint=nil; resetGround() end
                end
                if not pending and GetGameTimer()-lastRay>=33 then
                    lastRay=GetGameTimer()
                    local origin=GetGameplayCamCoord(); local rot=GetGameplayCamRot(2)
                    local pitch,yaw=math.rad(rot.x),math.rad(rot.z)
                    local dir=vector3(-math.sin(yaw)*math.cos(pitch),math.cos(yaw)*math.cos(pitch),math.sin(pitch))
                    local dest=origin+dir*70.0
                    pending=StartShapeTestLosProbe(origin.x,origin.y,origin.z,dest.x,dest.y,dest.z,495,preview or PlayerPedId(),7)
                end
                for _,key in ipairs(keys) do DisableControlAction(0,key,true) end
                if IsDisabledControlJustPressed(0,38) then toggleFreeze() end
                if IsDisabledControlJustPressed(0,20) then cycle() end
                if IsDisabledControlJustPressed(0,177) then close() end

            end
            if frozen then
                DisableControlAction(0,36,true)
                -- Keep WASD available while the cursor is active; block combat,
                -- camera movement and tool keys from reaching the game.
                for _,key in ipairs(keys) do DisableControlAction(0,key,true) end
                for _,key in ipairs({24,25,37,44,45,68,69,70,91,92,140,141,142,143,257,263,264}) do
                    DisableControlAction(0,key,true)
                end
                local held = not typing and IsDisabledControlPressed(0,25)
                if held ~= cameraLook then
                    cameraLook=held
                    SetNuiFocus(true,not cameraLook)
                    SetNuiFocusKeepInput(not typing)
                end
                if not cameraLook then
                    DisableControlAction(0,1,true)
                    DisableControlAction(0,2,true)
                end
                DisablePlayerFiring(PlayerId(),true)
                -- Screen-space reticle at the center of the preview camera ray.
                local c=colors[color]
                local sw,sh=GetActiveScreenResolution()
                if sw>0 and sh>0 then
                    DrawRect(0.5,0.5,6.0/sw,6.0/sh, color==8 and 255 or 0,color==8 and 255 or 0,color==8 and 255 or 0,220)
                    DrawRect(0.5,0.5,4.0/sw,4.0/sh,c[2],c[3],c[4],255)
                end
            end
            if active then adjustHeld() end
            if active and rawPoint then resolvePoint() end
            if active and valid and point then
                local c=colors[color]
                if mode ~= 'orb' then
                    if not preview then
                        if not loadingModel then
                            loadingModel=joaat(mode=='prop' and propModel or (mode=='customped' and pedModel or (mode=='male' and 'mp_m_freemode_01' or 'mp_f_freemode_01')))
                            RequestModel(loadingModel); requestedAt=GetGameTimer()
                        elseif HasModelLoaded(loadingModel) then
                            if mode=='prop' then
                                preview=CreateObjectNoOffset(loadingModel,point.x,point.y,point.z,false,false,false)
                            else
                                preview=CreatePed(4,loadingModel,point.x,point.y,point.z,heading,false,false)
                            end
                            SetModelAsNoLongerNeeded(loadingModel); loadingModel=nil
                            if not preview or preview==0 or not DoesEntityExist(preview) then preview=nil; mode='orb'; SendNUIMessage({action='error',message='Model loaded but entity creation failed.'}); publish() else
                                SetEntityAsMissionEntity(preview,true,true)
                                SetEntityCollision(preview,collision,collision)
                                FreezeEntityPosition(preview,true)
                                SetEntityInvincible(preview,true)
                                if mode~='prop' then
                                    SetBlockingOfNonTemporaryEvents(preview,true)
                                    if mode~='customped' then SetPedDefaultComponentVariation(preview) end
                                end
                                SetEntityAlpha(preview,opacity,false)
                                if mode=='prop' then applyPreviewLights(preview) end
                                if mode=='prop' then remember(recentProps,propModel,10) elseif mode=='customped' then remember(recentPeds,pedModel,10) end
                                savePrefs(); SendNUIMessage({action='history',recentProps=recentProps,recentPeds=recentPeds,copied=copied})
                                if mode=='prop' then SendNUIMessage({action='loaded',message='Prop loaded: '..propModel}) end
                            end
                        elseif GetGameTimer()-requestedAt>15000 then clearPreview(); mode='orb'; SendNUIMessage({action='error',message='Model '..propModel..' failed to stream within 15 seconds. Check the model name and ensure its resource is started.'}); publish() end
                    end
                    if preview then
                        SetEntityVisible(preview,true,false)
                        if mode=='prop' then
                            SetEntityCoordsNoOffset(preview,point.x,point.y,point.z,false,false,false)
                            SetEntityRotation(preview,propPitch,propRoll,heading,2,true)
                        else
                            positionPed(preview,point,heading)
                            SetEntityRotation(preview,propPitch,propRoll,heading,2,true)
                        end
                    end
                end
                if mode=='orb' then
                if color==8 then DrawMarker(28,point.x,point.y,point.z,0.,0.,0.,0.,0.,0.,orbSize*1.4,orbSize*1.4,orbSize*1.4,255,255,255,255,false,false,2,false,nil,nil,false) end
                DrawMarker(28,point.x,point.y,point.z,0.,0.,0.,0.,0.,0.,orbSize,orbSize,orbSize,c[2],c[3],c[4],opacity,false,false,2,false,nil,nil,false)
                end
                -- Rotation order 2 (ZXY): rotate local arrow axes by roll, pitch, yaw.
                local p,r,a=math.rad(propPitch),math.rad(propRoll),math.rad(heading)
                local cp,sp,cr,sr,ca,sa=math.cos(p),math.sin(p),math.cos(r),math.sin(r),math.cos(a),math.sin(a)
                local forward=vector3(-sa*cp,ca*cp,sp)
                local right=vector3(ca*cr-sa*sp*sr,sa*cr+ca*sp*sr,-cp*sr)
                if gizmo then
                    DrawLine(point.x,point.y,point.z,point.x+.5,point.y,point.z,255,50,50,255)
                    DrawLine(point.x,point.y,point.z,point.x,point.y+.5,point.z,60,255,60,255)
                    DrawLine(point.x,point.y,point.z,point.x,point.y,point.z+.5,50,140,255,255)
                end
                local tip=point+forward*0.35
                local base=tip-forward*0.10
                for i=-1,1 do
                    local offset=right*(i*0.003)
                    local origin=point+offset
                    local t=tip+offset
                    local l=base+right*0.055+offset
                    local rr=base-right*0.055+offset
                    DrawLine(origin.x,origin.y,origin.z,t.x,t.y,t.z,c[2],c[3],c[4],255)
                    DrawLine(t.x,t.y,t.z,l.x,l.y,l.z,c[2],c[3],c[4],255)
                    DrawLine(t.x,t.y,t.z,rr.x,rr.y,rr.z,c[2],c[3],c[4],255)
                end
            end
            if preview and not valid then SetEntityVisible(preview,false,false) end
            if active and GetGameTimer()-lastUI>=100 then lastUI=GetGameTimer(); publish() end
            Wait(0)
        end
    end)
end)
RegisterNUICallback('settings',function(data,cb)
    if active and type(data.previewLights)=='boolean' then
        previewLights=data.previewLights
        if mode=='prop' then applyPreviewLights(preview) end
        publish()
    end
    if active and frozen then
        if data.undo and #undo>0 then redo[#redo+1]=snapshot(); restore(table.remove(undo)); resetGround() end
        if data.redo and #redo>0 then undo[#undo+1]=snapshot(); restore(table.remove(redo)); resetGround() end
        if type(data.manual)=='table' then
            local m=data.manual; local x,y,z,h,p,r=tonumber(m.x),tonumber(m.y),tonumber(m.z),tonumber(m.h),tonumber(m.p),tonumber(m.r)
            if not (x and y and z and h and p and r) or math.abs(x)>20000 or math.abs(y)>20000 or math.abs(z)>20000 or math.abs(h)>36000 or math.abs(p)>36000 or math.abs(r)>36000 then cb({ok=false,error='Invalid coordinates or angles'}); return end
            checkpoint(); rawPoint=vector3(x,y,z); heading=h%360; propPitch=p%360; propRoll=r%360; height=0; offsetX=0; offsetY=0; freeMode=true; surfaceMode=false; resetGround()
        end
        if type(data.opacity)=='number' then opacity=math.floor(math.max(30,math.min(255,data.opacity))); if preview then SetEntityAlpha(preview,opacity,false) end end
        if type(data.gizmo)=='boolean' then gizmo=data.gizmo end
        if type(data.collision)=='boolean' then collision=data.collision; if preview then SetEntityCollision(preview,collision,collision) end end
        if type(data.surfaceMode)=='boolean' then surfaceMode=data.surfaceMode; if surfaceMode then freeMode=true end; resetGround() end
        if type(data.pedModel)=='string' then
            local name=data.pedModel:match('^%s*(.-)%s*$'); if #name>100 or not name:match('^[%w_%-]+$') or not IsModelAPed(joaat(name)) then cb({ok=false,error='Invalid ped model'}); return end
            clearPreview(); pedModel=name; mode='customped'
        end
        if data.resetAdjustments==true then
            checkpoint()
            if rawPoint then rawPoint=vector3(rawPoint.x-offsetX,rawPoint.y-offsetY,rawPoint.z-height) end
            offsetX=0; offsetY=0; height=0.0; heading=0.0; propPitch=0.0; propRoll=0.0
            if snapping() then resetGround() end
        end
        if data.resetRotation==true then checkpoint(); propPitch=0.0; propRoll=0.0 end
        if type(data.rotationStep)=='number' then rotationStep=math.max(0.1,math.min(5.0,data.rotationStep)) end
        if type(data.size)=='number' then orbSize=math.max(0.01,math.min(0.30,data.size)) end
        if type(data.propModel)=='string' then
            local name=data.propModel:match('^%s*(.-)%s*$')
            local hash=joaat(name)
            if #name==0 or #name>100 or not name:match('^[%w_%-]+$') or IsModelAPed(hash) or IsModelAVehicle(hash) then
                cb({ok=false,error='Invalid or unavailable object model.'}); return
            end
            clearPreview(); propModel=name
        end
        if (data.mode=='prop' or data.mode=='orb'  or data.mode=='male' or data.mode=='female' or data.mode=='customped') and mode~=data.mode then
            clearPreview(); mode=data.mode; pending=nil; resetGround()
        end
        if type(data.freeMode)=='boolean' and freeMode~=data.freeMode then
            freeMode=data.freeMode; resetGround()
        end
        if rawPoint then resolvePoint() end
        savePrefs(); publish()
    end
    cb({ok=true})
end)
RegisterNUICallback('copied',function(data,cb)
    if active and frozen and type(data.value)=='string' and #data.value<=1000 then remember(copied,data.value,30); savePrefs(); SendNUIMessage({action='history',recentProps=recentProps,recentPeds=recentPeds,copied=copied}) end
    cb({ok=true})
end)
RegisterNUICallback('typing' ,function(data,cb)
    typing=active and frozen and data.focus==true
    if typing and cameraLook then
        cameraLook=false
        SetNuiFocus(true,true)
    end
    SetNuiFocusKeepInput(active and frozen and not typing)
    cb({ok=true})
end)
RegisterNUICallback('control',function(data,cb)
    if active and frozen then
        if data.key=='e' then toggleFreeze() elseif data.key=='z' then cycle() elseif data.key=='backspace' then close() end
    end
    cb({ok=true})
end)
AddEventHandler('onClientResourceStop',function(name) if name==GetCurrentResourceName() and active then close() end end)
