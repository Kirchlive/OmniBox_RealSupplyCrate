-- Run from the addon directory with Lua 5.1. Pass a path to AccountLink as arg[1] for integration.
local name="OmniBox_RealSupplyCrate"
local linkPath=arg and arg[1]
local tests,assertions=0,0
local function eq(x,y)
  assertions=assertions+1
  assert(x==y,"expected "..tostring(y)..", got "..tostring(x))
end
local function test(title,f)
  f()
  tests=tests+1
  print(("OK %02d  "):format(tests)..title)
end
local function frame(env,obj,parent)
  local f={kind=obj,scripts={},children={},shown=true,text=""}
  if parent then parent.children[#parent.children+1]=f end
  function f:SetScript(k,v) self.scripts[k]=v end
  function f:fire(k,...) if self.scripts[k] then self.scripts[k](self,...) end end
  function f:CreateTexture() return frame(env,"Texture",self) end
  function f:CreateFontString() return frame(env,"Font",self) end
  function f:SetText(s) self.text=tostring(s) end
  function f:GetText() return self.text end
  function f:GetFont() return "font",12 end
  function f:SetSize(w,h) self.width=w;self.height=h end
  function f:GetHeight() return self.height or 100 end
  function f:IsShown() return self.shown end
  function f:IsVisible() return self.shown end
  function f:Hide() self.shown=false end
  function f:Show() self.shown=true end
  function f:SetShown(b) self.shown=b end
  function f:button(text)
    for _,c in ipairs(self.children) do
      if c.txt and c.txt.text==text then c:fire("OnClick"); return end
    end
    error("no button "..text)
  end
  return setmetatable(f,{__index=function(_,k)
    if k:match("^Set") or k:match("^Enable") or k:match("^Register") or k:match("^Clear")
      or k=="HighlightText" then return function() end end
  end})
end
local function client(db,opt)
  opt=opt or {}
  local e={OmniBoxRealSupplyCrateDB=db,SlashCmdList={},UISpecialFrames={},NUM_BAG_SLOTS=4,
    now=1800000000,clock=1,queue={},sent={},bag={},loot={},lines={},guild="Guild",char=opt.char or "Tester",
    Enum={LootSlotType={Item=1}},C_Item={},C_Container={},C_ChatInfo={},C_Timer={},ItemLocation={}}
  e._G=e
  setmetatable(e,{__index=_G})
  e.UIParent=frame(e,"UIParent")
  e.CreateFrame=function(obj,id,p)
    local f=frame(e,obj,p)
    if id then e[id]=f end
    if not p then e.event=f end
    return f
  end
  e.print=function(s) e.lines[#e.lines+1]=s end
  e.GetTime=function() return e.clock end
  e.GetServerTime=function() return e.now end
  e.GetBuildInfo=function() return "1.60.1",123,"date",16001 end
  e.GetLocale=function() return opt.lang or "deDE" end
  e.GetRealmName=function() return "Realm" end
  e.GetGuildInfo=function() return e.guild end
  e.UnitGUID=function() return "Player-1-"..(e.char=="Tester" and "aaaa" or "bbbb") end
  e.UnitName=function() return e.char end
  e.InCombatLockdown=function() return e.combat end
  e.hooksecurefunc=function(_,key,fn) e.use=fn end
  e.date=os.date
  e.C_Timer.After=function(s,fn) e.queue[#e.queue+1]={at=e.clock+s,fn=fn} end
  e.C_Container.GetContainerNumSlots=function(b) return b==0 and 5 or 0 end
  e.C_Container.GetContainerItemInfo=function(b,s) return e.bag[s] end
  e.ItemLocation.CreateFromBagAndSlot=function(_,b,s) return s end
  e.C_Item.GetItemGUID=function(s) return e.bag[s].guid end
  e.C_Item.GetItemInfo=function(id) return nil end
  e.GetNumLootItems=function() return #e.loot end
  e.GetLootSlotLink=function(i) return e.loot[i][1] and ("|Hitem:"..e.loot[i][1]..":|h") end
  e.GetLootSlotType=function(i) return 1 end
  e.GetLootSlotInfo=function(i) return 123,"item",e.loot[i][2] end
  e.GetLootSourceInfo=function(i) return e.loot[i][3],e.loot[i][2] end
  e.C_ChatInfo.RegisterAddonMessagePrefix=function() return 0 end
  e.C_ChatInfo.SendAddonMessage=function(p,m,c) e.sent[#e.sent+1]={p,m,c};return 0 end
  if opt.link then
    local a={}
    e.OmniBoxAccountLinkDB={schema=1,id=opt.link}
    for _,k in ipairs({"Core","Wire","Domains"}) do
      setfenv(assert(loadfile(linkPath.."/"..k..".lua")),e)("OmniBox_AccountLink",a)
    end
    a.resetNet=function() end
    a.init();a.domainInit()
    for k,v in pairs(a.domainAPI) do a.API[k]=v end
    e.al=a
  end
  local a={}
  for line in io.lines(name..".toc") do
    local path=line:match("^([%w_]+%.lua)")
    if path then setfenv(assert(loadfile(path)),e)(name,a) end
  end
  function e:emit(ev,...)
    self.event:fire("OnEvent",ev,...)
    if a.error then error(self.lines[#self.lines]) end
  end
  function e:wait(dt)
    self.clock=self.clock+dt
    local pending=self.queue; self.queue={}
    for _,x in ipairs(pending) do
      if x.at<=self.clock then x.fn() else self.queue[#self.queue+1]=x end
    end
    self.event:fire("OnUpdate",dt)
    if a.error then error(self.lines[#self.lines]) end
  end
  function e:crate(id,count)
    self.bag[1]={guid="Item-1",itemID=id or 293714,stackCount=count or 1}
    self:emit("BAG_UPDATE_DELAYED")
  end
  function e:consume()
    local x=self.bag[1]
    if x.stackCount>1 then x.stackCount=x.stackCount-1 else self.bag[1]=nil end
    self:emit("BAG_UPDATE_DELAYED")
  end
  function e:open(list,from)
    self.use(0,1);self.loot=list
    self:emit("LOOT_READY");self:emit("LOOT_READY")
    self:emit("LOOT_OPENED",false,from)
  end
  e:emit("ADDON_LOADED",name)
  e:emit("PLAYER_LOGIN")
  e.api=e.OmniBoxRealSupplyCrate
  return e,a
end
local loot={{20520,2,"Item-1"},{20520,3,"Item-1"},{420001,7,"Item-1"}}
test("zero state, reference never seeds samples, no outbound messages",function()
  local e,a=client()
  eq(a.summary(5).n,0);eq(a.count(a.pool),26);eq(e.api.Check(),true)
  e:wait(140);eq(#e.sent,0)
end)
test("duplicate events and slots, unknown item, consume before close",function()
  local e,a=client()
  e:crate(); e:open(loot); e:consume();e:emit("LOOT_CLOSED");e:emit("LOOT_CLOSED")
  local s=a.summary(1)
  eq(s.n,1);eq(s.items[20520].q,5);eq(s.items[20520].h,1);eq(s.items[420001].q,7)
  eq(s.qty,12);eq(a.summary(1,272151).n,0);eq(a.summary(1,293714).n,1)
  s.items[20520].q=1;eq(a.summary(2).items[20520].q,5)
  eq(e.api.Check(),true)
end)
test("partial loot across reload, continue with subset",function()
  local e,a=client()
  e:crate();e:open(loot);e:emit("LOOT_CLOSED");e:wait(3)
  eq(a.summary(1).n,0)
  e,a=client(a.db)
  e:crate();e:open({loot[3]});e:emit("LOOT_CLOSED");e:consume()
  eq(a.summary(1).qty,12);eq(a.count(a.db.partial),0)
end)
test("cancel and immediate reopen, delayed bag update",function()
  local e,a=client()
  e:crate();e:open(loot);e:emit("LOOT_CLOSED")
  e:open(loot);e:consume();e:emit("LOOT_CLOSED")
  eq(#a.data.log,1)
end)
test("stack of two, rate vs quantity, currency, optional prices",function()
  local e,a=client()
  e:crate(272151,2);e:open(loot);e:emit("LOOT_CLOSED");e:consume()
  e:open({{20520,1,"Item-1"}});e:consume();e:emit("LOOT_CLOSED")
  e.C_CurrencyInfo={GetCurrencyInfo=function(id) eq(id,3469);return {quantity=34,maxQuantity=165} end}
  e.Auctionator={API={v1={GetAuctionPriceByItemID=function(_,id) if id==20520 then return 123 end end}}}
  local s=a.summary(1)
  eq(s.n,2);eq(s.items[20520].q,6);eq(s.items[420001].h,1);eq(s.items[20520].lo,1)
  eq(s.items[20520].hi,5);eq(s.priced,6);eq(s.copper,738);eq(a.currency(),34)
  assert(a.csv(1):find("50.000000",1,true))
end)
test("ignore unrelated NPC, mixed item sources and incomplete links",function()
  for _,drops in ipairs({{{13755,7,"Creature-5"}},{loot[1],{20520,2,"Item-9"}},{{nil,2,"Item-1"}}}) do
    local e,a=client()
    e:crate();e:open(drops,true);e:consume();e:emit("LOOT_CLOSED")
    eq(#a.data.log,0)
  end
end)
test("no GUID requires bag hook AND fromItem, plus consumption",function()
  for _,from in ipairs({false,true}) do
    local e,a=client()
    e:crate();e:open({{20520,3}},from);e:consume();e:emit("LOOT_CLOSED")
    eq(#a.data.log,from and 1 or 0)
  end
end)
test("consumption before ready, empty opened event",function()
  local e,a=client()
  e:crate();e:consume();e.loot=loot;e:emit("LOOT_READY")
  e.loot={};e:emit("LOOT_OPENED");e:emit("LOOT_CLOSED")
  eq(#a.data.log,1)
end)
test("moving a crate and stale use do not count",function()
  local e,a=client()
  e:crate();e:open(loot);e.bag[2],e.bag[1]=e.bag[1],nil;e:emit("LOOT_CLOSED");e:wait(4)
  e.use(0,2);e:wait(6);e.loot={{20520,2}};e:emit("LOOT_OPENED",true,true);e:emit("LOOT_CLOSED")
  eq(#a.data.log,0)
end)
test("switch character and restart session",function()
  local e,a=client()
  a.record(272151,{[12811]=2},"guid")
  e,a=client(a.db,{char="Other"})
  eq(a.summary(1).n,1);eq(a.summary(2).n,0);eq(a.summary(3).n,0)
  a.record(293714,{[12811]=3},"guid")
  eq(a.summary(2).n,1);eq(a.summary(1).qty,5)
  assert(not e.api.Diagnostics():find("Other"))
end)
test("reject malformed fields, duplicate items, impossible totals and wrong era",function()
  local e,a=client()
  local key="S"..a.db.source
  local m={E=a.era,A=2,B=0,[key]=1,["A.20520.2.3.1"]=2}
  assert(a.unpack(m))
  m["A.20520.1.1.1"]=1;eq(a.unpack(m),nil);m["A.20520.1.1.1"]=nil
  m["A.20520.2.3.1"]=5;eq(a.unpack(m),nil);m["A.20520.2.3.1"]=2
  m.E=1;eq(a.unpack(m),nil)
  eq(a.decode(string.rep("x",13000)),nil);eq(a.decode("OR1:bad:0"),nil)
end)
test("OR1 round trip, stale and conflicting snapshots, no relay",function()
  local _,a=client()
  local _,b=client()
  a.record(272151,{[12811]=2},"guid")
  local v=a.encode(a.capture())
  eq(b.import(v),"added");eq(b.import(v),"same");eq(a.import(v),"self")
  eq(b.summary(5).n,1);eq(b.summary(1).n,0);eq(b.capture().A,0)
  local invalid=a.map(a.own,a.db.source)
  invalid["A.12811.1.2.2"]=nil;invalid["A.12811.1.3.3"]=3
  eq(b.import(a.encode(invalid)),"conflict")
  a.record(293714,{[12811]=1},"guid")
  eq(b.import(a.encode(a.capture())),"added");eq(b.import(v),"old")
  eq(b.summary(5).n,2);eq(b.summary(5).sources,1);eq(b.summary(5).qty,3)
  eq(b.import(v.."1"),"invalid")
end)
test("multi-packet guild delivery, late packets, opt-out and no echo",function()
  local e,a=client()
  local r,b=client()
  local items={}
  for i=1,42 do items[10000+i]=i end
  a.record(272151,items,"guid")
  e:wait(131);eq(#e.sent,0)
  a.setGuild(true); b.setGuild(true)
  e.combat=true;e:wait(110);eq(#e.sent,0);e.combat=false
  for i=1,12 do e:wait(.4) end
  assert(#e.sent>1)
  local function deliver(packet,who)
    eq(packet[3],"GUILD");assert(#packet[2]<=225)
    assert(not packet[2]:find("Tester"));assert(not packet[2]:find("Player"))
    r:emit("CHAT_MSG_ADDON",packet[1],packet[2],packet[3],who)
  end
  deliver(e.sent[1],"Timeout");r:wait(55);eq(b.counters.expired,1)
  for i=#e.sent,2,-1 do deliver(e.sent[i],"Peer");deliver(e.sent[i],"Peer") end
  eq(b.summary(5).n,0)
  deliver(e.sent[1],"Peer")
  eq(b.summary(5).n,1);eq(b.summary(5).qty,903)
  eq(b.import(a.encode(a.capture())),"added");eq(b.summary(5).n,1)
  b.data.imports={};r:wait(300);eq(#r.sent,0)
  r.guild="Another";r:emit("PLAYER_GUILD_UPDATE");eq(b.summary(5).n,0)
  r.guild="Guild";r:emit("PLAYER_GUILD_UPDATE");eq(b.summary(5).n,1)
  b.setGuild(false);eq(b.summary(5).n,0)
  b.record(293714,{[12555]=2},"guid");r:wait(200);eq(#r.sent,0)
end)
test("ignore contradictory copies across channels",function()
  local _,a=client()
  local _,b=client()
  b.setGuild(true)
  a.record(293714,{[12363]=1},"guid");b.import(a.encode(a.capture()))
  a.own.B.items[12363]={q=2,h=1,lo=2,hi=2}
  b.install(b.data.guild,a.unpack(a.capture()),1500)
  local s=b.summary(5)
  eq(s.n,0);eq(s.conflicts,1)
end)
test("transport capacity fails closed, local data unaffected",function()
  local e,a=client()
  for i=1,10 do
    local items={}
    for j=1,60 do items[i*100+j]=1 end
    a.record(293714,items,"bag")
  end
  eq(e.api.Check(),false);eq(a.capture(),nil)
  eq(a.summary(1).n,10);eq(a.summary(1).qty,600)
end)
test("UI in DE and EN, scroll, filter, scopes, details, copy and import",function()
  for _,lang in ipairs({"deDE","enUS"}) do
    local e,a=client(nil,{lang=lang})
    local T=a.t
    a.command("");local f=e.OmniBoxRealSupplyCratePanel
    eq(f.stats.n,0);eq(f.rows[1]:IsShown(),false)
    f.tabs[3]:fire("OnClick");e:wait(.2)
    eq(f.bar.limit,18);f.bar:move(9);eq(f.offset,9)
    f.search:SetText("20520");f.search:fire("OnTextChanged");e:wait(.2);eq(f.rows[1].entry.id,20520)
    f.rows[1]:fire("OnClick");eq(e.OmniBoxRealSupplyCrateCopy:IsShown(),true)
    a.record(293714,{[20520]=4},"guid")
    f.tabs[2]:fire("OnClick");e:wait(.2);f.rows[1]:fire("OnClick")
    f.tabs[4]:fire("OnClick");e:wait(.2);eq(f.rows[8]:IsShown(),true)
    f.rows[6]:fire("OnClick");eq(a.db.chat,false)
    f:button("Bridge");assert(e.OmniBoxRealSupplyCrateCopy.text.text:find("check=OK"))
    a.command("export");assert(e.OmniBoxRealSupplyCrateCopy.text.text:match("^OR1:"))
    a.command("import");e.OmniBoxRealSupplyCrateCopy.action:fire("OnClick")
    a.command("stats");f.group:fire("OnClick");e:wait(.3);eq(f.scope,2)
    f.kindBtn:fire("OnClick");e:wait(.3);eq(f.stats.n,0)
    eq(a.error,nil)
  end
end)
if linkPath then
  test("real AccountLink Domains.lua, bilateral consent, update, retraction, dedup",function()
    local x,a=client(nil,{link="aaaaaaaaaaaa"})
    local y,b=client(nil,{link="bbbbbbbbbbbb"})
    assert(a.link and b.link)
    a.record(272151,{[12811]=1},"guid")
    eq(#x.al.domainList(),0)
    a.setLink(true);local r=x.al.domainList()[1]
    eq(r.key,a.key)
    local function transfer()
      local d=x.al.domainList()[1]
      return y.al.domainReceive(x.al.db.id,d.key,d.rev,d.body)
    end
    eq(transfer(),false);b.setLink(true);eq(transfer(),true)
    eq(b.summary(4).n,1);eq(b.summary(1).n,0)
    b.import(a.encode(a.capture()));eq(b.summary(5).n,1)
    a.record(293714,{[20520]=3},"guid");eq(transfer(),true)
    eq(b.summary(4).n,2);eq(b.summary(5).n,2);eq(b.capture().B,0)
    a.setLink(false);eq(transfer(),true)
    eq(b.summary(4).n,0);eq(b.summary(5).n,1)
    b.setLink(false);eq(b.linkShared(),false)
  end)
end
test("1000 simulated openings and 1000 distinct sources",function()
  local e,a=client()
  a.db.chat=false
  local _,b=client()
  local sum=0
  for i=1,1000 do
    local q=(i%21)+1
    a.record(i%2==0 and 293714 or 272151,{[20520]=q},"guid")
    sum=sum+q
    if i%10==0 then eq(b.import(a.encode(a.capture())),"added") end
  end
  eq(b.summary(5).qty,sum);eq(b.summary(5).n,1000);eq(e.api.Check(),true)
  b.data.imports={}
  for i=1,1000 do
    local id=("%024x"):format(i)
    eq(b.import(a.encode(a.map(a.own,id))),"added")
  end
  eq(b.summary(5).n,1000000);eq(b.summary(5).sources,1000)
end)
test("trace has elapsed times and counts, never identity or GUIDs",function()
  local e,a=client()
  a.command("trace on")
  e:crate();e:open(loot);e:consume();e:emit("LOOT_CLOSED")
  local d=e.api.Diagnostics()
  assert(d:find("confirmed 293714") and d:find("ready 3"))
  for _,hidden in ipairs({"Tester","Player-1","Item-1",a.db.source,"Realm","Guild"}) do
    eq(d:find(hidden,1,true),nil)
  end
  for i=1,50 do a.step("x",i) end
  eq(#a.trace,32)
  a.command("trace off");eq(#a.trace,0)
end)
test("no ghost duplicate after close, no new bag decrement",function()
  local e,a=client()
  e:crate();e:open(loot);e:consume();e:emit("LOOT_CLOSED")
  e:emit("LOOT_READY");e:emit("LOOT_OPENED",false,true);e:emit("LOOT_CLOSED")
  eq(#a.data.log,1)
end)
test("late item link resolved at opened and mixed unknown item type",function()
  local e,a=client()
  e:crate();e.loot={{nil,3,"Item-1"}};e:emit("LOOT_READY")
  e.loot={{13755,3,"Item-1"}};e:emit("LOOT_OPENED");e:consume();e:emit("LOOT_CLOSED")
  eq(a.summary(1).items[13755].q,3)
end)
test("guild fragments cannot continue after consent is withdrawn",function()
  local e,a=client()
  local items={}
  for i=101,153 do items[i]=1 end
  a.record(293714,items,"guid")
  a.setGuild(true);e:wait(105);eq(#e.sent,1)
  a.setGuild(false);e:wait(5);eq(#e.sent,1)
  a.request();eq(#e.sent,1)
end)
print("PASS",tests,"scenarios",assertions,"comparisons")
