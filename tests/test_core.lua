local B=dofile("lua/imperial_discord_bridge/core.lua")
local url="https://discord.com/api/webhooks/123/fake_fixture"
assert(B.validURL(url))
for _,bad in ipairs({"http://discord.com/api/webhooks/123/x","https://discord.com.evil.test/api/webhooks/123/x","https://discord.com/api/webhooks/123/x?test=1","https://discord.com/api/webhooks/123/x/extra"}) do assert(not B.validURL(bad)) end
local now=0
local calls={}
local b=B.new({url=url,clock=function() return now end,transport=function(u,m,done)
    assert(u==url)
    calls[#calls+1]={m=m,done=done}
end})
assert(not b:enqueue("") and not b:enqueue(string.rep("a",1501)))
assert(b:enqueue("fixture"))
b:tick()
b:tick()
assert(#calls==1 and b:snapshot().inFlight)
calls[1].done(429)
now=59; b:tick(); assert(#calls==1)
now=60; b:tick(); assert(#calls==2)
calls[2].done(204)
assert(b:snapshot().sent==1 and b:snapshot().queued==0)
calls[1].done(204)
assert(b:snapshot().sent==1)
assert(b:enqueue("timeout"))
now=62; b:tick()
now=82; b:tick()
assert(b:snapshot().dropped==1 and b:snapshot().queued==0)
calls[3].done(204)
assert(b:snapshot().sent==1)
for i=1,50 do assert(b:enqueue("queued")) end
assert(not b:enqueue("overflow"))
assert(b:snapshot().queued==50)
print("Webhook queue tests passed (mock transport)")
