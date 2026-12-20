local _,A=...
local bags,slots,totals,recent={},{},{},{}
local use,window,closing
-- Optional, session-only. Do not retain item links, names, chat or GUIDs.
A.trace={}
function A.step(kind,detail)
  if not A.traceStart then return end
  local list=A.trace
  if #list>=32 then table.remove(list,1) end
  list[#list+1]=("%.2f %s %s"):format(GetTime()-A.traceStart,kind,tostring(detail or "-"))
end
local function slotKey(b,s) return b.."/"..s end
local function slot(b,s)
  local r=C_Container.GetContainerItemInfo(b,s)
  if not (r and A.types[r.itemID]) then return end
  local location=ItemLocation:CreateFromBagAndSlot(b,s)
  local guid=C_Item.GetItemGUID(location)
  if guid then return {id=r.itemID,guid=guid,count=r.stackCount or 1} end
end
local function savePartial(w)
  if not w.items or w.invalid or w.done then return end
  A.db.partial[w.guid]={era=A.era,at=A.now(),count=w.count,crate=w.id,items=w.items}
end
local function settle(w)
  if not w or w.done or w.invalid or not w.items or (not w.direct and not w.fromItem) then return end
  local now=bags[w.guid]
  local count=now and now.count or 0
  if count~=w.count-1 or (totals[w.id] or 0)~=w.total-1 then return end
  A.step("confirmed",w.id)
  w.done=true
  recent[w.guid]=nil
  A.db.partial[w.guid]=nil
  if not A.record(w.id,w.items,w.direct and "guid" or "bag") then A.bump("rejected") end
end
function A.scan()
  local seen,bySlot,counts={},{},{}
  for b=0,NUM_BAG_SLOTS or 4 do
    for s=1,C_Container.GetContainerNumSlots(b) do
      local r=slot(b,s)
      if r then
        seen[r.guid]=r
        bySlot[slotKey(b,s)]=r
        counts[r.id]=(counts[r.id] or 0)+r.count
      end
    end
  end
  local now=GetTime()
  for guid,v in pairs(recent) do if v.expires<now then recent[guid]=nil end end
  for guid,old in pairs(bags) do
    if not seen[guid] or seen[guid].count<old.count then
      recent[guid]={r=old,expires=now+1.5}
    end
  end
  for _,v in pairs(seen) do v.total=counts[v.id] end
  bags,slots,totals=seen,bySlot,counts
  A.bagCount=(counts[272151] or 0)+(counts[293714] or 0)
  A.step("bags",A.bagCount)
  if closing then
    if closing.expires>=now then settle(closing) end
    if closing.done or closing.expires<now then closing=nil end
  end
  if window and window.opened then settle(window) end
end
local function used(b,s)
  use=nil
  if not A.ready or type(b)~="number" or type(s)~="number" or b<0 or b>(NUM_BAG_SLOTS or 4) then return end
  local r=slot(b,s) or slots[slotKey(b,s)]
  if r then
    r.total=r.total or math.max(r.count,totals[r.id] or 0)
    use={r=r,expires=GetTime()+4}
    A.bump("use")
    A.step("use",r.id)
  end
end
local function findSource(guid)
  if use and use.expires>=GetTime() and use.r.guid==guid then return use.r end
  if bags[guid] then return bags[guid] end
  local old=recent[guid]
  if old and old.expires>=GetTime() then return old.r end
end
local function subset(a,b)
  for id,q in pairs(a) do if not b[id] or q>b[id] then return false end end
  return true
end
function A.loot(opened,fromItem)
  if window and window.done then return end
  local n=GetNumLootItems()
  A.step(opened and (fromItem and "opened.item" or "opened") or "ready",n)
  if not n or n==0 then
    if window and opened then
      window.opened=true
      window.fromItem=fromItem or window.fromItem
      settle(window)
    end
    return
  end
  local target,foreign,items,bad=nil,false,{},false
  local itemType=Enum and Enum.LootSlotType and Enum.LootSlotType.Item or 1
  for i=1,n do
    if GetLootSourceInfo then
      local sources={GetLootSourceInfo(i)}
      for j=1,#sources,2 do
        local g=sources[j]
        if g then
          local r=findSource(g)
          if not r or (target and target.guid~=g) then foreign=true else target=r end
        end
      end
    end
    if GetLootSlotType(i)==itemType then
      local _,_,q=GetLootSlotInfo(i)
      local link=GetLootSlotLink(i)
      local id=link and tonumber(link:match("item:(%d+)"))
      if not id or not A.pos(q,99999) then bad=true
      else items[id]=(items[id] or 0)+q end
    end
  end
  local direct=target~=nil
  if not target and use and use.expires>=GetTime() then target=use.r end
  if foreign then
    A.step("other-source")
    if target or window then A.bump("mixed") end
    if window then window.invalid=true end
    use=nil
    return
  end
  if not target and not window then return end
  if not window then
    if closing and closing.guid==target.guid then closing=nil end
    A.step(direct and "guid" or "bag-hook",target.id)
    window={guid=target.guid,id=target.id,count=target.count,total=target.total}
    A.bump(direct and "sourceGUID" or "sourceBag")
  end
  local w=window
  if target and target.guid~=w.guid then w.invalid=true; A.bump("mixed"); return end
  w.direct=w.direct or direct
  w.opened=w.opened or opened
  w.fromItem=w.fromItem or fromItem
  if bad or not next(items) then
    if not w.items then w.incomplete=true; w.missingSlots=math.max(w.missingSlots or 0,n) end
    A.bump("unresolved")
  elseif not w.missingSlots or n>=w.missingSlots then
    local prev=A.db.partial[w.guid]
    if prev and prev.era==A.era and prev.count==w.count and prev.crate==w.id then
      if subset(items,prev.items) then items=prev.items
      elseif not subset(prev.items,items) then w.invalid=true; A.bump("partialConflict") end
    end
    if not w.items or subset(w.items,items) then w.items=items
    elseif not subset(items,w.items) then w.invalid=true; A.bump("lootConflict") end
    w.incomplete=false
  end
  if opened then
    use=nil
    settle(w)
  end
end
function A.close()
  local w=window
  A.step("closed",w and w.id)
  window,use=nil,nil
  if not w or w.done then return end
  if w.invalid or not w.items or (not w.direct and not w.fromItem) then A.bump("skipped"); return end
  A.scan()
  settle(w)
  if not w.done then
    savePartial(w)
    w.expires=GetTime()+2
    closing=w
    C_Timer.After(2.1,function()
      if closing==w then
        closing=nil
        A.bump("unconfirmed")
      end
    end)
  end
end
function A.tracker()
  A.db.partial=A.db.partial or {}
  for guid,x in pairs(A.db.partial) do
    if x.era~=A.era or A.now()-x.at>30*86400 then A.db.partial[guid]=nil end
  end
  hooksecurefunc(C_Container,"UseContainerItem",function(b,s) A.safe("UseContainerItem",used,b,s) end)
  A.scan()
end
function A.pending()
  return window and "loot" or closing and "bag" or "idle"
end
