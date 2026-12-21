--!nostrict
local function readfile(p)
local f = io.open(p, "r")
if not f then return nil end
local c = f:read("*a")
f:close()
return c
end
local stubc = assert(loadstring(readfile("/tmp/stub.lua"), "stub"))
stubc()
local chunk = assert(loadstring(readfile("/workspace/suite/Luna-Watermark.lua"), "LunaWatermark"))
print("COMPILE: OK")
local ok, Watermark = pcall(chunk)
if not ok then error("module run failed: " .. tostring(Watermark)) end
print("MODULE:", type(Watermark))
local ok2, wm = pcall(Watermark.new, {Title="Luna", Ping=true, FPS=true})
if not ok2 then error("new failed: " .. tostring(wm)) end
print("INSTANCE CREATED: OK")
local ok3, e3 = pcall(function()
wm:SetStatus("test.game")
wm:SetTitle("New Title")
wm:SetSubtitle("Sub")
wm:Toggle()
wm:SetVisible(true)
wm:Destroy()
end)
if not ok3 then error("method failed: " .. tostring(e3)) end
-- second instance with different corner + custom gradient
local ok4, wm2 = pcall(Watermark.new, {Corner="BottomRight", Gradient={Color3.fromRGB(255,0,0),Color3.fromRGB(0,255,0),Color3.fromRGB(0,0,255)}, Bind=false})
if not ok4 then error("second new failed: " .. tostring(wm2)) end
wm2:Destroy()
print("ALL TESTS PASSED")
