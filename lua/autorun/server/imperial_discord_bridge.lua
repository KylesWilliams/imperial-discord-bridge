-- Server only. The URL is read from local server data, never sent to clients.
ImperialDiscordBridge=include("imperial_discord_bridge/core.lua")
local B=ImperialDiscordBridge
local bridge
local enabled=CreateConVar("imperial_discord_bridge_enabled","0",0,"Opt in to explicit Discord webhook messages",0,1)
local function transport(url,message,done)
    local body=util.TableToJSON({content=message,allowed_mentions={parse={},users={},roles={},replied_user=false}})
    HTTP({
        url=url,method="POST",type="application/json",body=body,timeout=15,
        success=function(code) done(code) end,
        failed=function() done(nil) end
    })
end
local function reload()
    bridge=nil
    if not enabled:GetBool() then return end
    local url=string.Trim(file.Read("imperial_discord_bridge/webhook.txt","DATA") or "")
    if not B.validURL(url) then
        print("[Imperial Discord Bridge] Disabled: missing or invalid webhook configuration.")
        return
    end
    bridge=B.new({url=url,clock=SysTime,transport=transport})
    print("[Imperial Discord Bridge] Enabled for explicit server-side messages.")
end
function B.Publish(message)
    if not bridge or not enabled:GetBool() then return false,"bridge disabled" end
    return bridge:enqueue(message)
end
function B.Status()
    if not bridge then return {enabled=false} end
    local result=bridge:snapshot()
    result.enabled=enabled:GetBool()
    return result
end
timer.Create("ImperialDiscordBridge.Queue",1,0,function()
    if bridge and enabled:GetBool() then bridge:tick() end
end)
cvars.AddChangeCallback("imperial_discord_bridge_enabled",reload,"ImperialDiscordBridge.Enabled")
concommand.Add("imperial_discord_bridge_reload",function(ply)
    if IsValid(ply) then return end
    reload()
end)
concommand.Add("imperial_discord_bridge_status",function(ply)
    if IsValid(ply) then return end
    local s=B.Status()
    print(string.format("[Imperial Discord Bridge] enabled=%s queued=%d sent=%d dropped=%d rejected=%d",
        tostring(s.enabled),s.queued or 0,s.sent or 0,s.dropped or 0,s.rejected or 0))
end)
reload()
