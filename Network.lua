local addon,A=...
local T=A.t
function A.connect()
  local link=_G.OmniBoxAccountLink
  if A.link or not (link and link.RegisterProvider and link.GetProviders and link.OnDomainChange
      and link.RefreshProvider and link.GetDomain and link.SetProviderShared) then return end
  if link.RegisterProvider({addon=addon,key=A.key,version=1,capture=A.capture,
      validate=function(m) return A.unpack(m)~=nil end}) then
    A.link=link
    link.OnDomainChange(function(k) if k==A.key then A.redraw=true end end)
    link.RefreshProvider(A.key)
  end
end
function A.linkShared()
  if A.link then
    for _,p in ipairs(A.link.GetProviders()) do if p.key==A.key then return p.shared==true end end
  end
  return false
end
function A.setLink(on)
  if not A.link or not A.link.SetProviderShared(A.key,on) then
    A.msg(T("AccountLink mit Provider-API fehlt.","AccountLink provider API unavailable."))
    return
  end
  A.link.RefreshProvider(A.key)
  A.msg("AccountLink  "..(A.linkShared() and "ON" or "OFF"))
end

-- Opt-in guild distribution. Fragment state is short lived and never persisted.
local prefix="OBRSC1"
local boxes,limits={},{}
local due,job,lastSent,lastAsk,active,registered,dirty
local function guild()
  local name=GetGuildInfo and GetGuildInfo("player")
  if name and name~="" then return GetRealmName().."/"..name end
end
function A.guildEnabled()
  return A.db.guildKey~=nil and A.db.guildKey==guild()
end
local function locked()
  return (C_ChatInfo and C_ChatInfo.InChatMessagingLockdown and C_ChatInfo.InChatMessagingLockdown())
      or (InCombatLockdown and InCombatLockdown())
end
local function success(ok,r)
  return ok and not (issecretvalue and issecretvalue(r)) and (r==nil or r==true or r==0)
end
local function register()
  if not registered and C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix then
    registered=success(pcall(C_ChatInfo.RegisterAddonMessagePrefix,prefix))
  end
  return registered
end
local function send(msg)
  if not (active and A.guildEnabled() and not locked() and register()) then return false end
  if success(pcall(C_ChatInfo.SendAddonMessage,prefix,msg,"GUILD")) then
    A.bump("packetsOut")
    return true
  end
  A.bump("sendFailed")
  return false
end
local function schedule(delay)
  if #A.data.log==0 then return end
  local t=math.max(GetTime()+delay,(lastSent or -60)+60)
  due=math.min(t,due or t)
end
function A.networkCheck()
  local key=A.guildEnabled() and A.db.guildKey or nil
  if active==key then return end
  job,due,dirty=nil,nil,nil
  boxes,limits={},{}
  active=key
  if active then
    if A.data.guildKey~=active then A.data.guildKey=active; A.data.guild={} end
    register()
    schedule(math.random(15,100))
  end
  A.redraw=true
end
function A.setGuild(on)
  local key=guild()
  if on and not key then return A.msg(T("Keine Gilde erkannt.","No guild detected.")) end
  if on and not register() then return A.msg(T("Kein Addon-Kanal verfügbar.","Add-on channel unavailable.")) end
  if on and A.data.guildKey~=key then
    A.data.guildKey=key
    A.data.guild={}
  end
  A.db.guildKey=on and key or nil
  A.networkCheck()
  A.msg(T("Gilde  ","Guild  ")..(on and "ON" or "OFF"))
end
function A.changed()
  if A.guildEnabled() then schedule(12); dirty=true end
  if A.link then A.link.RefreshProvider(A.key) end
end
function A.request()
  if not A.guildEnabled() then return A.msg("/orsc guild on") end
  if lastAsk and GetTime()-lastAsk<180 then return A.msg(T("Abfrage nur alle 3 Minuten.","Request once every 3 minutes.")) end
  if send("Q") then
    lastAsk=GetTime()
    schedule(2)
    A.msg(T("Anfrage gesendet. Antworten kommen zeitversetzt.","Requested. Replies are staggered."))
  else A.msg(T("Kanal gerade gesperrt.","Channel unavailable.")) end
end
function A.receive(pre,msg,channel,sender)
  if not active then return end
  if issecretvalue and (issecretvalue(pre) or issecretvalue(msg) or issecretvalue(channel) or issecretvalue(sender)) then return end
  if channel~="GUILD" or pre~=prefix or type(sender)~="string" or type(msg)~="string" or #msg>225 then return end
  if locked() or not A.guildEnabled() then return end
  local now=GetTime()
  if msg=="Q" then
    if not job and not due and (not lastSent or now-lastSent>=180) then schedule(math.random(3,95)) end
    return
  end
  local tag,i,n,s=msg:match("^D(%x%x%x%x%x%x%x%x)/(%d%d?)/(%d%d?)/([%w%.,:=]+)$")
  i,n=tonumber(i),tonumber(n)
  if not tag or i<1 or i>n or n>67 or #s>180 or (i<n and #s~=180) then return end
  if limits[sender] and limits[sender]>now then return end
  local b=boxes[sender]
  if b and b.expires<=now then b=nil; boxes[sender]=nil end
  if not b then
    if A.count(boxes)>=64 then return end
    b={tag=tag,n=n,got=0,data={},expires=now+50}
    boxes[sender]=b
  end
  if b.tag~=tag or b.n~=n or b.data[i] then return end
  b.data[i]=s
  b.got=b.got+1
  A.bump("packetsIn")
  if b.got==n then
    boxes[sender]=nil
    limits[sender]=now+30
    local p=A.decode(table.concat(b.data))
    local result=A.install(A.data.guild,p,1500)
    A.bump("guild_"..result)
  end
end
function A.tick()
  if not active then return end
  local now=GetTime()
  for k,b in pairs(boxes) do if b.expires<=now then boxes[k]=nil; A.bump("expired") end end
  for k,t in pairs(limits) do if t<=now then limits[k]=nil end end
  if not A.guildEnabled() then A.networkCheck(); return end
  if locked() then return end
  if job and now>job.untilTime then job=nil; schedule(65) end
  if due and now>=due and not job then
    local raw=A.encode(A.capture())
    due=nil
    if not raw then return end
    job={data=raw,i=1,n=math.ceil(#raw/180),tag=("%04x%04x"):format(math.random(0,65535),math.random(0,65535)),untilTime=now+40}
    dirty=false
  end
  if not job or (job.next and now<job.next) then return end
  local i=job.i
  if not send(("D%s/%d/%d/%s"):format(job.tag,i,job.n,job.data:sub((i-1)*180+1,i*180))) then
    job=nil; schedule(90); return
  end
  job.next=now+.26
  job.i=i+1
  if job.i>job.n then
    lastSent=now
    A.bump("snapshotsOut")
    job,due=nil,nil
    if dirty then schedule(60) end
  end
end
