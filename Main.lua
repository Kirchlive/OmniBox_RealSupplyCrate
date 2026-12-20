local addon,A=...
local T=A.t
local API={version=A.version}
_G.OmniBoxRealSupplyCrate=API
function API.GetStats(scope,crate)
  scope=scope or 1
  if not A.ready or not A.pos(scope,5) or (crate and not A.types[crate]) then return end
  return A.summary(scope,crate)
end
function API.Check()
  if not A.ready then return false,"login" end
  local m=A.capture()
  if not m then return false,"snapshot size" end
  local raw=A.encode(m)
  local p=A.decode(raw)
  if not p or #A.data.log~=p.A.n+p.B.n then return false,"ledger" end
  if A.encode(A.map(p,p.source))~=raw then return false,"roundtrip" end
  local lo,hi=A.wilson(1,2)
  if lo<.09 or hi>.91 or lo>.1 or hi<.9 then return false,"interval" end
  return true,"OK"
end
function API.Diagnostics()
  if not A.ready then return "ORSC offline" end
  local _,build,_,toc=GetBuildInfo()
  local currency,cap=A.currency()
  local ok,reason=API.Check()
  local shared=A.summary(5)
  local parts={"OmniBox RealSupplyCrate "..A.version,
    "toc="..tostring(toc).." build="..tostring(build).." locale="..GetLocale().." era="..A.era,
    "check="..tostring(reason).." lastError="..tostring(A.error or "-"),
    "tracker="..A.pending().." bag="..(A.bagCount or 0).." partial="..A.count(A.db.partial or {}),
    "272151="..A.own.A.n.." 293714="..A.own.B.n.." session="..(A.session.A.n+A.session.B.n),
    "3469="..tostring(currency).." cap="..tostring(cap),
    "link="..tostring(A.link~=nil).." shared="..tostring(A.linkShared()).." guild="..tostring(A.guildEnabled()),
    "community="..shared.n.." sources="..shared.sources.." conflicts="..shared.conflicts,
    "auctionator="..tostring(Auctionator~=nil).." priced="..shared.priced.."/"..shared.qty}
  for _,k in ipairs(A.sorted(A.counters)) do parts[#parts+1]=k.."="..A.counters[k] end
  if A.traceStart then parts[#parts+1]="trace (s)" end
  for _,line in ipairs(A.trace) do parts[#parts+1]=line end
  return table.concat(parts,"\n")
end
function A.command(s)
  if not A.ready then return A.msg(T("Noch nicht geladen.","Not ready.")) end
  s=(s or ""):lower():match("^%s*(.-)%s*$")
  if s=="" then A.toggle()
  elseif s=="pool" then A.show(3)
  elseif s=="share" then A.show(4)
  elseif s=="stats" then A.show(1)
  elseif s=="link on" or s=="link off" then A.setLink(s=="link on")
  elseif s=="guild on" or s=="guild off" then A.setGuild(s=="guild on")
  elseif s=="sync" then A.request()
  elseif s=="export" then
    local raw=A.encode(A.capture())
    if not raw or #A.data.log==0 then return A.msg(T("Keine exportierbaren Funde.","No exportable data.")) end
    A.dialog(T("Eigene Summen · beide IDs","Own totals · both IDs"),raw)
  elseif s=="csv" then A.dialog("CSV   ·   Account",A.csv(1))
  elseif s=="import" then A.dialog("Community   ·   Import","",true)
  elseif s=="trace on" or s=="trace off" then
    A.traceStart=s=="trace on" and GetTime() or nil
    A.trace={}
    A.msg("Trace  "..(A.traceStart and "ON" or "OFF"))
  elseif s=="bridge" then A.dialog("Bridge",API.Diagnostics())
  elseif s=="test" then local ok,result=API.Check(); A.msg((ok and "|cff85d49b" or "|cffff937c")..result.."|r")
  elseif s=="clear guild confirm" then A.data.guild={}; A.msg(T("Gildenkopien geleert.","Guild copies cleared."))
  elseif s=="clear imports confirm" then A.data.imports={}; A.msg(T("Importe geleert.","Imports cleared."))
  else A.msg("/orsc   stats · pool · share · link on/off · guild on/off · sync · export · import · csv · test · trace on/off · bridge") end
  A.redraw=true
end
_G.OmniBoxRealSupplyCrate_Toggle=function() A.safe("UI",A.command,"") end
SLASH_OMNIBOXREALSUPPLYCRATE1="/orsc"
SLASH_OMNIBOXREALSUPPLYCRATE2="/realcrate"
SlashCmdList.OMNIBOXREALSUPPLYCRATE=function(s) A.safe("command",A.command,s) end
local f=CreateFrame("Frame")
local function event(_,ev,...)
  local one,two=...
  if ev=="ADDON_LOADED" then
    if one==addon then A.init() end
    if A.db and (one==addon or one=="OmniBox_AccountLink") then A.safe("AccountLink",A.connect) end
  elseif ev=="PLAYER_LOGIN" and A.db then
    A.login()
    A.safe("AccountLink",A.connect)
    A.safe("tracker",A.tracker)
    A.networkCheck()
  elseif not A.ready then return
  elseif ev=="LOOT_READY" or ev=="LOOT_OPENED" then
    A.loot(ev=="LOOT_OPENED",ev=="LOOT_OPENED" and (two==true or two==1))
  elseif ev=="LOOT_CLOSED" then A.close()
  elseif ev=="PLAYER_ENTERING_WORLD" or ev=="BAG_UPDATE_DELAYED" then
    local before=A.bagCount
    A.scan()
    if before~=A.bagCount then A.redraw=true end
    if ev=="PLAYER_ENTERING_WORLD" then A.networkCheck() end
  elseif ev=="PLAYER_GUILD_UPDATE" then A.networkCheck()
  elseif ev=="CHAT_MSG_ADDON" then A.receive(...)
  elseif ev=="CURRENCY_DISPLAY_UPDATE" then A.redraw=true
  elseif ev=="GET_ITEM_INFO_RECEIVED" and A.requested[one] then A.requested[one]=nil; A.redraw=true end
end
for _,ev in ipairs({"ADDON_LOADED","PLAYER_LOGIN","PLAYER_ENTERING_WORLD","BAG_UPDATE_DELAYED",
    "PLAYER_GUILD_UPDATE","LOOT_READY","LOOT_OPENED","LOOT_CLOSED","CHAT_MSG_ADDON",
    "CURRENCY_DISPLAY_UPDATE","GET_ITEM_INFO_RECEIVED"}) do
  f:RegisterEvent(ev)
end
f:SetScript("OnEvent",function(self,ev,...) A.safe(ev,event,self,ev,...) end)
local acc=0
f:SetScript("OnUpdate",function(_,dt)
  if not A.ready then return end
  acc=acc+dt
  if acc<.12 then return end
  acc=0
  if A.redraw then A.safe("draw",A.draw) end
  if A.db.guildKey then A.safe("network",A.tick) end
end)
