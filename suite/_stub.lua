-- minimal Roblox API stubs so the module body can compile & run headlessly
local function sig() local c = {} c.Connect = function(_, f) return {Disconnect=function() end} end c:Connect(function() end) return c end
local connmt = {__index = function(t,k) return function(self, f) if k=="Connect" then t._fn=f end return {Disconnect=function() end} end end}
local function newconn() return setmetatable({}, connmt) end

local Color3m = {}
Color3m.__index = Color3m
function Color3m.fromRGB(r,g,b) return setmetatable({R=r/255,G=g/255,B=b/255}, Color3m) end
function Color3m:Lerp(o,a) return Color3m.fromRGB(self.R*255*(1-a)+o.R*255*a, self.G*255*(1-a)+o.G*255*a, self.B*255*(1-a)+o.B*255*a) end

local UDim2m = {fromOffset=function(x,y) return {X={Scale=0,Offset=x},Y={Scale=0,Offset=y}} end, fromScale=function(x,y) return {X={Scale=x,Offset=0},Y={Scale=y,Offset=0}} end, new=function(a,b,c,d) return {X={Scale=a,Offset=b},Y={Scale=c,Offset=d}} end}
local UDimm = {new=function(s,o) return {Scale=s,Offset=o} end}
local Vector2m = {}
function Vector2m.new(x,y) return {X=x,Y=y} end

local instmt
local function newinst(cls)
  local o = {ClassName=cls, _children={}, Properties={}}
  o.Parent = nil
  setmetatable(o, {
    __index = function(t, k)
      if k == "GetPropertyChangedSignal" then return function(_,p) return newconn() end end
      if k == "FindFirstChildOfClass" then return function(_,n) return nil end end
      if k == "Connect" then return function(_,f) return {Disconnect=function() end} end end
      if k == "Destroy" then return function(s) s._destroyed=true end end
      if k == "Clone" then return function(s) return newinst(cls) end end
      return t.Properties[k]
    end,
    __newindex = function(t, k, v)
      if k == "Parent" then rawset(t, "Parent", v) else t.Properties[k]=v end
    end,
  })
  return o
end

Instance = {new = newinst}
Color3 = Color3m
UDim2 = UDim2m
UDim = UDimm
Vector2 = Vector2m
task = {wait=function() coroutine.yield() end, spawn=function(f) local co=coroutine.create(f) coroutine.resume(co) return co end, delay=function(t,f) end}
tick = os.clock

Enum = setmetatable({}, {__index=function(t,n) return setmetatable({},{__index=function(tt,k) return {Name=k, value=n.."."..k} end}) end})

local services = {}
game = {
  PlaceId = 12345,
  GetService = function(_, n)
    if not services[n] then
      services[n] = setmetatable({}, {__index=function(t,k)
        if k=="ViewportSize" then return Vector2.new(1920,1080) end
        if k=="RenderStepped" or k=="InputBegan" or k=="InputChanged" or k=="InputEnded" then return newconn() end
        if k=="Network" then return {ServerStatsItem={["Data Ping"]={GetValue=function() return 42 end}}} end
        if k=="Create" then return function() return {Play=function() end, Completed=newconn()} end end
        return function() return newconn() end
      end})
    end
    return services[n]
  end,
}
workspace = {CurrentCamera = game:GetService("Workspace")}
typeof = function(v) if type(v)=="function" then return "Function" elseif type(v)=="thread" then return "thread" else return type(v) end end
getgenv = function() return {} end
Player = newinst("Player")
local pg = newinst("PlayerGui")
function Player:WaitForChild(n) return pg end
syn = nil
gethui = nil
