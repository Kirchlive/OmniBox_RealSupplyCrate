local _, A = ...
local T=A.t
local L={click="UI"}
local U
-- Use the shared neutral surfaces, independent of the selected profession.
local C={
  accent={125/255,207/255,1,1}, text={.92,.95,1,1}, muted={209/255,198/255,171/255,.70},
  panel={15/255,15/255,17/255,.95}, background={7/255,7/255,8/255,.95},
  current={24/255,23/255,25/255,.95}, button={7/255,7/255,8/255,1},
}
local accent="|cff7dcfff"
local function fill(f,r,g,b,a)
  local t=f:CreateTexture(nil,"BACKGROUND")
  t:SetAllPoints(); t:SetColorTexture(r,g,b,a or 1)
  return t
end
local function compact(l,size)
  l.tbNoFloor=true
  U.ExactFont(l,size)
end
local function label(f,x,y,width,font,primary)
  local small=font=="GameFontHighlightSmall"
  local size=small and f.oalInner and not primary and 12 or font=="GameFontNormalLarge" and 17 or 13
  local l=U and U.Label(f,size,small and not primary and C.muted or C.text)
    or f:CreateFontString(nil,"OVERLAY",font or "GameFontHighlight")
  if U then compact(l,size)
  elseif small and l.GetFont then
    local path,_,flags=l:GetFont()
    if path then l:SetFont(path,size,flags) end
    if not primary then l:SetTextColor(unpack(C.muted)) end
  end
  l:SetPoint("TOPLEFT",x,-y); l:SetWidth(width); l:SetJustifyH("LEFT");l:SetWordWrap(false)
  return l
end
local function softHover(b)
  local highlight=b:CreateTexture(nil,"HIGHLIGHT")
  highlight:SetAllPoints()
  highlight:SetColorTexture(.38,.57,.72,.075)
  if highlight.SetBlendMode then highlight:SetBlendMode("BLEND") end
  b.oalHover=highlight
end
local function btn(parent,x,y,w,text,fn)
  if U then
    local b=U.Button(parent,"",w,27,function() A.safe(L.click,fn); A.redraw=true end)
    b.oalInner=true
    b.baseFill,b.activeFill,b.hoverBorder,b.textColor=C.button,C.current,{.18,.28,.34,1},C.text
    b.hoverBorderOnly=true
    compact(b.label,12)
    U.SetActive(b,false,C.accent)
    b:SetPoint("TOPLEFT",x,-y); b.txt=b.label; b.txt:SetText(text)
    return b
  end
  local b=CreateFrame("Button",nil,parent)
  b.oalInner=true
  b:SetSize(w,27);b:SetPoint("TOPLEFT",x,-y)
  b.bg=fill(b,unpack(C.button))
  b.txt=label(b,0,6,w,"GameFontHighlightSmall");b.txt:SetJustifyH("CENTER");b.txt:SetText(text)
  softHover(b)
  b:SetScript("OnClick",function() A.safe(L.click,fn); A.redraw=true end)
  return b
end
local F
local VISIBLE=8
local function align()
  A.alignPanel(F,U)
end
local function scheduleAlign()
  if F.alignQueued then return end
  F.alignQueued=true
  C_Timer.After(0,function()
    F.alignQueued=nil
    if F:IsShown() then align() end
  end)
end

local modes={T("Statistik","Statistics"),T("Öffnungen","History"),T("Beutepool","Loot pool"),T("Freigaben","Sharing")}
local sorts={T("Treffer","Hits"),T("Menge","Quantity"),"Name",T("Selten","Rare")}
local function pct(v) return ("%.1f %%"):format(v*100) end
local function num(v) return ("%.2f"):format(v) end
local function yn(on) return on and "|cff85d49bON|r" or "|cffafa99dOFF|r" end
local function poolText(id)
  local tag=A.pool[id] and A.pool[id][2] or "new"
  local c=tag=="old" and "|cffff937c" or tag=="hot" and "|cff85d49b" or tag=="new" and "|cffffd34e" or ""
  return c..A.badges[tag]..(c~="" and "|r" or "")
end
local function selectedCrate()
  return F.kind==2 and 272151 or F.kind==3 and 293714 or nil
end
local function reset() F.offset=0; A.redraw=true end
local function historyText(row,full)
  local pieces={}
  for _,id in ipairs(A.sorted(row.items)) do
    local name=A.item(id)
    pieces[#pieces+1]=row.items[id].."× "..name..(full and "  ["..id.."]" or "")
  end
  return table.concat(pieces,full and "\n" or "   ·   ")
end
local function details(id,t)
  local x=t.items[id] or {h=0,q=0}
  local title=A.item(id).."     #"..id
  local info={title,T("Kisten mit Fund","Crates with drop").."    "..x.h.." / "..t.n,
    T("Stückzahl","Quantity").."    "..x.q}
  if t.n>0 then
    local lo,hi=A.wilson(x.h,t.n)
    info[#info+1]=T("Trefferquote","Hit rate").."    "..pct(x.h/t.n)
    info[#info+1]="95 % Wilson    "..pct(lo).." – "..pct(hi)
    info[#info+1]=T("Stück / Kiste","Units / crate").."    "..num(x.q/t.n)
    info[#info+1]=T("Stück / Real","Units / Real").."    "..("%.4f"):format(x.q/(t.n*5))
  end
  if x.h>0 then
    info[#info+1]=T("Stück / Treffer","Units / hit").."    "..num(x.q/x.h)
    info[#info+1]=T("Spanne je Fund","Range per hit").."    "..x.lo.." – "..x.hi
  end
  if x.price then info[#info+1]=T("AH je Stück · Kupfer","AH per unit · copper").."    "..x.price end
  info[#info+1]="\n"..T("Referenz","Reference").."    "..A.badges[A.pool[id] and A.pool[id][2] or "new"]
  return table.concat(info,"\n")
end
local function shareRows()
  local function line(icon,name,explain,status,fn)
    return {icon=icon,name=name,explain=explain,status=status,action=fn}
  end
  return {
    line(132763,"AccountLink",T("Eigene Summen mit allen bestätigten Verbindungen teilen.","Share own totals with all approved links."),
      A.link and yn(A.linkShared()) or T("Fehlt","Missing"),function() A.setLink(not A.linkShared()) end),
    line(133784,T("Gildenabgleich","Guild sync"),T("Eigene Summen und Quellen-ID an die aktuelle Gilde senden.","Send own totals and source ID to this guild."),
      yn(A.guildEnabled()),function() A.setGuild(not A.guildEnabled()) end),
    line(134269,T("Gilde abfragen","Request guild data"),T("Teilnehmer antworten zeitversetzt. Nur eigene Daten werden verschickt.","Staggered replies. No forwarding."),
      A.count(A.data.guild).." "..T("gespeichert","saved"),A.request),
    line(134332,T("Eigene Daten ausgeben","Export own data"),T("Ein OR1-Code für andere Spieler, ohne Namen und ohne Verlauf.","One OR1 code without names or history."),
      "OR1  >",function() A.command("export") end),
    line(134331,T("Code einlesen","Import code"),T("Nur vertrauenswürdige Quellen verwenden. Gleiche Quellen zählen einmal.","Only use trusted data. Repeated sources count once."),
      A.count(A.data.imports).." "..T("Importe","imports"),function() A.command("import") end),
    line(134939,T("Lokale Chatmeldung","Local chat message"),T("Beute nach jeder bestätigten Öffnung nur dir anzeigen.","Show a private summary for each confirmed crate."),
      yn(A.db.chat),function() A.db.chat=not A.db.chat end),
    line(134400,T("Selbsttest","Self-test"),T("Statistik und Datenformat prüfen. Keine echten Funde hinzufügen.","Verify statistics and data without adding openings."),
      T("Prüfen  >","Run  >"),function() A.command("test") end),
    line(134241,T("Bridge-Diagnose","Bridge diagnostics"),T("Technische Zähler ohne Spieler-, Gilden- oder Accountnamen kopieren.","Copy diagnostics without names or account identifiers."),
      "Bridge  >",function() A.command("bridge") end)
  }
end
local function entries(t)
  local mode,scope=F.mode,F.scope
  local query=F.search:GetText():lower()
  local function match(s) return query=="" or s:lower():find(query,1,true) end
  if mode==4 then return shareRows() end
  local list={}
  if mode==2 then
    local id=selectedCrate()
    local log=A.data.log
    for i=#log,scope==3 and A.first or 1,-1 do
      local row=log[i]
      if (not id or row.crate==id) and (scope~=2 or row.char==A.me) then
        local found=match(row.name) or match(tostring(row.crate))
        if not found then
          for item in pairs(row.items) do
            if match(item.." "..A.item(item)) then found=true; break end
          end
        end
        if found then list[#list+1]={index=i,row=row} end
      end
    end
    return list
  end
  local ids={}
  for id in pairs(t.items) do ids[id]=true end
  if mode==3 then for id in pairs(A.pool) do ids[id]=true end end
  for id in pairs(ids) do
    local name,icon=A.item(id)
    if match(id.." "..name.." "..(A.pool[id] and A.pool[id][1] or "")) then
      list[#list+1]={id=id,name=name,icon=icon,x=t.items[id] or {q=0,h=0}}
    end
  end
  table.sort(list,function(a,b)
    if F.sort==2 and a.x.q~=b.x.q then return a.x.q>b.x.q end
    if F.sort==1 and a.x.h~=b.x.h then return a.x.h>b.x.h end
    if F.sort==4 and a.x.h~=b.x.h then return a.x.h<b.x.h end
    if a.name==b.name then return a.id<b.id end
    return a.name<b.name
  end)
  return list
end
local function openRow(b)
  local e=b.entry
  if not e then return end
  if e.action then e.action()
  elseif e.row then
    local r=e.row
    A.dialog("#"..e.index.."   "..date("%d.%m.%Y  %H:%M",r.at),
      r.name.."\n"..r.crate.."  ·  "..r.method.."\n\n"..historyText(r,true))
  else
    A.dialog(A.scopeNames[F.scope].."   ·   "..(selectedCrate() or T("Beide IDs","Both IDs")),details(e.id,F.stats))
  end
end
local function hover(b)
  local e=b.entry
  if not e or e.action then return end
  GameTooltip:SetOwner(b,"ANCHOR_RIGHT")
  if e.row then
    GameTooltip:SetText(e.row.name)
    GameTooltip:AddLine(historyText(e.row,true),1,1,1,true)
  else
    if GameTooltip.SetItemByID then GameTooltip:SetItemByID(e.id) else GameTooltip:SetText(e.name) end
    if e.x.price then GameTooltip:AddLine("Auctionator   "..A.money(e.x.price),.9,.9,.9) end
    if F.stats.n>0 then
      local lo,hi=A.wilson(e.x.h,F.stats.n)
      GameTooltip:AddLine("95 % Wilson   "..pct(lo).." – "..pct(hi),.49,.81,1)
    end
    GameTooltip:AddLine(T("Klick für Statistik","Click for statistics"),.72,.72,.72)
  end
  GameTooltip:Show()
end
local small="GameFontHighlightSmall"
local function build()
  local tb=_G.Toolbox
  if tb and tb.loaded and not tb.passive and tb.UI and tb.COLORS and tb.UI.Button and tb.UI.Label
      and tb.UI.Backdrop and tb.UI.SetActive and tb.UI.ExactFont then
    U=tb.UI
    local colors=tb.COLORS
    C.panel,C.background,C.border=colors.panel,colors.background,colors.border
    C.current,C.button,C.muted=colors.hover,colors.raised,colors.muted
  end
  F=CreateFrame("Frame","OmniBoxRealSupplyCratePanel",UIParent,"BackdropTemplate")
  F:SetSize(798,566); F:SetPoint("CENTER"); F:SetFrameStrata("DIALOG"); F:SetClampedToScreen(true)
  F:SetMovable(true);F:EnableMouse(true);F:RegisterForDrag("LeftButton")
  F:SetScript("OnDragStart",F.StartMoving)
  F:SetScript("OnDragStop",function(self) self:StopMovingOrSizing();align() end)
  F:SetScript("OnEvent",scheduleAlign)
  F:RegisterEvent("UI_SCALE_CHANGED")
  F:RegisterEvent("DISPLAY_SIZE_CHANGED")
  if U and U.OnRestyle then U.OnRestyle(scheduleAlign) end
  if UISpecialFrames then table.insert(UISpecialFrames,"OmniBoxRealSupplyCratePanel") end
  if U then U.Backdrop(F,C.panel,C.border) else
    fill(F,unpack(C.panel))
    local stripe=F:CreateTexture(nil,"ARTWORK")
    stripe:SetPoint("TOPLEFT");stripe:SetSize(798,3);stripe:SetColorTexture(unpack(C.accent))
  end
  F.mode,F.scope,F.kind,F.sort,F.offset=1,1,1,1,0
  label(F,19,12,341,"GameFontNormalLarge"):SetText(accent.."OmniBox|r  RealSupplyCrate")
  label(F,19,34,385,small):SetText("Damaged Undermine Supply Crate   ·   WoW Forever")
  F.balance=label(F,410,21,328,small,true); F.balance:SetJustifyH("RIGHT")
  btn(F,752,15,27,"X",function() F:Hide() end)
  F.tabs={}
  for i,name in ipairs(modes) do
    local k=i
    F.tabs[i]=btn(F,19+(i-1)*106,57,102,name,function()
      F.mode=k
      if k==2 and F.scope>3 then F.scope=1 end
      F.search:SetText(""); F.search:ClearFocus(); reset()
    end)
  end
  F.group=btn(F,466,57,149,"",function() F.scope=F.scope%(F.mode==2 and 3 or 5)+1; reset() end)
  F.kindBtn=btn(F,621,57,158,"",function() F.kind=F.kind%3+1; reset() end)
  F.metrics={}
  for i,name in ipairs({T("Kisten","Crates"),T("Reals · rechnerisch","Reals · equivalent"),T("Gegenstände","Items"),T("Stück gesamt","Total units"),T("Quellen","Sources")}) do
    local base=CreateFrame("Frame",nil,F)
    base:SetPoint("TOPLEFT",19+(i-1)*153,-94)
    base:SetSize(148,49); fill(base,unpack(C.current))
    label(base,10,6,131,small):SetText(name)
    F.metrics[i]=label(base,10,23,131,"GameFontNormalLarge")
  end
  F.head={}
  local columns={ {47,205},{261,111},{378,102},{482,119},{607,128} }
  for i,c in ipairs(columns) do
    F.head[i]=label(F,19+c[1],154,c[2],small)
    if i>1 then F.head[i]:SetJustifyH("RIGHT") end
  end
  F.note=label(F,19,154,758,small)
  F.roster=CreateFrame("Frame",nil,F)
  F.roster:SetPoint("TOPLEFT",19,-176);F.roster:SetSize(760,318)
  A.rosterBar(F,F.roster,VISIBLE)
  F.empty=label(F.roster,16,134,717,"GameFontHighlight")
  F.empty:SetJustifyH("CENTER")
  F.rows={}
  for i=1,VISIBLE do
    local b=CreateFrame("Button",nil,F.roster,"BackdropTemplate")
    b.oalInner=true
    b:SetSize(746,38); b:SetPoint("TOPLEFT",0,-(i-1)*40)
    if U then U.Backdrop(b,C.background,C.border) else fill(b,unpack(C.background)) end
    softHover(b)
    b.icon=b:CreateTexture(nil,"ARTWORK")
    b.icon:SetSize(27,27);b.icon:SetPoint("TOPLEFT",9,-5);b.icon:SetTexCoord(.07,.93,.07,.93)
    b.progress=b:CreateTexture(nil,"ARTWORK");b.progress:SetPoint("BOTTOMLEFT",47,1)
    b.progress:SetColorTexture(.49,.81,1,.62)
    b.main,b.sub={},{}
    for j,c in ipairs(columns) do
      b.main[j]=label(b,c[1],5,c[2],j==1 and "GameFontHighlight" or small,true)
      b.sub[j]=label(b,c[1],21,c[2],small)
      if j>1 then b.main[j]:SetJustifyH("RIGHT"); b.sub[j]:SetJustifyH("RIGHT") end
    end
    b:SetScript("OnClick",function(self) A.safe("row",openRow,self); A.redraw=true end)
    b:SetScript("OnEnter",hover)
    b:SetScript("OnLeave",function() GameTooltip:Hide() end)
    F.rows[i]=b
  end
  F.footer=label(F,19,502,760,small)
  F.find=label(F,19,532,47,small);F.find:SetText(T("Suche","Find"))
  local search=CreateFrame("EditBox",nil,F,"InputBoxTemplate")
  F.search=search; search:SetSize(176,23);search:SetPoint("TOPLEFT",71,-526);search:SetAutoFocus(false)
  search:SetMaxLetters(58);search:SetScript("OnTextChanged",reset)
  search:SetScript("OnEnterPressed",search.ClearFocus)
  search:SetScript("OnEscapePressed",function(self) self:SetText("");self:ClearFocus() end)
  F.sortBtn=btn(F,263,524,124,"",function() F.sort=F.sort%4+1;reset() end)
  btn(F,477,524,90,"CSV",function() A.dialog("CSV   ·   "..A.scopeNames[F.scope],A.csv(F.scope,selectedCrate())) end)
  btn(F,573,524,100,T("Export","Export"),function() A.command("export") end)
  btn(F,679,524,100,"Bridge",function() A.command("bridge") end)
  F:SetScript("OnShow",scheduleAlign)
end

local function render(b,e,t)
  b.entry=e
  b:SetShown(e~=nil)
  if not e then return end
  local a,d=b.main,b.sub
  for i=1,5 do a[i]:SetText("");d[i]:SetText("") end
  b.progress:Hide()
  a[1]:SetWidth(205);d[1]:SetWidth(205)
  b.icon:SetTexture(e.icon or 132763)
  if e.action then
    a[1]:SetWidth(570);d[1]:SetWidth(570)
    a[1]:SetText(e.name);d[1]:SetText(e.explain);a[5]:SetText(e.status)
    d[5]:SetText(T("Anklicken","Click"))
  elseif e.row then
    local r=e.row
    a[1]:SetWidth(560);d[1]:SetWidth(560)
    a[1]:SetText(accent.."#"..e.index.."|r   "..r.name.."    ·    "..r.crate)
    d[1]:SetText(historyText(r))
    a[5]:SetText(date("%d.%m.%y  %H:%M",r.at))
    d[5]:SetText(A.count(r.items)..T(" Arten"," items").."  ·  "..r.method)
  else
    local x=e.x
    a[1]:SetText(e.name);d[1]:SetText("#"..e.id.."   ·   "..poolText(e.id))
    a[2]:SetText(x.h.." / "..t.n)
    d[2]:SetText(t.n>0 and accent..pct(x.h/t.n).."|r" or "–")
    a[3]:SetText(x.q)
    d[3]:SetText(x.h>0 and x.lo.." – "..x.hi or "–")
    a[4]:SetText(t.n>0 and num(x.q/t.n) or "–")
    d[4]:SetText(x.h>0 and num(x.q/x.h)..T(" je Fund"," per hit") or "–")
    a[5]:SetText(A.money(x.price and x.price*x.q))
    d[5]:SetText(A.money(x.price))
    if x.h>0 then
      b.progress:SetSize(math.max(1,205*x.h/t.n),1)
      b.progress:Show()
    end
  end
end
function A.draw()
  A.redraw=false
  if not F or not F:IsShown() then return end
  local mode=F.mode
  local isList=mode==1 or mode==3
  local crate=selectedCrate()
  local t=A.summary(F.scope,crate)
  F.stats=t
  local q,cap=A.currency()
  F.balance:SetText(("Reals   %s%s     ·     %s   %d"):format(q or "–",
    (cap and cap>0) and " / "..cap or "",T("Kisten im Gepäck","Crates in bags"),A.bagCount or 0))
  for i,b in ipairs(F.tabs) do
    if U then U.SetActive(b,i==mode,C.accent)
    else
      b.bg:SetColorTexture(unpack(i==mode and C.current or C.button))
      b.txt:SetTextColor(unpack(i==mode and C.accent or C.text))
    end
  end
  F.group.txt:SetText(A.scopeNames[F.scope].."   >")
  F.kindBtn.txt:SetText((crate and "#"..crate or T("Beide Kisten-IDs","Both crate IDs")).."   >")
  F.sortBtn:SetShown(isList); F.sortBtn.txt:SetText(sorts[F.sort].."   >")
  F.find:SetShown(mode~=4); F.search:SetShown(mode~=4)
  for i,v in ipairs({t.n,t.n*5,A.count(t.items),t.qty,t.sources}) do
    F.metrics[i]:SetText((i==1 and accent or "|cffe4eaf3")..v.."|r")
  end
  F.note:SetShown(not isList)
  F.note:SetText(mode==2 and T("Persönliche Öffnungen   ·   Für alle Gegenstände die Zeile anklicken","Local openings   ·   Click to view all items")
    or T("Freiwilliger Austausch   ·   Eigene Summen beider Kisten-IDs, keine Namen oder Einzelöffnungen","Optional sharing   ·   Own totals from both crate IDs, no names or individual events"))
  for i,name in ipairs({T("Gegenstand","Item"),T("Treffer / Anteil","Hits / Rate"),T("Stück / Spanne","Units / Range"),
      T("Ø je Kiste","Avg per crate"),T("AH gesamt / Stück","AH total / unit")}) do
    F.head[i]:SetShown(isList);F.head[i]:SetText(name)
  end
  local rows=entries(t)
  F.bar:sync(#rows)
  F.empty:SetText(#rows==0 and (F.search:GetText()~="" and T("Keine Treffer für diese Suche.","No matching records.")
    or T("Noch keine Funde. Öffne eine Kiste oder sieh dir den Beutepool an.","No records yet. Open a crate or browse the loot pool.")) or "")
  for i,b in ipairs(F.rows) do render(b,rows[F.offset+i],t) end
  local hint=T("Klick für Details   ·   AH-Werte aus dem lokalen Auctionator-Cache","Click for details   ·   Local Auctionator prices")
  if mode==3 then
    hint=T("Referenzliste ohne Vorbelegung   ·   Hinweis = unbestätigt   ·   Spanne = kleinster bis größter Fund","No seeded observations   ·   Candidate = unverified   ·   Range per hit")
  elseif mode==4 then
    hint=T("Community = eigene Daten + aktive Links + aktive Gilde + Importe. Empfänger können Kopien behalten.","Community = local + shared links + active guild + imports. Recipients can retain copies.")
  elseif t.conflicts>0 then
    hint="|cffff937c"..t.conflicts..T(" widersprüchliche Quellen ausgeschlossen"," conflicting sources excluded").."|r"
  elseif t.priced>0 then
    hint=("AH   %s   ·   %s / %s   ·   %s / Real   ·   %d / %d %s"):format(A.money(t.copper),A.money(t.copper/t.n),
      T("Kiste","crate"),A.money(t.copper/(5*t.n)),t.priced,t.qty,T("Stück bewertet","units priced"))
  elseif t.n>0 then
    hint=T("Klick für Details und 95-%-Intervall   ·   Keine lokalen AH-Preise verfügbar","Click for details and 95% interval   ·   No local AH prices available")
  end
  F.footer:SetText(hint)
  scheduleAlign()
end
function A.show(mode)
  if not F then build() end
  if mode then F.mode=mode; reset() end
  F:Show();A.draw()
end
function A.toggle()
  if F and F:IsShown() then F:Hide() else A.show() end
end
local dialog
function A.dialog(title,text,import)
  if not F then A.show() end
  if not dialog then
    local D=CreateFrame("Frame","OmniBoxRealSupplyCrateCopy",UIParent,"BackdropTemplate")
    dialog=D
    D:SetSize(608,366);D:SetPoint("CENTER");D:SetFrameStrata("FULLSCREEN_DIALOG");D:EnableMouse(true)
    if UISpecialFrames then table.insert(UISpecialFrames,"OmniBoxRealSupplyCrateCopy") end
    fill(D,15/255,15/255,17/255,1)
    D.title=label(D,20,17,528,"GameFontNormalLarge")
    btn(D,560,12,28,"X",function() D:Hide() end)
    local scroll=CreateFrame("ScrollFrame",nil,D,"UIPanelScrollFrameTemplate")
    scroll:SetSize(537,246);scroll:SetPoint("TOPLEFT",20,-52)
    local e=CreateFrame("EditBox",nil,scroll)
    D.text=e;D.scroll=scroll;e:SetWidth(526); e:SetHeight(246); e:SetMultiLine(true); e:SetAutoFocus(false)
    e:SetFontObject(ChatFontNormal); e:SetMaxLetters(250000)
    e:SetScript("OnEscapePressed",function() D:Hide() end)
    e:SetScript("OnCursorChanged",function(_,_,y,_,h)
      local top=scroll:GetVerticalScroll()
      if -y<top then scroll:SetVerticalScroll(-y)
      elseif -y+h>top+246 then scroll:SetVerticalScroll(-y+h-246) end
    end)
    scroll:SetScrollChild(e)
    D.hint=label(D,20,326,400,small)
    D.action=btn(D,443,318,144,"",function()
      if D.import then
        local result=A.import(e:GetText())
        local messages={added=T("Übernommen","Imported"),same=T("Bereits vorhanden","Already stored"),
          conflict=T("Konflikt","Conflict"),invalid=T("Ungültiger Code","Invalid code"),old=T("Veralteter Stand","Older data"),
          self=T("Eigene Quelle","Own source"),full=T("Speicherlimit","Cache limit")}
        D.hint:SetText(messages[result])
        if result=="added" then e:SetText("") end
      else e:SetFocus();e:HighlightText() end
    end)
  end
  local D=dialog
  D.import=import
  D:Show()
  D.title:SetText(accent.."OmniBox|r   "..title)
  D.hint:SetText(import and T("Einen OR1-Code mit Strg+V einfügen.","Paste one OR1 code with Ctrl+V.") or T("Strg+C zum Kopieren   ·   Esc zum Schließen","Ctrl+C to copy   ·   Esc to close"))
  D.action.txt:SetText(import and T("Einlesen","Import") or T("Alles markieren","Select all"))
  D.text:SetText(text or "")
  D.text:SetFocus();D.text:SetCursorPosition(0);D.text:HighlightText()
  D.scroll:SetVerticalScroll(0)
end
