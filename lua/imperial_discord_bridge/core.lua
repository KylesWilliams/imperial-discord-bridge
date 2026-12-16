-- Transport-independent bounded webhook queue. No automatic player collection.
local B={version="0.1.0"}
function B.validURL(url)
    return type(url)=="string" and #url<=300 and
        url:match("^https://discord%.com/api/webhooks/%d+/[%w_%-]+$")~=nil
end
function B.new(options)
    assert(type(options)=="table" and B.validURL(options.url),"invalid Discord webhook URL")
    assert(type(options.clock)=="function" and type(options.transport)=="function","clock and transport required")
    local queue,active,nextAt={},nil,0
    local stats={accepted=0,sent=0,dropped=0,rejected=0}
    local bridge={}
    local function drop()
        table.remove(queue,1)
        stats.dropped=stats.dropped+1
    end
    function bridge:enqueue(message)
        if type(message)~="string" or #message==0 or #message>1500 or message:find("%z") then
            stats.rejected=stats.rejected+1
            return false,"invalid message"
        end
        if #queue>=50 then stats.rejected=stats.rejected+1; return false,"queue full" end
        queue[#queue+1]={message=message,attempts=0}
        stats.accepted=stats.accepted+1
        return true
    end
    function bridge:tick()
        local now=options.clock()
        if active then
            -- Do not retry a timed-out request: it may have reached Discord.
            if now>=active.deadline then active=nil; drop(); nextAt=now+5 end
            return
        end
        if #queue==0 or now<nextAt then return end
        local item=queue[1]
        item.attempts=item.attempts+1
        local attempt={deadline=now+20}
        active=attempt
        local function finish(status)
            if active~=attempt then return end
            active=nil
            local time=options.clock()
            nextAt=time+2
            if type(status)=="number" and status>=200 and status<300 then
                table.remove(queue,1); stats.sent=stats.sent+1
            elseif status==429 and item.attempts<3 then
                nextAt=time+60
            else
                -- Avoid duplicate delivery on ambiguous transport and 5xx failures.
                drop()
                if status==429 then nextAt=time+60 end
            end
        end
        local ok=pcall(options.transport,options.url,item.message,finish)
        if not ok then finish(nil) end
    end
    function bridge:snapshot()
        return {queued=#queue,inFlight=active~=nil,accepted=stats.accepted,
            sent=stats.sent,dropped=stats.dropped,rejected=stats.rejected}
    end
    return bridge
end
return B
