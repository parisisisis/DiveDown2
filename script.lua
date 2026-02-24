-- ╔══════════════════════════════════════╗
-- ║       ATLANTIS BOT  v10              ║
-- ║       Dashboard Edition              ║
-- ╚══════════════════════════════════════╝

local Players             = game:GetService("Players")
local VirtualInputManager = game:GetService("VirtualInputManager")
local TweenService        = game:GetService("TweenService")
local HttpService         = game:GetService("HttpService")
local ReplicatedStorage   = game:GetService("ReplicatedStorage")

local player    = Players.LocalPlayer
local character = player.Character or player.CharacterAdded:Wait()
local hrp       = character:WaitForChild("HumanoidRootPart")
player.CharacterAdded:Connect(function(c) character=c; hrp=c:WaitForChild("HumanoidRootPart") end)

-- ══════════════════════════════════════════════
-- CLIENT MODULE  (safe — won't error in executor context)
-- ══════════════════════════════════════════════
local ClientModule=nil
task.spawn(function()
    local ok,result=pcall(function()
        local scripts=player:WaitForChild("PlayerScripts",5)
        if not scripts then return end
        local c=scripts:FindFirstChild("Client")
        if c then ClientModule=require(c) end
    end)
end)
local indexSnapshot={}
local function fetchIndexSnapshot()
    if not ClientModule then return end
    local ok,result=pcall(function() return ClientModule.Network.Invoke("GetIndexSnapshot") end)
    if ok and result and result.Index then indexSnapshot=result.Index end
end
task.spawn(function()
    task.wait(3)
    if not ClientModule then return end
    pcall(function()
        ClientModule.Network.Fired("UpdateIndex"):Connect(function(cat,fishName,mutations,hasIt)
            if not hasIt then return end
            indexSnapshot[cat]=indexSnapshot[cat] or {}
            indexSnapshot[cat][fishName]=indexSnapshot[cat][fishName] or {}
            if type(mutations)=="table" then
                for _,m in ipairs(mutations) do indexSnapshot[cat][fishName][m]=true end
            end
        end)
    end)
end)
local function hasInIndex(fishName,mutation)
    local fd=indexSnapshot["Fish"] and indexSnapshot["Fish"][fishName]
    if not fd then return false end
    if mutation then return fd[mutation]==true end
    for _ in pairs(fd) do return true end
    return false
end

-- ══════════════════════════════════════════════
-- REBIRTH DATA
-- ══════════════════════════════════════════════
local REBIRTHS={
    {number=1,cash=10000,      fish={{name="Goldfish",  amount=1}},                               rewards={cashMult=0.2, backpack=5,  swimSpeed=2}, maxFish=50},
    {number=2,cash=500000,     fish={{name="Hammerhead",amount=1},{name="Parrotfish",amount=1}},   rewards={cashMult=0.25,backpack=10, swimSpeed=2}, maxFish=70},
    {number=3,cash=200000000,  fish={{name="Anglerfish",amount=1},{name="Gulper Eel",amount=1}},   rewards={cashMult=0.35,backpack=15, swimSpeed=2}, maxFish=90},
    {number=4,cash=500000000,  fish={{name="Whalefish", amount=1}},                               rewards={cashMult=0.2, backpack=35, swimSpeed=4}, maxFish=110},
    {number=5,cash=2500000000, fish={{name="Mermaid",   amount=1}},                               rewards={cashMult=1.0, backpack=40, swimSpeed=4}, maxFish=130},
}
local MAX_REBIRTHS=#REBIRTHS
local REBIRTH_FISH_ZONE={Goldfish="SunlightZone",Hammerhead="DeepOcean",Parrotfish="DeepOcean",Anglerfish="TheDeepDark",["Gulper Eel"]="TheDeepDark",Whalefish="TheTrenches",Mermaid="Atlantis"}
local REBIRTH_FISH_RARITY={Goldfish="Common",Hammerhead="Mythical",Parrotfish="Epic",Anglerfish="Mythical",["Gulper Eel"]="Mythical",Whalefish="Secret",Mermaid="Divine"}
local REBIRTH_EMOJI={Common="⚪",Epic="🟣",Mythical="🔴",Secret="⭐",Divine="✨"}

-- ══════════════════════════════════════════════
-- FISH DATA
-- ══════════════════════════════════════════════
local FISH_BASE_PRICE={Goldfish=50,Butterflyfish=180,Piranha=240,Pufferfish=410,Koi=550,Stingray=690,Clownfish=540,["Blue Tang"]=540,Lionfish=720,Seahorse=1450,Bettafish=1850,Turtle=2450,Shark=3150,Catfish=3100,Bass=3800,Salmon=4500,Swordfish=7800,Eel=14200,Seal=17200,Jellyfish=28800,Parrotfish=22100,["Mahi-Mahi"]=30400,Sunfish=48600,Tuna=55100,Squid=58300,Hammerhead=123000,Narwhal=154000,Shrimp=124000,Rockfish=253000,Slickhead=272000,Blobfish=547000,["Gulper Eel"]=634000,Anglerfish=864000,Whale=2160000,Telescopefish=385000,Spinyfish=405000,Fangtooth=435000,Macropinna=468000,Lizardfish=1280000,Hatchetfish=1390000,Snailfish=1510000,Whalefish=3600000,Crabfish=1920000,Polkafish=2060000,Cloudfish=2220000,Pebblefish=4800000,Rubyfish=5200000,Peeber=5650000,Mermaid=12000000}
local MUTATION_MULT={Normal=1,Silver=1.5,Gold=2,Rainbow=3,Frozen=1.8,Shocked=1.8,Chocolate=1.6,Infected=1.4,Fiery=1.4,Dry=1.4,Evil=1.4}
local function fishSellValue(n,m) return (FISH_BASE_PRICE[n] or 0)*(MUTATION_MULT[m or "Normal"] or 1) end

local FISH_RARITY_DB={Goldfish="Common",Butterflyfish="Rare",Piranha="Rare",Clownfish="Rare",["Blue Tang"]="Rare",Lionfish="Rare",Pufferfish="Epic",Koi="Epic",Stingray="Epic",Seahorse="Epic",Bettafish="Epic",Catfish="Epic",Bass="Epic",Salmon="Epic",Swordfish="Epic",Parrotfish="Epic",["Mahi-Mahi"]="Epic",Shrimp="Epic",Crabfish="Epic",Turtle="Legendary",Shark="Legendary",Eel="Legendary",Seal="Legendary",Sunfish="Legendary",Tuna="Legendary",Squid="Legendary",Rockfish="Legendary",Slickhead="Legendary",Telescopefish="Legendary",Spinyfish="Legendary",Fangtooth="Legendary",Macropinna="Legendary",Polkafish="Legendary",Cloudfish="Legendary",Jellyfish="Mythical",Hammerhead="Mythical",Narwhal="Mythical",Blobfish="Mythical",["Gulper Eel"]="Mythical",Anglerfish="Mythical",Lizardfish="Mythical",Hatchetfish="Mythical",Snailfish="Mythical",Pebblefish="Mythical",Rubyfish="Mythical",Whale="Secret",Whalefish="Secret",Peeber="Secret",Mermaid="Divine",Jandelfish="Group Reward",["Cake Fish"]="Daily",["Gift Fish"]="Daily",["Heart Fish"]="Daily",["Partybottle Fish"]="Daily",["Partyhat Fish"]="Daily",["Pinata Fish"]="Daily"}
local RARITY_STYLE={Common={color=10197915,emoji="⚪"},Rare={color=4886754,emoji="🔵"},Epic={color=9699539,emoji="🟣"},Legendary={color=16750848,emoji="🟠"},Mythical={color=16711680,emoji="🔴"},Secret={color=16776960,emoji="⭐"},Divine={color=16751001,emoji="✨"},["Group Reward"]={color=65280,emoji="🟢"},Daily={color=16711935,emoji="🎉"}}
local RARITY_RANK={Divine=1,Secret=2,Mythical=3,Legendary=4,Epic=5,Rare=6,Common=7,Daily=8,["Group Reward"]=9}
local function getRarityOf(n) return FISH_RARITY_DB[n] or "Unknown" end
local function getStyle(r) return RARITY_STYLE[r] or {color=5814783,emoji="🐟"} end

-- ══════════════════════════════════════════════
-- FILTER STATE
-- ══════════════════════════════════════════════
local FILTER_RARITIES  = {}   -- set; empty = no rarity filter (hunt all)
local FILTER_MUTATIONS = {}   -- set; empty = no mutation filter (hunt all)

local ALL_RARITIES  = {"Common","Rare","Epic","Legendary","Mythical","Secret","Divine"}
local ALL_MUTATIONS = {"Normal","Silver","Gold","Rainbow","Frozen","Shocked","Chocolate","Infected","Fiery","Dry","Evil"}

local function fishPassesFilter(fishName, mutationName)
    local rarity = getRarityOf(fishName)
    local rarityOk = (next(FILTER_RARITIES)==nil) or (FILTER_RARITIES[rarity]==true)
    local mutOk    = (next(FILTER_MUTATIONS)==nil) or (FILTER_MUTATIONS[mutationName or "Normal"]==true)
    return rarityOk and mutOk
end

-- ══════════════════════════════════════════════
-- WEBHOOK
-- ══════════════════════════════════════════════
local WebhookURL=""
local PingUserID=""
local httprequest=(syn and syn.request) or (http and http.request) or http_request or (fluxus and fluxus.request) or (request and request) or nil
local function sendWebhook(title,desc,color,ping)
    if WebhookURL=="" or not httprequest then return end
    local p={}; if ping and ping~="" then p["content"]=ping end
    p["embeds"]={{["title"]=title,["description"]=desc,["color"]=color or 5814783}}
    pcall(function() httprequest({Url=WebhookURL,Method="POST",Headers={["Content-Type"]="application/json"},Body=HttpService:JSONEncode(p)}) end)
end

-- ══════════════════════════════════════════════
-- REMOTES
-- ══════════════════════════════════════════════
local Network         = workspace:WaitForChild("Network",10)
local Packets         = ReplicatedStorage:FindFirstChild("Packets")
local SellInventoryPkt= Packets and Packets:FindFirstChild("SellInventory")
local CaughtFishEvent = Network and Network:FindFirstChild("CaughtFish-RemoteEvent")
local TeleportEvent   = Network and Network:FindFirstChild("Teleport-RemoteEvent")

-- ══════════════════════════════════════════════
-- CORE HELPERS
-- ══════════════════════════════════════════════
local function pressE()
    pcall(function()
        VirtualInputManager:SendKeyEvent(true,Enum.KeyCode.E,false,game)
        task.wait(0.08)
        VirtualInputManager:SendKeyEvent(false,Enum.KeyCode.E,false,game)
    end)
end
local function getPos(obj)
    if obj:IsA("BasePart") then return obj.Position end
    if obj:IsA("Model") then
        if obj.PrimaryPart then return obj.PrimaryPart.Position end
        local ok,cf=pcall(function() return obj:GetModelCFrame() end); if ok then return cf.Position end
    end
end
local function getMutation(obj)
    local a=obj:GetAttribute("Mutation") or obj:GetAttribute("Section") or obj:GetAttribute("Type") or obj:GetAttribute("Variant")
    if a then return tostring(a) end
    local mv=obj:FindFirstChild("Mutation") or obj:FindFirstChild("Section") or obj:FindFirstChild("Variant") or obj:FindFirstChild("Type")
    if mv and (mv:IsA("StringValue") or mv:IsA("IntValue")) then return tostring(mv.Value) end
    return "Normal"
end
local function getCoins()
    local ls=player:FindFirstChild("leaderstats")
    if ls then
        for _,n in ipairs({"Coins","Cash","Money","Gold","Gems"}) do
            local v=ls:FindFirstChild(n); if v then return v.Value end
        end
    end
    return 0
end
local function formatCash(n)
    if n>=1e9 then return string.format("%.1fB",n/1e9)
    elseif n>=1e6 then return string.format("%.1fM",n/1e6)
    elseif n>=1e3 then return string.format("%.1fK",n/1e3)
    else return tostring(math.floor(n)) end
end
local function countFishOwned(fishName)
    local count,nl=0,fishName:lower()
    for _,t in ipairs(player.Backpack:GetChildren()) do if t.Name:lower()==nl then count+=1 end end
    if character then
        for _,t in ipairs(character:GetChildren()) do
            if t:IsA("Tool") and t.Name:lower()==nl then count+=1 end
        end
    end
    return count
end
local function teleportToZone(zone)
    if TeleportEvent then pcall(function() TeleportEvent:FireServer(zone) end); task.wait(1.5) end
end
local function findFishInWorkspace(fishName)
    if not hrp then return nil end
    local nl,best,bd=fishName:lower(),nil,math.huge
    for _,obj in ipairs(workspace:GetDescendants()) do
        if obj.Name:lower()==nl and obj.Parent and (obj:IsA("Model") or obj:IsA("BasePart")) then
            local pos=getPos(obj)
            if pos then local d=(hrp.Position-pos).Magnitude; if d<bd then best,bd=obj,d end end
        end
    end
    return best
end

-- ══════════════════════════════════════════════
-- REBIRTH DETECTION — reads leaderstats "Rebirths"
-- ══════════════════════════════════════════════
local function getLeaderstatRebirth()
    local ls=player:FindFirstChild("leaderstats")
    if ls then
        for _,name in ipairs({"Rebirths","Rebirth","rebirth","rebirths","ReBirth","RebirthCount","Prestige"}) do
            local v=ls:FindFirstChild(name)
            if v and (v:IsA("IntValue") or v:IsA("NumberValue")) then
                return math.floor(v.Value)
            end
        end
    end
    return nil
end

local function detectCurrentRebirth()
    local lsr=getLeaderstatRebirth()
    if lsr~=nil then
        if lsr>=MAX_REBIRTHS then return MAX_REBIRTHS+1 end
        return lsr+1
    end
    -- Fallback: fish+cash check
    for i,rb in ipairs(REBIRTHS) do
        local ok=getCoins()>=rb.cash
        for _,req in ipairs(rb.fish) do if countFishOwned(req.name)<req.amount then ok=false end end
        if not ok then return i end
    end
    return MAX_REBIRTHS+1
end

local TARGET_COUNT=30
local function updateTargetCount()
    local lsr=getLeaderstatRebirth()
    local completed= lsr~=nil and lsr or math.max(0,detectCurrentRebirth()-1)
    completed=math.max(0,math.min(completed,MAX_REBIRTHS))
    TARGET_COUNT = completed==0 and 30 or REBIRTHS[completed].maxFish
end

-- ══════════════════════════════════════════════
-- ZONE/FISH TABLES
-- ══════════════════════════════════════════════
local ZONE_TO_FISH={
    SunlightZone={"Goldfish","Butterflyfish","Piranha","Pufferfish","Koi","Stingray"},
    CoralReef={"Clownfish","Blue Tang","Lionfish","Seahorse","Bettafish","Turtle","Shark"},
    TwilightZone={"Bass","Salmon","Catfish","Swordfish","Eel","Seal","Jellyfish"},
    DeepOcean={"Mahi-Mahi","Parrotfish","Sunfish","Tuna","Squid","Hammerhead","Narwhal"},
    TheDeepDark={"Shrimp","Rockfish","Slickhead","Gulper Eel","Blobfish","Anglerfish","Whale"},
    TheTrenches={"Telescopefish","Spinyfish","Fangtooth","Macropinna","Lizardfish","Hatchetfish","Snailfish","Whalefish"},
    Atlantis={"Cloudfish","Polkafish","Crabfish","Pebblefish","Rubyfish","Peeber","Mermaid"},
}
local SECRET_FISH={whale=true,whalefish=true,peeber=true,mermaid=true}
local ATLANTIS_SET={}
for _,n in ipairs(ZONE_TO_FISH.Atlantis) do ATLANTIS_SET[n:lower()]=true end
local POSITIONS={Atlantis=Vector3.new(-1889.31,-6.792,-1418.809),SURFACE=Vector3.new(-1930.041,2532.679,-1421.661)}

local running=false
local collected=0
local runLog={}
local indexTargets={}
local indexPos=1

-- Ghost blacklist: objects that failed verification get added here
-- so findBestAtlantisFish skips them instead of retrying forever
local ghostBlacklist={}  -- set of object references

-- Oxygen dive timer (100s dive limit, sell then redive)
local OXYGEN_LIMIT=100  -- seconds before forced surface+sell
local diveStartTime=0

-- ══════════════════════════════════════════════
-- SECRET SCANNER
-- ══════════════════════════════════════════════
local pinged={}
task.spawn(function()
    while true do
        task.wait(3)
        if WebhookURL=="" then continue end
        for _,obj in ipairs(workspace:GetDescendants()) do
            local nl=obj.Name:lower()
            if SECRET_FISH[nl] and obj.Parent and (obj:IsA("Model") or obj:IsA("BasePart")) then
                local uid=tostring(obj)
                if not pinged[uid] then
                    pinged[uid]=true
                    local r=getRarityOf(obj.Name); local s=getStyle(r)
                    local pg=PingUserID~="" and ("<@"..PingUserID..">") or ""
                    sendWebhook(s.emoji.." SECRET SPOTTED: "..obj.Name,"**"..obj.Name.."** ("..r..") just spawned!",s.color,pg)
                end
            end
        end
    end
end)

-- ══════════════════════════════════════════════
-- SELL
-- ══════════════════════════════════════════════
local function fireSellPacket()
    if SellInventoryPkt then
        pcall(function()
            if SellInventoryPkt:IsA("RemoteEvent") then SellInventoryPkt:FireServer(player)
            elseif SellInventoryPkt:IsA("RemoteFunction") then SellInventoryPkt:InvokeServer(player) end
        end); task.wait(0.3)
    end
    if Network then
        for _,r in ipairs(Network:GetChildren()) do
            if r.Name:lower():find("sell") then
                pcall(function()
                    if r:IsA("RemoteEvent") then r:FireServer()
                    elseif r:IsA("RemoteFunction") then r:InvokeServer() end
                end)
            end
        end
    end
end
local function realClick(btn)
    local ok=pcall(function() firebutton(btn,"") end)
    if not ok then ok=pcall(function() firebutton(btn) end) end
    if ok then return end
    local abs,sz=btn.AbsolutePosition,btn.AbsoluteSize
    local cx,cy=abs.X+sz.X/2,abs.Y+sz.Y/2
    VirtualInputManager:SendMouseMoveEvent(cx,cy,game); task.wait(0.05)
    VirtualInputManager:SendMouseButtonEvent(cx,cy,0,true,game,1); task.wait(0.08)
    VirtualInputManager:SendMouseButtonEvent(cx,cy,0,false,game,1)
end
local function clickSellButton()
    local pGui=player:FindFirstChild("PlayerGui"); if not pGui then return false end
    local cands={}
    for _,sc in ipairs(pGui:GetChildren()) do
        if sc:IsA("ScreenGui") and sc.Enabled and sc.Name~="AtlantisBot" then
            for _,obj in ipairs(sc:GetDescendants()) do
                if obj:IsA("TextButton") and obj.Visible and obj.AbsoluteSize.X>60 and obj.AbsoluteSize.Y>12 then
                    local pl=obj.Text:gsub("<[^>]+>",""):gsub("%s+",""):lower()
                    if pl~="" and not pl:find("nevermind") and not pl:find("cancel") and not pl:find("close") then
                        table.insert(cands,{btn=obj,y=obj.AbsolutePosition.Y,text=pl})
                    end
                end
            end
        end
    end
    if #cands==0 then return false end
    table.sort(cands,function(a,b) return a.y<b.y end)
    for _,c in ipairs(cands) do if c.text:find("sell") then realClick(c.btn); task.wait(0.3); return true end end
    realClick(cands[1].btn); task.wait(0.3); return true
end

local function findBestAtlantisFish()
    if not hrp then return nil,nil,nil end
    local best,bestName,bestMut,bestScore=nil,nil,nil,-math.huge
    for _,obj in ipairs(workspace:GetDescendants()) do
        -- Skip any object that has been ghost-blacklisted this dive
        if not ghostBlacklist[obj] then
            local nl=obj.Name:lower()
            if ATLANTIS_SET[nl] and (obj:IsA("Model") or obj:IsA("BasePart")) then
                local pos=getPos(obj)
                if pos then
                    local mut=getMutation(obj)
                    if fishPassesFilter(obj.Name,mut) then
                        local sellVal=fishSellValue(obj.Name,mut)
                        local dist=(hrp.Position-pos).Magnitude
                        local bonus=hasInIndex(obj.Name,mut) and 0 or 5000000
                        local score=sellVal+bonus-dist*0.5
                        if score>bestScore then best,bestName,bestMut,bestScore=obj,obj.Name,mut,score end
                    end
                end
            end
        end
    end
    return best,bestName,bestMut
end

local function performSell(setStatus,logOverride)
    local log=logOverride or runLog
    setStatus("Surfacing...")
    if TeleportEvent then
        pcall(function() TeleportEvent:FireServer("Surface") end); task.wait(0.5)
        pcall(function() TeleportEvent:FireServer("Lobby") end);   task.wait(0.5)
        pcall(function() TeleportEvent:FireServer("Shop") end);    task.wait(0.5)
    end
    if hrp then hrp.CFrame=CFrame.new(POSITIONS.SURFACE); hrp.AssemblyLinearVelocity=Vector3.zero end
    task.wait(1.5)
    local sold=false
    for i=1,5 do
        setStatus("Sell NPC ("..i..")...")
        pressE(); task.wait(1.2)
        if clickSellButton() then task.wait(0.5); fireSellPacket(); sold=true; break end
        if hrp then hrp.CFrame=CFrame.new(POSITIONS.SURFACE+Vector3.new(math.random(-2,2),0,math.random(-2,2))) end
        task.wait(0.8)
    end
    if not sold then fireSellPacket() end; task.wait(0.5)
    if #log>0 and WebhookURL~="" then
        local groups={}
        for _,name in ipairs(log) do local r=getRarityOf(name); groups[r]=groups[r] or {}; table.insert(groups[r],name) end
        local order={"Divine","Secret","Mythical","Legendary","Epic","Rare","Common","Daily","Group Reward","Unknown"}
        local lines={"**Caught: "..#log.." fish**\n"}
        for _,rarity in ipairs(order) do
            if groups[rarity] then
                local s=getStyle(rarity); local counts={}
                for _,n in ipairs(groups[rarity]) do counts[n]=(counts[n] or 0)+1 end
                local parts={}
                for n,cnt in pairs(counts) do table.insert(parts,cnt>1 and (n.." x"..cnt) or n) end
                table.insert(lines,s.emoji.." **"..rarity.."**: "..table.concat(parts,", "))
            end
        end
        local coins=getCoins()
        local extra=coins and ("\n\n💵 **Balance: "..tostring(coins).."**") or ""
        local hasSpecial=groups["Secret"] or groups["Divine"]
        local pg=(PingUserID~="" and hasSpecial) and ("<@"..PingUserID..">") or ""
        sendWebhook("Catch Sold",table.concat(lines,"\n")..extra,4473924,pg)
    end
    setStatus("Sold.")
end

local function collectFish(obj,name,mut,setStatus)
    local pos=getPos(obj); if not pos or not hrp then return false end
    local countBefore=countFishOwned(name)
    hrp.AssemblyLinearVelocity=Vector3.zero
    hrp.CFrame=CFrame.new(pos+Vector3.new(0,2,0)); task.wait(0.1)
    if CaughtFishEvent then
        pcall(function()
            CaughtFishEvent:FireServer(obj)
            if obj:FindFirstChild("TouchInterest") then firetouchinterest(hrp,obj,0); firetouchinterest(hrp,obj,1) end
        end)
    end
    pressE()
    local confirmed=false
    for _=1,6 do
        task.wait(0.1)
        if countFishOwned(name)>countBefore or not obj.Parent then confirmed=true; break end
    end
    if not confirmed then
        -- Blacklist this specific object so the bot moves on to the next fish
        ghostBlacklist[obj]=true
        return false
    end
    collected+=1; table.insert(runLog,name)
    local r=getRarityOf(name)
    if (r=="Secret" or r=="Divine") and WebhookURL~="" then
        local s=getStyle(r); local pg=PingUserID~="" and ("<@"..PingUserID..">") or ""
        sendWebhook(s.emoji.." "..r:upper().." CAUGHT!","**"..name.."** ("..r..") caught! 🎉",s.color,pg)
    end
    local mutStr=(mut and mut~="Normal") and (" ["..mut.."]") or ""
    setStatus(getStyle(r).emoji.."  "..name..mutStr.."  ["..collected.."/"..TARGET_COUNT.."]")
    return true
end

-- ══════════════════════════════════════════════════════════════════════
-- GUI
-- ══════════════════════════════════════════════════════════════════════
for _,loc in ipairs({player.PlayerGui,game.CoreGui}) do
    pcall(function() if loc:FindFirstChild("AtlantisBot") then loc.AtlantisBot:Destroy() end end)
end
local gui=Instance.new("ScreenGui",game.CoreGui)
gui.Name="AtlantisBot"; gui.ResetOnSpawn=false; gui.DisplayOrder=999

local C={
    BASE  =Color3.fromRGB(13,17,28),   SIDEBAR=Color3.fromRGB(16,21,36),
    CARD  =Color3.fromRGB(20,27,45),   CARD2  =Color3.fromRGB(25,33,54),
    BORDER=Color3.fromRGB(35,46,72),   DIM    =Color3.fromRGB(60,78,115),
    MID   =Color3.fromRGB(110,130,175),LIGHT  =Color3.fromRGB(175,190,220),
    WHITE =Color3.fromRGB(235,240,255),ACCENT =Color3.fromRGB(90,140,255),
    GREEN =Color3.fromRGB(70,210,130), RED    =Color3.fromRGB(220,70,70),
    AMBER =Color3.fromRGB(225,175,50), PURPLE =Color3.fromRGB(150,90,255),
}

local TW,TH,SBW=760,460,158

local root=Instance.new("Frame",gui)
root.Size=UDim2.new(0,TW,0,TH); root.Position=UDim2.new(0.5,-TW/2,0.5,-TH/2)
root.BackgroundColor3=C.BASE; root.BorderSizePixel=0; root.Active=true; root.Draggable=true
Instance.new("UICorner",root).CornerRadius=UDim.new(0,14)
Instance.new("UIStroke",root).Color=C.BORDER

local bgImage=Instance.new("ImageLabel",root)
bgImage.Size=UDim2.new(1,0,1,0); bgImage.Position=UDim2.new(0,0,0,0)
bgImage.BackgroundTransparency=1
bgImage.Image="rbxassetid://126009508271144"
bgImage.ScaleType=Enum.ScaleType.Crop
bgImage.ImageTransparency=0.3; bgImage.ZIndex=0
Instance.new("UICorner",bgImage).CornerRadius=UDim.new(0,14)

-- SIDEBAR
local sb=Instance.new("Frame",root)
sb.Size=UDim2.new(0,SBW,1,0); sb.BackgroundColor3=C.SIDEBAR
sb.BorderSizePixel=0; sb.BackgroundTransparency=0.1
Instance.new("UICorner",sb).CornerRadius=UDim.new(0,14)
local sbp=Instance.new("Frame",sb)
sbp.Size=UDim2.new(0,14,1,0); sbp.Position=UDim2.new(1,-14,0,0)
sbp.BackgroundColor3=C.SIDEBAR; sbp.BorderSizePixel=0; sbp.BackgroundTransparency=0.1

local lf=Instance.new("Frame",sb); lf.Size=UDim2.new(1,0,0,52); lf.BackgroundTransparency=1
local ld=Instance.new("Frame",lf); ld.Size=UDim2.new(0,30,0,30); ld.Position=UDim2.new(0,12,0,11)
ld.BackgroundColor3=C.ACCENT; ld.BorderSizePixel=0; Instance.new("UICorner",ld).CornerRadius=UDim.new(0,8)
local li=Instance.new("TextLabel",ld); li.Size=UDim2.new(1,0,1,0); li.BackgroundTransparency=1; li.Text="🎣"; li.TextScaled=true; li.Font=Enum.Font.GothamBold
local lt=Instance.new("TextLabel",lf); lt.Size=UDim2.new(1,-52,0,18); lt.Position=UDim2.new(0,50,0,10)
lt.BackgroundTransparency=1; lt.Text="Atlantis Bot"; lt.TextColor3=C.WHITE; lt.Font=Enum.Font.GothamBold; lt.TextSize=13; lt.TextXAlignment=Enum.TextXAlignment.Left
local ls2=Instance.new("TextLabel",lf); ls2.Size=UDim2.new(1,-52,0,12); ls2.Position=UDim2.new(0,50,0,30)
ls2.BackgroundTransparency=1; ls2.Text="v10 Dashboard"; ls2.TextColor3=C.DIM; ls2.Font=Enum.Font.Gotham; ls2.TextSize=9; ls2.TextXAlignment=Enum.TextXAlignment.Left
local sdv=Instance.new("Frame",sb); sdv.Size=UDim2.new(1,-20,0,1); sdv.Position=UDim2.new(0,10,0,52); sdv.BackgroundColor3=C.BORDER; sdv.BorderSizePixel=0

local NAV={{icon="🌊",label="Farm",id="farm"},{icon="🎯",label="Filter",id="filter"},{icon="📋",label="Index",id="index"},{icon="⚡",label="Rebirth",id="rebirth"}}
local navBtns={}
for i,item in ipairs(NAV) do
    local btn=Instance.new("TextButton",sb)
    btn.Size=UDim2.new(1,-16,0,34); btn.Position=UDim2.new(0,8,0,60+(i-1)*40)
    btn.BackgroundColor3=C.CARD2; btn.BackgroundTransparency=1; btn.Text=""; btn.BorderSizePixel=0
    Instance.new("UICorner",btn).CornerRadius=UDim.new(0,8)
    local ic=Instance.new("TextLabel",btn); ic.Size=UDim2.new(0,22,1,0); ic.Position=UDim2.new(0,8,0,0)
    ic.BackgroundTransparency=1; ic.Text=item.icon; ic.TextSize=14; ic.Font=Enum.Font.GothamBold; ic.TextXAlignment=Enum.TextXAlignment.Center
    local nl=Instance.new("TextLabel",btn); nl.Size=UDim2.new(1,-38,1,0); nl.Position=UDim2.new(0,34,0,0)
    nl.BackgroundTransparency=1; nl.Text=item.label; nl.TextColor3=C.MID; nl.Font=Enum.Font.Gotham; nl.TextSize=12; nl.TextXAlignment=Enum.TextXAlignment.Left
    local dot=Instance.new("Frame",btn); dot.Size=UDim2.new(0,6,0,6); dot.Position=UDim2.new(1,-12,0.5,-3)
    dot.BackgroundColor3=C.DIM; dot.BorderSizePixel=0; Instance.new("UICorner",dot).CornerRadius=UDim.new(1,0)
    navBtns[item.id]={btn=btn,lbl=nl,dot=dot}
end

local sbf=Instance.new("Frame",sb); sbf.Size=UDim2.new(1,-16,0,64); sbf.Position=UDim2.new(0,8,1,-72)
sbf.BackgroundColor3=C.CARD; sbf.BorderSizePixel=0
Instance.new("UICorner",sbf).CornerRadius=UDim.new(0,8); Instance.new("UIStroke",sbf).Color=C.BORDER
local sbt=Instance.new("TextLabel",sbf); sbt.Size=UDim2.new(1,-8,0,11); sbt.Position=UDim2.new(0,8,0,5)
sbt.BackgroundTransparency=1; sbt.Text="BALANCE"; sbt.TextColor3=C.DIM; sbt.Font=Enum.Font.GothamBold; sbt.TextSize=8; sbt.TextXAlignment=Enum.TextXAlignment.Left
local sbv=Instance.new("TextLabel",sbf); sbv.Size=UDim2.new(1,-8,0,18); sbv.Position=UDim2.new(0,8,0,17)
sbv.BackgroundTransparency=1; sbv.Text="—"; sbv.TextColor3=C.WHITE; sbv.Font=Enum.Font.GothamBold; sbv.TextSize=15; sbv.TextXAlignment=Enum.TextXAlignment.Left
local sbrT=Instance.new("TextLabel",sbf); sbrT.Size=UDim2.new(1,-8,0,11); sbrT.Position=UDim2.new(0,8,0,37)
sbrT.BackgroundTransparency=1; sbrT.Text="REBIRTH"; sbrT.TextColor3=C.DIM; sbrT.Font=Enum.Font.GothamBold; sbrT.TextSize=8; sbrT.TextXAlignment=Enum.TextXAlignment.Left
local sbrV=Instance.new("TextLabel",sbf); sbrV.Size=UDim2.new(1,-8,0,16); sbrV.Position=UDim2.new(0,8,0,49)
sbrV.BackgroundTransparency=1; sbrV.Text="—"; sbrV.TextColor3=C.ACCENT; sbrV.Font=Enum.Font.GothamBold; sbrV.TextSize=12; sbrV.TextXAlignment=Enum.TextXAlignment.Left

-- CONTENT
local ct=Instance.new("Frame",root); ct.Size=UDim2.new(1,-SBW,1,0); ct.Position=UDim2.new(0,SBW,0,0); ct.BackgroundTransparency=1; ct.BorderSizePixel=0
local tb=Instance.new("Frame",ct); tb.Size=UDim2.new(1,0,0,50); tb.BackgroundTransparency=1
local ptl=Instance.new("TextLabel",tb); ptl.Size=UDim2.new(0.5,0,1,0); ptl.Position=UDim2.new(0,16,0,0)
ptl.BackgroundTransparency=1; ptl.Text="Farm"; ptl.TextColor3=C.WHITE; ptl.Font=Enum.Font.GothamBold; ptl.TextSize=18; ptl.TextXAlignment=Enum.TextXAlignment.Left
local spill=Instance.new("Frame",tb); spill.Size=UDim2.new(0,145,0,26); spill.Position=UDim2.new(1,-155,0.5,-13)
spill.BackgroundColor3=C.CARD; spill.BorderSizePixel=0; Instance.new("UICorner",spill).CornerRadius=UDim.new(0,13); Instance.new("UIStroke",spill).Color=C.BORDER
local pdot=Instance.new("Frame",spill); pdot.Size=UDim2.new(0,7,0,7); pdot.Position=UDim2.new(0,9,0.5,-3.5)
pdot.BackgroundColor3=C.DIM; pdot.BorderSizePixel=0; Instance.new("UICorner",pdot).CornerRadius=UDim.new(1,0)
local ptxt=Instance.new("TextLabel",spill); ptxt.Size=UDim2.new(1,-22,1,0); ptxt.Position=UDim2.new(0,20,0,0)
ptxt.BackgroundTransparency=1; ptxt.Text="Idle"; ptxt.TextColor3=C.MID; ptxt.Font=Enum.Font.Gotham; ptxt.TextSize=11
ptxt.TextXAlignment=Enum.TextXAlignment.Left; ptxt.TextTruncate=Enum.TextTruncate.AtEnd
local tdv=Instance.new("Frame",ct); tdv.Size=UDim2.new(1,-16,0,1); tdv.Position=UDim2.new(0,8,0,50); tdv.BackgroundColor3=C.BORDER; tdv.BorderSizePixel=0

local CONT_Y=58
local tabF={}
for _,id in ipairs({"farm","filter","index","rebirth"}) do
    local f=Instance.new("Frame",ct)
    f.Size=UDim2.new(1,0,1,-CONT_Y); f.Position=UDim2.new(0,0,0,CONT_Y)
    f.BackgroundTransparency=1; f.Visible=false; tabF[id]=f
end

-- UI helpers
local CW=TW-SBW-32
local function mkCard(p,x,y,w,h,col)
    local f=Instance.new("Frame",p); f.Size=UDim2.new(0,w,0,h); f.Position=UDim2.new(0,x,0,y)
    f.BackgroundColor3=col or C.CARD; f.BorderSizePixel=0
    Instance.new("UICorner",f).CornerRadius=UDim.new(0,10)
    Instance.new("UIStroke",f).Color=C.BORDER; return f
end
local function mkLbl(p,txt,x,y,w,h,sz,col,fnt,ax)
    local l=Instance.new("TextLabel",p); l.Size=UDim2.new(0,w,0,h); l.Position=UDim2.new(0,x,0,y)
    l.BackgroundTransparency=1; l.Text=txt; l.TextColor3=col or C.MID; l.Font=fnt or Enum.Font.Gotham
    l.TextSize=sz or 11; l.TextXAlignment=ax or Enum.TextXAlignment.Left
    l.TextWrapped=true; l.TextTruncate=Enum.TextTruncate.AtEnd; return l
end
local function mkInp(p,y,lbl,ph)
    local w=CW
    local ll=Instance.new("TextLabel",p); ll.Size=UDim2.new(0,w,0,10); ll.Position=UDim2.new(0,16,0,y)
    ll.BackgroundTransparency=1; ll.Text=lbl; ll.TextColor3=C.DIM; ll.Font=Enum.Font.GothamBold; ll.TextSize=8; ll.TextXAlignment=Enum.TextXAlignment.Left
    local bg=Instance.new("Frame",p); bg.Size=UDim2.new(0,w,0,28); bg.Position=UDim2.new(0,16,0,y+11)
    bg.BackgroundColor3=C.CARD2; bg.BorderSizePixel=0; Instance.new("UICorner",bg).CornerRadius=UDim.new(0,6)
    local bgs=Instance.new("UIStroke",bg); bgs.Color=C.BORDER; bgs.Thickness=1
    local box=Instance.new("TextBox",bg); box.Size=UDim2.new(1,-10,1,0); box.Position=UDim2.new(0,6,0,0)
    box.BackgroundTransparency=1; box.PlaceholderText=ph; box.PlaceholderColor3=C.DIM; box.Text=""; box.TextColor3=C.WHITE
    box.Font=Enum.Font.Gotham; box.TextSize=11; box.TextXAlignment=Enum.TextXAlignment.Left; box.ClearTextOnFocus=false
    box.Focused:Connect(function() bgs.Color=C.ACCENT end)
    box.FocusLost:Connect(function() bgs.Color=C.BORDER end)
    return box
end
-- Plain button (no hover state fighting toggle colors)
local function mkBtn(p,txt,col,tc,x,y,w,h,sz)
    local btn=Instance.new("TextButton",p)
    btn.Size=UDim2.new(0,w,0,h); btn.Position=UDim2.new(0,x,0,y)
    btn.BackgroundColor3=col; btn.Text=txt; btn.TextColor3=tc or C.WHITE
    btn.Font=Enum.Font.GothamBold; btn.TextSize=sz or 12; btn.BorderSizePixel=0
    Instance.new("UICorner",btn).CornerRadius=UDim.new(0,8)
    Instance.new("UIStroke",btn).Color=C.BORDER
    -- Simple hover: just dim/brighten slightly, doesn't fight external color sets
    btn.MouseEnter:Connect(function()
        TweenService:Create(btn,TweenInfo.new(0.1),{BackgroundColor3=btn.BackgroundColor3:Lerp(Color3.new(1,1,1),0.12)}):Play()
    end)
    btn.MouseLeave:Connect(function()
        -- do nothing here — toggle buttons manage their own color
    end)
    return btn
end
local function mkBar(p,x,y,w,h,fc)
    local tr=Instance.new("Frame",p); tr.Size=UDim2.new(0,w,0,h); tr.Position=UDim2.new(0,x,0,y)
    tr.BackgroundColor3=C.BORDER; tr.BorderSizePixel=0; Instance.new("UICorner",tr).CornerRadius=UDim.new(1,0)
    local fi=Instance.new("Frame",tr); fi.Size=UDim2.new(0,0,1,0); fi.BackgroundColor3=fc or C.ACCENT; fi.BorderSizePixel=0
    Instance.new("UICorner",fi).CornerRadius=UDim.new(1,0); return fi,tr
end
local function setBar(fi,pct,col)
    TweenService:Create(fi,TweenInfo.new(0.3,Enum.EasingStyle.Quad),{Size=UDim2.new(pct,0,1,0)}):Play()
    if col then fi.BackgroundColor3=col end
end

-- ══════════════════════════════════════════════
-- TOGGLE BUTTON FACTORY
-- Creates a self-managing toggle that knows its ON/OFF colors
-- and applies them cleanly without hover tween fighting
-- ══════════════════════════════════════════════
local function mkToggle(parent, label, offCol, onCol, offTc, onTc, x, y, w, h, sz)
    local btn=Instance.new("TextButton",parent)
    btn.Size=UDim2.new(0,w,0,h); btn.Position=UDim2.new(0,x,0,y)
    btn.BackgroundColor3=offCol; btn.TextColor3=offTc or C.MID
    btn.Text=label; btn.Font=Enum.Font.GothamBold; btn.TextSize=sz or 11
    btn.BorderSizePixel=0; btn.AutoButtonColor=false  -- KEY: disable Roblox's own color flicker
    Instance.new("UICorner",btn).CornerRadius=UDim.new(0,7)
    local stroke=Instance.new("UIStroke",btn); stroke.Color=C.BORDER; stroke.Thickness=1

    local state=false
    local function applyState()
        if state then
            TweenService:Create(btn,TweenInfo.new(0.12),{BackgroundColor3=onCol}):Play()
            btn.TextColor3=onTc or C.BASE
            stroke.Color=onCol
        else
            TweenService:Create(btn,TweenInfo.new(0.12),{BackgroundColor3=offCol}):Play()
            btn.TextColor3=offTc or C.MID
            stroke.Color=C.BORDER
        end
    end

    local api={}
    api.btn=btn
    api.isOn=function() return state end
    api.setOn=function(v) state=v; applyState() end
    api.toggle=function() state=not state; applyState(); return state end

    btn.MouseButton1Click:Connect(function() api.toggle() end)
    return api
end

-- Log system
local logLabels,logBuf={},{}
local function setStatus(msg,col)
    ptxt.Text=msg:sub(1,24); ptxt.TextColor3=col or C.MID; pdot.BackgroundColor3=col or C.DIM
    table.insert(logBuf,1,msg); if #logBuf>5 then table.remove(logBuf) end
    for i,ll in ipairs(logLabels) do
        ll.Text=logBuf[i] or ""; ll.TextColor3=i==1 and C.LIGHT or C.DIM
    end
end

local function switchTab(id)
    ptl.Text=id:sub(1,1):upper()..id:sub(2)
    for tid,f in pairs(tabF) do f.Visible=(tid==id) end
    for nid,nb in pairs(navBtns) do
        if nid==id then
            nb.btn.BackgroundTransparency=0; nb.btn.BackgroundColor3=C.CARD2
            nb.lbl.TextColor3=C.WHITE; nb.dot.BackgroundColor3=C.ACCENT
        else
            nb.btn.BackgroundTransparency=1; nb.lbl.TextColor3=C.MID; nb.dot.BackgroundColor3=C.DIM
        end
    end
end
for id,nb in pairs(navBtns) do
    nb.btn.MouseButton1Click:Connect(function() switchTab(id) end)
end

-- ══════════════════════════════════════════════
-- FARM TAB
-- ══════════════════════════════════════════════
local FP=tabF["farm"]
local whBox  =mkInp(FP,8, "WEBHOOK URL","https://discord.com/api/webhooks/...")
local pingBox=mkInp(FP,52,"PING USER ID","Discord ID for Secret/Divine pings")
whBox.FocusLost:Connect(function()
    WebhookURL=whBox.Text~="" and whBox.Text or ""
    if WebhookURL~="" then sendWebhook("Connected","Atlantis Bot v10 Dashboard.",4473924) end
end)
pingBox.FocusLost:Connect(function() PingUserID=pingBox.Text~="" and pingBox.Text or "" end)

local bw3=math.floor((CW-20)/3)
local statVals={}
local statDefs={{"FISH CAUGHT","0/30",C.ACCENT},{"LAST CAUGHT","—",C.PURPLE},{"LOOP","OFF",C.AMBER}}
for i=1,3 do
    local sd=statDefs[i]
    local sc=mkCard(FP,16+(i-1)*(bw3+10),100,bw3,58)
    local strip=Instance.new("Frame",sc); strip.Size=UDim2.new(1,0,0,2); strip.BackgroundColor3=sd[3]; strip.BorderSizePixel=0
    Instance.new("UICorner",strip).CornerRadius=UDim.new(0,10)
    local sp=Instance.new("Frame",strip); sp.Size=UDim2.new(1,0,0.5,0); sp.Position=UDim2.new(0,0,0.5,0); sp.BackgroundColor3=sd[3]; sp.BorderSizePixel=0
    mkLbl(sc,sd[1],10,8,bw3-20,12,8,C.DIM,Enum.Font.GothamBold)
    statVals[i]=mkLbl(sc,sd[2],10,24,bw3-20,22,15,sd[3],Enum.Font.GothamBold)
end

local progCard=mkCard(FP,16,168,CW,52)
mkLbl(progCard,"RUN PROGRESS",12,8,120,11,8,C.DIM,Enum.Font.GothamBold)
local maxFishLabel=mkLbl(progCard,"MAX: 30",CW-80,8,72,11,8,C.GREEN,Enum.Font.GothamBold,Enum.TextXAlignment.Right)
local barf,bart=mkBar(progCard,12,24,CW-60,5)
bart.Size=UDim2.new(0,CW-60,0,5)
local barPct  =mkLbl(progCard,"0%",CW-44,20,40,14,10,C.MID,Enum.Font.Gotham,Enum.TextXAlignment.Right)
local barCount=mkLbl(progCard,"0/30",12,33,200,12,9,C.DIM,Enum.Font.Gotham)
local function updateBar(count)
    local pct=math.clamp(count/TARGET_COUNT,0,1)
    setBar(barf,pct,pct>=1 and C.GREEN or C.ACCENT)
    barPct.Text=math.floor(pct*100).."%"
    barCount.Text=count.." / "..TARGET_COUNT
    statVals[1].Text=count.."/"..TARGET_COUNT
    maxFishLabel.Text="MAX: "..TARGET_COUNT
end

local logCard=mkCard(FP,16,230,CW,88)
mkLbl(logCard,"ACTIVITY LOG",12,8,200,11,8,C.DIM,Enum.Font.GothamBold)
for i=1,4 do
    local ll=mkLbl(logCard,"",12,22+(i-1)*16,CW-24,14,10,i==1 and C.LIGHT or C.DIM)
    ll.TextTruncate=Enum.TextTruncate.AtEnd; logLabels[i]=ll
end

local bw2=math.floor((CW-32-8)/3)
local startBtn=mkBtn(FP,"▶  Start Farm",C.ACCENT,C.WHITE,16,326,bw2,36)
local loopBtn =mkBtn(FP,"↺  Loop OFF",C.CARD2,C.MID,16+bw2+4,326,bw2,36)
local stopBtn =mkBtn(FP,"■  Stop",C.CARD2,C.MID,16+bw2*2+8,326,bw2,36)
local looping=false

-- ══════════════════════════════════════════════
-- FILTER TAB  🎯
-- ══════════════════════════════════════════════
local FTR=tabF["filter"]

-- Colors for each rarity and mutation toggle
local RARITY_ON_COL={
    Common   =Color3.fromRGB(130,130,130),
    Rare     =Color3.fromRGB(60,120,210),
    Epic     =Color3.fromRGB(140,60,200),
    Legendary=Color3.fromRGB(210,130,0),
    Mythical =Color3.fromRGB(200,40,40),
    Secret   =Color3.fromRGB(200,170,0),
    Divine   =Color3.fromRGB(220,110,30),
}
local MUT_ON_COL={
    Normal   =Color3.fromRGB(100,100,100),
    Silver   =Color3.fromRGB(160,160,175),
    Gold     =Color3.fromRGB(190,155,0),
    Rainbow  =Color3.fromRGB(200,60,160),
    Frozen   =Color3.fromRGB(50,160,220),
    Shocked  =Color3.fromRGB(200,190,20),
    Chocolate=Color3.fromRGB(110,65,25),
    Infected =Color3.fromRGB(60,170,40),
    Fiery    =Color3.fromRGB(210,70,10),
    Dry      =Color3.fromRGB(160,120,60),
    Evil     =Color3.fromRGB(150,20,160),
}
local RARITY_EMOJI={Common="⚪",Rare="🔵",Epic="🟣",Legendary="🟠",Mythical="🔴",Secret="⭐",Divine="✨"}
local MUT_EMOJI={Normal="◻",Silver="◈",Gold="✦",Rainbow="◈",Frozen="❄",Shocked="⚡",Chocolate="◈",Infected="☣",Fiery="🔥",Dry="◈",Evil="👁"}

-- RARITY section
mkLbl(FTR,"RARITY FILTER",16,8,CW,12,9,C.DIM,Enum.Font.GothamBold)
mkLbl(FTR,"Highlighted = will hunt. Empty = hunt ALL rarities.",16,22,CW,12,9,C.DIM)

local rarityToggles={}  -- key=rarity, value=toggle api
local rBtnW=math.floor((CW-16-6*5)/7)
for i,r in ipairs(ALL_RARITIES) do
    local emoji=RARITY_EMOJI[r] or ""
    local onCol=RARITY_ON_COL[r] or C.ACCENT
    local toggle=mkToggle(FTR,emoji.." "..r,C.CARD2,onCol,C.DIM,C.WHITE,16+(i-1)*(rBtnW+5),36,rBtnW,30,10)
    rarityToggles[r]=toggle
    -- wire toggle click to update FILTER_RARITIES
    toggle.btn.MouseButton1Click:Connect(function()
        -- toggle() already called inside mkToggle's MouseButton1Click
        -- but we connect AFTER so the state is already flipped
        if toggle.isOn() then FILTER_RARITIES[r]=true else FILTER_RARITIES[r]=nil end
        -- update summary (called below after all wiring)
    end)
end

-- Auto-detect best rarities button
local autoRarBtn=mkBtn(FTR,"⚡ Auto: Best Value Rarities",C.PURPLE,C.WHITE,16,74,math.floor(CW/2)-4,24,10)
autoRarBtn.MouseButton1Click:Connect(function()
    -- Select Mythical, Secret, Divine (highest value worth hunting)
    FILTER_RARITIES={}
    local bestRarities={"Mythical","Secret","Divine"}
    for _,r in ipairs(ALL_RARITIES) do
        local toggle=rarityToggles[r]
        local shouldOn=false
        for _,br in ipairs(bestRarities) do if br==r then shouldOn=true end end
        toggle.setOn(shouldOn)
        if shouldOn then FILTER_RARITIES[r]=true end
    end
end)

local clearRarBtn=mkBtn(FTR,"✕ Clear (hunt ALL)",C.CARD2,C.MID,math.floor(CW/2)+12,74,math.floor(CW/2)-12,24,10)
clearRarBtn.MouseButton1Click:Connect(function()
    FILTER_RARITIES={}
    for _,toggle in pairs(rarityToggles) do toggle.setOn(false) end
end)

-- Divider
local fdv=Instance.new("Frame",FTR); fdv.Size=UDim2.new(0,CW,0,1); fdv.Position=UDim2.new(0,16,0,108)
fdv.BackgroundColor3=C.BORDER; fdv.BorderSizePixel=0

-- MUTATION section
mkLbl(FTR,"MUTATION FILTER",16,116,CW,12,9,C.DIM,Enum.Font.GothamBold)
mkLbl(FTR,"Highlighted = will hunt. Empty = hunt ALL mutations.",16,130,CW,12,9,C.DIM)

local mutToggles={}
local mutPerRow=6
local mutBtnW=math.floor((CW-16-(mutPerRow-1)*5)/mutPerRow)
for i,m in ipairs(ALL_MUTATIONS) do
    local row=math.floor((i-1)/mutPerRow)
    local col=(i-1)%mutPerRow
    local emoji=MUT_EMOJI[m] or ""
    local onCol=MUT_ON_COL[m] or C.ACCENT
    local toggle=mkToggle(FTR,emoji.." "..m,C.CARD2,onCol,C.DIM,C.WHITE,16+col*(mutBtnW+5),148+row*34,mutBtnW,26,10)
    mutToggles[m]=toggle
    toggle.btn.MouseButton1Click:Connect(function()
        if toggle.isOn() then FILTER_MUTATIONS[m]=true else FILTER_MUTATIONS[m]=nil end
    end)
end

local mutRows=math.ceil(#ALL_MUTATIONS/mutPerRow)
local autoMutY=148+mutRows*34+6

-- Auto-detect best mutations button
local autoMutBtn=mkBtn(FTR,"⚡ Auto: Best Value Mutations",C.PURPLE,C.WHITE,16,autoMutY,math.floor(CW/2)-4,24,10)
autoMutBtn.MouseButton1Click:Connect(function()
    -- Select mutations that give the highest multiplier (Rainbow=3, Gold=2, Silver=1.5, Frozen/Shocked=1.8)
    FILTER_MUTATIONS={}
    local bestMuts={"Rainbow","Gold","Frozen","Shocked","Silver"}
    for _,m in ipairs(ALL_MUTATIONS) do
        local toggle=mutToggles[m]
        local shouldOn=false
        for _,bm in ipairs(bestMuts) do if bm==m then shouldOn=true end end
        toggle.setOn(shouldOn)
        if shouldOn then FILTER_MUTATIONS[m]=true end
    end
end)

local clearMutBtn=mkBtn(FTR,"✕ Clear (hunt ALL)",C.CARD2,C.MID,math.floor(CW/2)+12,autoMutY,math.floor(CW/2)-12,24,10)
clearMutBtn.MouseButton1Click:Connect(function()
    FILTER_MUTATIONS={}
    for _,toggle in pairs(mutToggles) do toggle.setOn(false) end
end)

-- Active filter summary
local filterSummaryLbl=mkLbl(FTR,"● Hunting ALL fish",16,autoMutY+30,CW,14,10,C.GREEN)
local function refreshFilterSummary()
    local rParts,mParts={},{}
    for _,r in ipairs(ALL_RARITIES) do if FILTER_RARITIES[r] then table.insert(rParts,(RARITY_EMOJI[r] or "").." "..r) end end
    for _,m in ipairs(ALL_MUTATIONS) do if FILTER_MUTATIONS[m] then table.insert(mParts,m) end end
    if #rParts==0 and #mParts==0 then
        filterSummaryLbl.Text="● Hunting ALL fish (no filter)"; filterSummaryLbl.TextColor3=C.GREEN
    else
        local parts={}
        if #rParts>0 then table.insert(parts,"Rarity: "..table.concat(rParts," ")) end
        if #mParts>0 then table.insert(parts,"Mutation: "..table.concat(mParts,", ")) end
        filterSummaryLbl.Text="🎯 "..table.concat(parts,"  ·  "); filterSummaryLbl.TextColor3=C.AMBER
    end
end
-- Poll summary every 0.5s so it stays in sync with button state
task.spawn(function()
    while true do task.wait(0.5); refreshFilterSummary() end
end)

-- ══════════════════════════════════════════════
-- INDEX TAB
-- ══════════════════════════════════════════════
local IP=tabF["index"]
local half2=math.floor((CW-8)/2)
local scanBtn =mkBtn(IP,"🔍  Scan Index",C.ACCENT,C.WHITE,16,8,half2-4,36)
local iHuntBtn=mkBtn(IP,"▶  Hunt Missing",C.PURPLE,C.WHITE,20+half2,8,half2-4,36)
local idxStat =mkLbl(IP,"Press Scan to read your fish index.",16,50,CW,26,10,C.DIM)
idxStat.TextWrapped=true

local listScroll=Instance.new("ScrollingFrame",IP)
listScroll.Size=UDim2.new(0,CW,0,270); listScroll.Position=UDim2.new(0,16,0,80)
listScroll.BackgroundColor3=C.CARD; listScroll.BorderSizePixel=0
listScroll.ScrollBarThickness=3; listScroll.ScrollBarImageColor3=C.BORDER
listScroll.CanvasSize=UDim2.new(0,0,0,0)
Instance.new("UICorner",listScroll).CornerRadius=UDim.new(0,10)
Instance.new("UIStroke",listScroll).Color=C.BORDER
Instance.new("UIListLayout",listScroll).SortOrder=Enum.SortOrder.LayoutOrder
local iStopBtn=mkBtn(IP,"■  Stop",C.CARD2,C.MID,16,358,CW,26)

local function buildMissingList(mf)
    for _,c in ipairs(listScroll:GetChildren()) do if not c:IsA("UIListLayout") then c:Destroy() end end
    if #mf==0 then
        local row=Instance.new("TextLabel",listScroll); row.Size=UDim2.new(1,0,0,32); row.BackgroundTransparency=1
        row.Text="  ✓ All fish discovered!"; row.TextColor3=C.GREEN; row.Font=Enum.Font.Gotham
        row.TextSize=12; row.TextXAlignment=Enum.TextXAlignment.Left; row.LayoutOrder=1
        listScroll.CanvasSize=UDim2.new(0,0,0,36); return
    end
    for i,fish in ipairs(mf) do
        local s=getStyle(fish.rarity)
        local row=Instance.new("Frame",listScroll)
        row.Size=UDim2.new(1,0,0,28); row.BackgroundColor3=i%2==0 and C.CARD2 or C.CARD
        row.BorderSizePixel=0; row.LayoutOrder=i
        local ll=Instance.new("TextLabel",row); ll.Size=UDim2.new(0.55,0,1,0); ll.Position=UDim2.new(0,10,0,0); ll.BackgroundTransparency=1
        local ms=fish.mutation~="Normal" and (" · "..fish.mutation) or ""
        ll.Text=s.emoji.."  "..fish.name..ms; ll.TextColor3=C.LIGHT; ll.Font=Enum.Font.Gotham; ll.TextSize=11; ll.TextXAlignment=Enum.TextXAlignment.Left
        local zl=Instance.new("TextLabel",row); zl.Size=UDim2.new(0.45,-10,1,0); zl.Position=UDim2.new(0.55,0,0,0); zl.BackgroundTransparency=1
        zl.Text=fish.zone; zl.TextColor3=C.DIM; zl.Font=Enum.Font.Gotham; zl.TextSize=10; zl.TextXAlignment=Enum.TextXAlignment.Right
    end
    listScroll.CanvasSize=UDim2.new(0,0,0,#mf*28+4)
end

local function computeMissingFish()
    fetchIndexSnapshot(); task.wait(0.1)
    local missing={}
    for zone,fishList in pairs(ZONE_TO_FISH) do
        for _,fishName in ipairs(fishList) do
            local rarity=getRarityOf(fishName)
            local fishData=indexSnapshot["Fish"] and indexSnapshot["Fish"][fishName]
            if not fishData then
                table.insert(missing,{name=fishName,zone=zone,rarity=rarity,mutation="Normal",value=fishSellValue(fishName,"Normal"),rarityRank=RARITY_RANK[rarity] or 99})
            else
                for _,mut in ipairs(ALL_MUTATIONS) do
                    if not fishData[mut] then
                        table.insert(missing,{name=fishName,zone=zone,rarity=rarity,mutation=mut,value=fishSellValue(fishName,mut),rarityRank=RARITY_RANK[rarity] or 99})
                    end
                end
            end
        end
    end
    table.sort(missing,function(a,b)
        if a.rarityRank~=b.rarityRank then return a.rarityRank<b.rarityRank end
        return a.value>b.value
    end)
    return missing
end

scanBtn.MouseButton1Click:Connect(function()
    idxStat.Text="Fetching index..."; idxStat.TextColor3=C.AMBER
    task.spawn(function()
        local m=computeMissingFish(); indexTargets=m; indexPos=1; buildMissingList(m)
        if #m==0 then idxStat.Text="✓ All fish in index!"; idxStat.TextColor3=C.GREEN
        else idxStat.Text="Missing "..#m.." entries."; idxStat.TextColor3=C.AMBER end
    end)
end)

-- ══════════════════════════════════════════════
-- REBIRTH TAB
-- ══════════════════════════════════════════════
local RP=tabF["rebirth"]
local rbBW=math.floor((CW-32-16)/MAX_REBIRTHS)
local rbBtns={}
for i=1,MAX_REBIRTHS do
    local btn=mkBtn(RP,tostring(i),C.CARD2,C.MID,16+(i-1)*(rbBW+4),8,rbBW,30)
    rbBtns[i]=btn
end

local rbc=mkCard(RP,16,46,CW,96)
local rbTitle=mkLbl(rbc,"Select a rebirth above",12,8,CW-80,22,14,C.WHITE,Enum.Font.GothamBold)
local rbCash =mkLbl(rbc,"",12,32,math.floor(CW/2)-20,14,11,C.AMBER)
local rbRew  =mkLbl(rbc,"",12,48,math.floor(CW/2)-20,13,10,C.GREEN)
mkLbl(rbc,"CASH PROGRESS",math.floor(CW/2)+4,8,200,11,8,C.DIM,Enum.Font.GothamBold)
local rbCashFill=mkBar(rbc,math.floor(CW/2)+4,24,math.floor(CW/2)-28,5)
local rbCashPct =mkLbl(rbc,"—",math.floor(CW/2)+4,32,math.floor(CW/2)-24,14,10,C.MID)
local rbAuto    =mkBtn(rbc,"⚡ Auto Detect",C.CARD,C.ACCENT,math.floor(CW/2)+4,50,100,24,10)
Instance.new("UIStroke",rbAuto).Color=C.ACCENT

local rbFC={}
for i=1,2 do
    local hw=math.floor((CW-44)/2)
    local fc=mkCard(RP,16+(i-1)*(hw+12),150,hw,82)
    local st=Instance.new("Frame",fc); st.Size=UDim2.new(1,0,0,2); st.BackgroundColor3=C.ACCENT; st.BorderSizePixel=0
    Instance.new("UICorner",st).CornerRadius=UDim.new(0,10)
    local stp=Instance.new("Frame",st); stp.Size=UDim2.new(1,0,0.5,0); stp.Position=UDim2.new(0,0,0.5,0); stp.BackgroundColor3=C.ACCENT; stp.BorderSizePixel=0
    local nl=mkLbl(fc,"—",10,10,hw-20,18,14,C.WHITE,Enum.Font.GothamBold)
    local zl=mkLbl(fc,"",10,30,hw-20,13,10,C.DIM)
    local ff=mkBar(fc,10,48,hw-20,4)
    local cl=mkLbl(fc,"",10,56,hw-20,14,11,C.MID,Enum.Font.GothamBold)
    fc.Visible=false
    rbFC[i]={frame=fc,name=nl,zone=zl,fill=ff,count=cl,strip=st}
    rbFC[i].stroke=fc:FindFirstChildWhichIsA("UIStroke") or Instance.new("UIStroke",fc)
    rbFC[i].stroke.Color=C.BORDER
end

local rblc=mkCard(RP,16,240,CW,56)
mkLbl(rblc,"ACTIVITY",12,8,200,11,8,C.DIM,Enum.Font.GothamBold)
local rbLogLines,rbLogBuf={},{}
for i=1,3 do
    local ll=mkLbl(rblc,"",12,20+(i-1)*14,CW-24,12,10,i==1 and C.LIGHT or C.DIM)
    ll.TextTruncate=Enum.TextTruncate.AtEnd; rbLogLines[i]=ll
end
local function rbLog(msg)
    table.insert(rbLogBuf,1,msg); if #rbLogBuf>3 then table.remove(rbLogBuf) end
    for i,ll in ipairs(rbLogLines) do ll.Text=rbLogBuf[i] or ""; ll.TextColor3=i==1 and C.LIGHT or C.DIM end
end

local rbHuntBtn=mkBtn(RP,"▶  Hunt Fish",C.ACCENT,C.WHITE,16,304,math.floor(CW/2)-6,32)
local rbStopBtn=mkBtn(RP,"■  Stop",C.CARD2,C.MID,math.floor(CW/2)+10,304,math.floor(CW/2)-10,32)

local selRebirth=nil
local rbRunning=false
local rbQueue={}

local function refreshRbCards()
    if not selRebirth then return end
    local rb=REBIRTHS[selRebirth]
    for i=1,2 do
        local req=rb.fish[i]
        if req then
            local fc=rbFC[i]; local have=countFishOwned(req.name)
            local pct=math.clamp(have/req.needed,0,1); local done=have>=req.needed
            local emoji=REBIRTH_EMOJI[REBIRTH_FISH_RARITY[req.name]] or "🐟"
            fc.frame.Visible=true; fc.name.Text=emoji.."  "..req.name; fc.zone.Text=REBIRTH_FISH_ZONE[req.name] or "?"
            setBar(fc.fill,pct,done and C.GREEN or C.ACCENT)
            fc.strip.BackgroundColor3=done and C.GREEN or C.ACCENT
            fc.count.Text=done and ("✓ "..have.."/"..req.needed) or (have.."/"..req.needed)
            fc.count.TextColor3=done and C.GREEN or C.MID
            fc.stroke.Color=done and C.GREEN or C.BORDER
        else rbFC[i].frame.Visible=false end
    end
end
local function refreshRbCash()
    if not selRebirth then return end
    local rb=REBIRTHS[selRebirth]; local coins=getCoins()
    local pct=math.clamp(coins/rb.cash,0,1)
    setBar(rbCashFill,pct,pct>=1 and C.GREEN or C.ACCENT)
    rbCashPct.Text=formatCash(coins).." / "..formatCash(rb.cash).." ("..math.floor(pct*100).."%)"
    rbCashPct.TextColor3=pct>=1 and C.GREEN or C.MID
end

local function selectRebirth(num)
    selRebirth=num; local rb=REBIRTHS[num]
    rbTitle.Text="Rebirth "..num.."  ·  Max Fish: "..rb.maxFish; rbTitle.TextColor3=C.WHITE
    rbCash.Text="💵  Need: "..formatCash(rb.cash)
    rbRew.Text="+"..math.floor(rb.rewards.cashMult*100).."% cash  ·  +"..rb.rewards.backpack.." bag  ·  +"..rb.rewards.swimSpeed.." spd"
    for i,btn in ipairs(rbBtns) do
        btn.BackgroundColor3=i==num and C.ACCENT or C.CARD2
        btn.TextColor3=i==num and C.WHITE or C.MID
    end
    rbQueue={}
    for _,req in ipairs(rb.fish) do
        table.insert(rbQueue,{fishName=req.name,zone=REBIRTH_FISH_ZONE[req.name] or "Atlantis",needed=req.amount})
    end
    refreshRbCash(); refreshRbCards()
    rbLog("Selected Rebirth "..num.." (max "..rb.maxFish.." fish)")
end

rbAuto.MouseButton1Click:Connect(function()
    if rbRunning then return end
    local lsr=getLeaderstatRebirth()
    local d=detectCurrentRebirth()
    if d>MAX_REBIRTHS then
        rbTitle.Text="All 5 Rebirths Done! 🎉"; rbTitle.TextColor3=C.GREEN
        rbLog("Done! LS="..tostring(lsr))
    else
        selectRebirth(d)
        rbLog("Auto: LS="..tostring(lsr or "?").." → Rebirth "..d)
    end
end)
for i,btn in ipairs(rbBtns) do
    btn.MouseButton1Click:Connect(function() if not rbRunning then selectRebirth(i) end end)
end

local function runRebirthHunt()
    if detectCurrentRebirth()>MAX_REBIRTHS then
        rbTitle.Text="All 5 Rebirths Done! 🎉"; rbTitle.TextColor3=C.GREEN
        rbLog("Already maxed!"); setStatus("All rebirths done!",C.GREEN)
        rbRunning=false; rbHuntBtn.Text="▶  Hunt Fish"; rbHuntBtn.BackgroundColor3=C.ACCENT; rbHuntBtn.TextColor3=C.WHITE; return
    end
    if not selRebirth then rbLog("Select a rebirth!"); rbRunning=false; return end
    for _,q in ipairs(rbQueue) do
        if not rbRunning then break end
        local have=countFishOwned(q.fishName)
        if have>=q.needed then rbLog("✓ Have "..q.fishName); task.wait(0.4)
        else
            rbLog("→ "..q.zone.." for "..q.fishName)
            setStatus("Hunting "..q.fishName,C.ACCENT)
            teleportToZone(q.zone); task.wait(1)
            local t0=tick()
            while rbRunning and countFishOwned(q.fishName)<q.needed do
                if tick()-t0>60 then teleportToZone(q.zone); t0=tick() end
                local obj=findFishInWorkspace(q.fishName)
                if obj then
                    rbLog("Found "..q.fishName.."!")
                    local pos=getPos(obj)
                    if pos and hrp then
                        local cb=countFishOwned(q.fishName)
                        hrp.CFrame=CFrame.new(pos+Vector3.new(0,2,0)); hrp.AssemblyLinearVelocity=Vector3.zero; task.wait(0.12)
                        if CaughtFishEvent then
                            pcall(function()
                                CaughtFishEvent:FireServer(obj)
                                if obj:FindFirstChild("TouchInterest") then firetouchinterest(hrp,obj,0); firetouchinterest(hrp,obj,1) end
                            end)
                        end
                        pressE()
                        local verified=false
                        for _=1,6 do task.wait(0.1); if countFishOwned(q.fishName)>cb or not obj.Parent then verified=true; break end end
                        if verified then rbLog("Caught "..q.fishName.."!"); task.wait(0.3)
                        else rbLog("Ghost! Retrying..."); task.wait(0.5) end
                    end
                else setStatus("Waiting: "..q.fishName,C.MID); task.wait(1.5) end
                refreshRbCards()
            end
        end
    end
    if not rbRunning then return end
    local allDone=true
    for _,q in ipairs(rbQueue) do if countFishOwned(q.fishName)<q.needed then allDone=false end end
    local cashOk=getCoins()>=(REBIRTHS[selRebirth].cash)
    if allDone and cashOk then setStatus("Ready to rebirth! 🎉",C.GREEN); rbLog("Ready to rebirth!")
    elseif allDone then setStatus("Fish done! Need cash.",C.AMBER); rbLog("Fish done. Need cash.") end
    rbRunning=false; rbHuntBtn.Text="▶  Hunt Fish"; rbHuntBtn.BackgroundColor3=C.ACCENT; rbHuntBtn.TextColor3=C.WHITE
    refreshRbCards()
end

rbHuntBtn.MouseButton1Click:Connect(function()
    if rbRunning then return end
    if detectCurrentRebirth()>MAX_REBIRTHS then
        rbTitle.Text="All 5 Rebirths Done! 🎉"; rbTitle.TextColor3=C.GREEN; rbLog("Already maxed!"); return
    end
    if not selRebirth then rbLog("Select a rebirth first!"); return end
    rbRunning=true; rbHuntBtn.Text="⏳ Hunting..."; rbHuntBtn.BackgroundColor3=C.CARD2; rbHuntBtn.TextColor3=C.MID
    task.spawn(runRebirthHunt)
end)
rbStopBtn.MouseButton1Click:Connect(function()
    rbRunning=false; rbHuntBtn.Text="▶  Hunt Fish"; rbHuntBtn.BackgroundColor3=C.ACCENT; rbHuntBtn.TextColor3=C.WHITE
    rbLog("Stopped."); setStatus("Stopped.",C.RED)
end)

-- ══════════════════════════════════════════════
-- FARM CYCLES
-- ══════════════════════════════════════════════
local function runFarmCycle()
    updateTargetCount(); collected=0; runLog={}; updateBar(0)
    ghostBlacklist={}  -- clear ghost blacklist each new run

    setStatus("Diving to Atlantis...",C.ACCENT)
    teleportToZone("Atlantis")
    if hrp then hrp.CFrame=CFrame.new(POSITIONS.Atlantis+Vector3.new(0,10,0)); hrp.AssemblyLinearVelocity=Vector3.zero end
    task.wait(1)
    diveStartTime=tick()  -- start oxygen clock

    while running and collected<TARGET_COUNT do
        -- ── Oxygen timer: force surface + sell + redive after OXYGEN_LIMIT seconds ──
        local elapsed=tick()-diveStartTime
        local remaining=OXYGEN_LIMIT-elapsed
        if remaining<=0 then
            setStatus("🫧 O2 low! Surfacing...",C.AMBER)
            performSell(setStatus)
            task.wait(1)
            if not running then return end
            -- Redive
            setStatus("Rediving...",C.ACCENT)
            ghostBlacklist={}  -- ghost fish despawn on resurface, clear list
            teleportToZone("Atlantis")
            if hrp then hrp.CFrame=CFrame.new(POSITIONS.Atlantis+Vector3.new(0,10,0)); hrp.AssemblyLinearVelocity=Vector3.zero end
            task.wait(1)
            diveStartTime=tick()  -- reset clock for new dive
            runLog={}             -- reset log so sell webhook is fresh per dive
            continue
        end

        local fish,name,mut=findBestAtlantisFish()
        if fish then
            local ok=collectFish(fish,name,mut,setStatus)
            if ok then
                statVals[2].Text=name:sub(1,12); updateBar(collected)
            else
                -- Ghost blacklisted — status message, move on immediately (no extra wait)
                setStatus("👻 Ghost → skip",C.AMBER)
            end
            task.wait(0.18)
        else
            local hasAny=(next(FILTER_RARITIES)~=nil or next(FILTER_MUTATIONS)~=nil)
            setStatus(hasAny and "No filter match..." or "Waiting for fish...",C.AMBER)
            task.wait(1)
        end
    end

    if not running then return end
    updateBar(TARGET_COUNT); performSell(setStatus); task.wait(1.5)
    if looping and running then
        setStatus("Next run...",C.MID); task.wait(1); runFarmCycle()
    else
        running=false; startBtn.Text="▶  Start Farm"; startBtn.BackgroundColor3=C.ACCENT; startBtn.TextColor3=C.WHITE; setStatus("Done.",C.GREEN)
    end
end

local function runIndexCycle()
    if #indexTargets==0 then setStatus("Scan index first!",C.AMBER); running=false; return end
    local total=#indexTargets; local indexLog={}
    while running and indexPos<=total do
        local target=indexTargets[indexPos]; local s=getStyle(target.rarity)
        local mutStr=target.mutation~="Normal" and (" ["..target.mutation.."]") or ""
        setStatus(s.emoji.." "..target.name..mutStr,C.ACCENT)
        teleportToZone(target.zone); task.wait(1)
        local t0=tick(); local caught=false
        while running and not caught and (tick()-t0)<45 do
            for _,obj in ipairs(workspace:GetDescendants()) do
                if obj.Name:lower()==target.name:lower() and (obj:IsA("Model") or obj:IsA("BasePart")) and obj.Parent then
                    local mut=getMutation(obj)
                    if mut==target.mutation or target.mutation=="Normal" then
                        local pos=getPos(obj)
                        if pos and hrp then
                            local cb=countFishOwned(target.name)
                            hrp.CFrame=CFrame.new(pos+Vector3.new(0,2,0)); hrp.AssemblyLinearVelocity=Vector3.zero; task.wait(0.1)
                            if CaughtFishEvent then
                                pcall(function()
                                    CaughtFishEvent:FireServer(obj)
                                    if obj:FindFirstChild("TouchInterest") then firetouchinterest(hrp,obj,0); firetouchinterest(hrp,obj,1) end
                                end)
                            end
                            pressE()
                            for _=1,6 do task.wait(0.1); if countFishOwned(target.name)>cb or not obj.Parent then caught=true; break end end
                            if caught then table.insert(indexLog,target.name); statVals[2].Text=target.name:sub(1,12); task.wait(0.5) end
                            break
                        end
                    end
                end
            end
            if not caught then setStatus("Waiting: "..target.name..mutStr,C.AMBER); task.wait(2) end
        end
        indexPos+=1; updateBar(math.floor(indexPos/total*TARGET_COUNT))
        if #indexLog>=20 then performSell(setStatus,indexLog); indexLog={}; task.wait(1) end
    end
    if not running then return end
    if #indexLog>0 then performSell(setStatus,indexLog) end
    running=false; iHuntBtn.Text="▶  Hunt Missing"; iHuntBtn.BackgroundColor3=C.PURPLE; iHuntBtn.TextColor3=C.WHITE
    setStatus("Index hunt complete!",C.GREEN)
    idxStat.Text="Done! Re-scan to update."; idxStat.TextColor3=C.GREEN
end

-- Button wiring
startBtn.MouseButton1Click:Connect(function()
    if running then return end; running=true
    updateTargetCount()
    startBtn.Text="⏳  Running..."; startBtn.BackgroundColor3=C.CARD2; startBtn.TextColor3=C.MID
    task.spawn(runFarmCycle)
end)
loopBtn.MouseButton1Click:Connect(function()
    looping=not looping
    if looping then loopBtn.Text="↺  Loop ON"; loopBtn.BackgroundColor3=C.ACCENT; loopBtn.TextColor3=C.WHITE; statVals[3].Text="ON"; statVals[3].TextColor3=C.GREEN
    else loopBtn.Text="↺  Loop OFF"; loopBtn.BackgroundColor3=C.CARD2; loopBtn.TextColor3=C.MID; statVals[3].Text="OFF"; statVals[3].TextColor3=C.AMBER end
end)
stopBtn.MouseButton1Click:Connect(function()
    running=false; looping=false
    startBtn.Text="▶  Start Farm"; startBtn.BackgroundColor3=C.ACCENT; startBtn.TextColor3=C.WHITE
    loopBtn.Text="↺  Loop OFF"; loopBtn.BackgroundColor3=C.CARD2; loopBtn.TextColor3=C.MID
    statVals[3].Text="OFF"; statVals[3].TextColor3=C.AMBER
    setStatus("Stopped.",C.RED)
end)
iHuntBtn.MouseButton1Click:Connect(function()
    if running then return end
    if #indexTargets==0 then idxStat.Text="Scan first!"; idxStat.TextColor3=C.RED; return end
    running=true; indexPos=1
    iHuntBtn.Text="⏳  Hunting..."; iHuntBtn.BackgroundColor3=C.CARD2; iHuntBtn.TextColor3=C.MID
    switchTab("farm"); task.spawn(runIndexCycle)
end)
iStopBtn.MouseButton1Click:Connect(function()
    running=false
    iHuntBtn.Text="▶  Hunt Missing"; iHuntBtn.BackgroundColor3=C.PURPLE; iHuntBtn.TextColor3=C.WHITE
    setStatus("Stopped.",C.RED)
end)

-- Live ticker (every 5s)
task.spawn(function()
    while true do
        task.wait(5)
        sbv.Text=formatCash(getCoins())
        local lsr=getLeaderstatRebirth()
        if lsr~=nil then
            sbrV.Text=tostring(lsr).." / "..MAX_REBIRTHS
            sbrV.TextColor3=lsr>=MAX_REBIRTHS and C.GREEN or C.ACCENT
        else
            sbrV.Text="N/A"; sbrV.TextColor3=C.DIM
        end
        if selRebirth then refreshRbCash(); refreshRbCards() end
        updateTargetCount(); maxFishLabel.Text="MAX: "..TARGET_COUNT
    end
end)

-- 5-min webhook
task.spawn(function()
    while true do
        task.wait(300)
        if WebhookURL~="" then
            sendWebhook("Balance Update","**Coins:** "..(tostring(getCoins())).."\n*Every 5 minutes.*",4473924)
        end
    end
end)

-- Init
task.spawn(function()
    task.wait(2); fetchIndexSnapshot(); sbv.Text=formatCash(getCoins())
    local lsr=getLeaderstatRebirth()
    sbrV.Text=lsr~=nil and (tostring(lsr).." / "..MAX_REBIRTHS) or "N/A"
    updateTargetCount(); maxFishLabel.Text="MAX: "..TARGET_COUNT; updateBar(0)
    local d=detectCurrentRebirth()
    if d<=MAX_REBIRTHS then
        selectRebirth(d)
        rbLog("Auto-init: LS="..tostring(lsr or "N/A").." → Rebirth "..d)
    else
        rbTitle.Text="All 5 Rebirths Done! 🎉"; rbTitle.TextColor3=C.GREEN; rbLog("All rebirths complete!")
    end
end)

switchTab("farm")
print("[AtlantisBot v10.1] Ghost blacklist | Oxygen timer (100s) | Fixed toggles | Auto-detect filters")
