local _,A=...
-- Each origin owns an append-only prefix of openings. A and B have independent denominators.
-- Never publish a projection containing any imported or linked observations.
function A.map(p,source)
  local m={E=A.era,A=p.A.n,B=p.B.n,["S"..source]=1}
  for _,k in ipairs({"A","B"}) do
    for id,x in pairs(p[k].items) do
      m[table.concat({k,id,x.h,x.q,x.lo},".")]=x.hi
    end
  end
  return m
end
local function number(s,max)
  if not s or #s>12 or s:sub(1,1)=="0" then return end
  local n=tonumber(s)
  if A.pos(n,max) then return n end
end
local function feasible(h,q,lo,hi)
  return lo<=hi and q>=(h-1)*lo+hi and q<=(h-1)*hi+lo
end
function A.unpack(m)
  if type(m)~="table" or m.E~=A.era then return end
  local p=A.pair()
  for _,k in ipairs({"A","B"}) do
    if m[k]~=0 and not A.pos(m[k],1000000) then return end
    p[k].n=m[k]
  end
  local hits={A=0,B=0}
  local fields,size=0,0
  for key,v in pairs(m) do
    if type(key)~="string" or #key>65 or type(v)~="number" then return end
    fields=fields+1
    size=size+#key+2+#tostring(v)
    if fields>512 or size>11900 then return end
    if key:sub(1,1)=="S" then
      if p.source or #key~=25 or v~=1 or not key:match("^S[0-9a-f]+$") then return end
      p.source=key:sub(2)
    elseif key~="A" and key~="B" and key~="E" then
      local k,id,h,q,lo=key:match("^([AB])%.(%d+)%.(%d+)%.(%d+)%.(%d+)$")
      if not k then return end
      local t=p[k]
      id,h,q,lo=number(id,9999999),number(h,t.n),number(q,99999999999),number(lo,99999)
      if not id or A.types[id] or t.items[id] or not h or not q or not lo
          or not A.pos(v,99999) or not feasible(h,q,lo,v) then return end
      t.items[id]={h=h,q=q,lo=lo,hi=v}
      hits[k]=hits[k]+h
    end
  end
  for _,k in ipairs({"A","B"}) do
    if hits[k]<p[k].n or hits[k]>p[k].n*64 then return end
  end
  if p.source then return p end
end
function A.capture()
  local m=A.map(A.own,A.db.source)
  if A.unpack(m) then return m end
  A.bump("capacity")
end
local function checksum(s)
  local n=0
  for i=1,#s do n=(n*131+s:byte(i))%1000000007 end
  return tostring(n)
end
function A.encode(m)
  if not m then return end
  local fields={}
  for _,key in ipairs(A.sorted(m)) do fields[#fields+1]=key.."="..m[key] end
  local body="OR1:"..table.concat(fields,",")
  return body..":"..checksum(body)
end
function A.decode(s)
  if type(s)~="string" or #s>12000 then return end
  local body,check=s:match("^(OR1:[A-Za-z0-9.,=]+):(%d+)$")
  if not body or checksum(body)~=check then return end
  local m={}
  for field in body:sub(5):gmatch("[^,]+") do
    local key,v=field:match("^([A-Za-z0-9.]+)=(%d+)$")
    if not key or #v>12 or m[key] then return end
    m[key]=tonumber(v)
  end
  local p=A.unpack(m)
  if p and A.encode(m)==s then return p end
end
local function extends(new,old)
  for _,k in ipairs({"A","B"}) do
    local b,a=new[k],old[k]
    local dn=b.n-a.n
    if dn<0 then return false end
    local delta=0
    for id in pairs(a.items) do if not b.items[id] then return false end end
    for id,x in pairs(b.items) do
      local v=a.items[id]
      local h=x.h-(v and v.h or 0)
      local q=x.q-(v and v.q or 0)
      if h<0 or h>dn or q<h*x.lo or q>h*x.hi then return false end
      if v then
        if x.lo>v.lo or x.hi<v.hi then return false end
        local low,high=x.lo<v.lo,x.hi>v.hi
        if (low or high) and h==0 then return false end
        if (low and q>x.lo+(h-1)*x.hi) or (high and q<x.hi+(h-1)*x.lo) then return false end
        if low and high and (h<2 or not feasible(h,q,x.lo,x.hi)) then return false end
      end
      delta=delta+h
    end
    if delta<dn or delta>64*dn then return false end
  end
  return true
end
function A.install(cache,p,limit,projection)
  if not p or p.A.n+p.B.n==0 then return "invalid" end
  local id=p.source
  if id==A.db.source then return "self" end
  local prev=cache[id]
  if not prev and not projection and A.count(cache)>=limit then return "full" end
  if prev then
    local n,old=p.A.n+p.B.n,prev.A.n+prev.B.n
    if n<old and extends(prev,p) then return "old" end
    if not extends(p,prev) then return "conflict" end
    if n==old then return "same" end
  end
  cache[id]=p
  if not projection then A.redraw=true end
  return "added"
end
function A.import(line)
  local status=A.install(A.data.imports,A.decode(line:match("^%s*(.-)%s*$")),3000)
  A.bump("import_"..status)
  return status
end
function A.sources(community)
  local all,blocked={},{}
  local function take(p)
    if p and not blocked[p.source] then
      if A.install(all,p,5000,true)=="conflict" then
        all[p.source]=nil
        blocked[p.source]=true
      end
    end
  end
  if A.linkShared() then
    for _,r in ipairs(A.link.GetDomain(A.key,true)) do take(A.unpack(r.values)) end
  end
  if community then
    if A.guildEnabled() then for _,p in pairs(A.data.guild) do take(p) end end
    for _,p in pairs(A.data.imports) do take(p) end
  end
  return all,A.count(blocked)
end
