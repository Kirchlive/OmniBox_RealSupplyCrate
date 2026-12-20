-- AccountLink's parent may use a different scale from the Toolbox window.
local _,A=...
local function scale(frame)
  local _,height=GetPhysicalScreenSize()
  return frame:GetEffectiveScale()*height/768
end
local function round(x) return math.floor(x+.5) end

-- Standalone fallback. Keep original anchors and sizes for changes of scale.
local bases=setmetatable({},{__mode="k"})
local function snap(r)
  if not r.GetRect or r:GetNumPoints()==0 or not r:IsVisible() then return end
  local k=scale(r)
  if k<=0 then return end
  local base=bases[r]
  local points={}
  local same=base and #base==r:GetNumPoints()
  for i=1,r:GetNumPoints() do
    local p={r:GetPoint(i)}
    points[i]=p
    local b=base and base[i]
    if not b or p[1]~=b[1] or p[2]~=b[2] or p[3]~=b[3] or
       math.abs(p[4]-b[6])>.002 or math.abs(p[5]-b[7])>.002 then same=false end
  end
  if not same then base=points;bases[r]=base end
  local text=r:GetObjectType()=="FontString"
  if not text and #base==1 then
    for _,axis in ipairs({"Width","Height"}) do
      local v=r["Get"..axis](r)
      if v>0 then
        local applied=base[axis.."Applied"]
        if not applied or math.abs(applied-v)>.002 then base[axis]=v end
        local size=base[axis]
        size=(size<=1.0001 and 1 or math.max(1,round(size*k)))/k
        base[axis.."Applied"]=size
        if math.abs(size-v)>.002 then r["Set"..axis](r,size) end
      end
    end
  end
  local l,b,w,h=r:GetRect()
  if not l then bases[r]=nil;return end
  for i,p in ipairs(base) do
    local x=p[1]:find("RIGHT") and l+w or l
    local y=p[1]:find("BOTTOM") and b or b+h
    local ox,oy=points[i][4],points[i][5]
    local bias=text and .01 or 0
    p[6]=ox+(round((x+p[4]-ox)*k)+bias)/k-x
    p[7]=oy+(round((y+p[5]-oy)*k)+bias)/k-y
    if math.abs(ox-p[6])>.002 or math.abs(oy-p[7])>.002 then
      r:SetPoint(p[1],p[2],p[3],p[6],p[7])
    end
  end
end
local function walk(f)
  if not f:IsVisible() then return end
  snap(f)
  for _,t in ipairs({f:GetRegions()}) do snap(t) end
  for _,c in ipairs({f:GetChildren()}) do walk(c) end
end
function A.alignPanel(f,u)
  if not GetPhysicalScreenSize or not f:IsVisible() then return end
  -- Right-anchored text needs an integral width as well as a snapped right edge.
  if f.mode=="opts" then
    local k=scale(f)
    if k>0 then
      for _,button in ipairs(f.settings) do
        if button.status then button.status:SetWidth(round(49*k)/k) end
      end
    end
  end
  if u and u.SnapTree and u.SnapRegion then
    u.SnapRegion(f)
    u.SnapTree(f)
  else
    walk(f)
  end
end

-- The roster is virtualized. Its scroll position always identifies a complete row.
function A.rosterBar(f,view,capacity)
  local bar=CreateFrame("Button",nil,view)
  f.bar=bar
  bar:SetSize(10,318);bar:SetPoint("TOPRIGHT")
  local track=bar:CreateTexture(nil,"BACKGROUND")
  track:SetAllPoints();track:SetColorTexture(.025,.025,.03,1)
  local thumb=bar:CreateTexture(nil,"ARTWORK")
  bar.thumb=thumb
  local function color(over)
    thumb:SetColorTexture(125/255,207/255,1,over and 1 or .68)
  end
  color(false)
  function bar:sync(total)
    self.limit=math.max(0,total-capacity)
    f.offset=math.min(f.offset,self.limit)
    self:SetShown(self.limit>0)
    if self.limit==0 then return end
    local k=GetPhysicalScreenSize and scale(self) or 1
    local length=round((self.GetHeight and self:GetHeight() or 318)*k)
    local height=math.min(length-1,math.max(round(25*k),round(length*capacity/total)))
    self.travel=length-height
    self.pos=round(f.offset*self.travel/self.limit)
    thumb:ClearAllPoints()
    thumb:SetPoint("TOPLEFT",self,"TOPLEFT",1/k,-self.pos/k)
    thumb:SetPoint("BOTTOMRIGHT",self,"BOTTOMRIGHT",-1/k,(self.travel-self.pos)/k)
  end
  function bar:move(n)
    local nextRow=math.max(0,math.min(self.limit or 0,round(n)))
    if nextRow==f.offset then return end
    f.offset=nextRow
    A.draw()
  end
  local function wheel(_,d) bar:move(f.offset-d) end
  local function cursor()
    local _,y=GetCursorPosition()
    return bar:GetTop()*scale(bar)-y
  end
  local function drag(self)
    self:move((cursor()-self.grab)*self.limit/self.travel)
  end
  local function stop(self)
    self.grab=nil
    self:SetScript("OnUpdate",nil)
    color(self.IsMouseOver and self:IsMouseOver())
  end
  bar:SetScript("OnMouseDown",function(self,button)
    if button~="LeftButton" or not self.travel or self.travel<=0 then return end
    local y=cursor()
    if y<self.pos or y>self.pos+thumb:GetHeight()*scale(self) then
      self:move(f.offset+(y<self.pos and -capacity or capacity))
    else
      self.grab=y-self.pos
      self:SetScript("OnUpdate",drag)
    end
  end)
  bar:SetScript("OnMouseUp",stop)
  bar:SetScript("OnHide",stop)
  bar:SetScript("OnEnter",function() color(true) end)
  bar:SetScript("OnLeave",function() if not bar.grab then color(false) end end)
  view:SetScript("OnMouseWheel",wheel)
  if view.EnableMouseWheel then view:EnableMouseWheel(true) end
  bar:Hide()
end
