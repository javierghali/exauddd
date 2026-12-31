-- tunggu Adopt Me terbuka (tombol Play/Enter/Masuk) sebelum script mulai
do
    pcall(function()
        repeat task.wait(1) until game:IsLoaded()
        local Players=game:GetService("Players")
        while not Players.LocalPlayer do task.wait(1) end
        local LP=Players.LocalPlayer
        local PLAY={["play"]=true,["play!"]=true,["enter"]=true,["enter!"]=true,["masuk"]=true,
            ["masuk!"]=true,["main"]=true,["main!"]=true,["mainkan"]=true,["mainkan!"]=true}
        local function shown(o,top)
            while o and o~=top do
                if o:IsA("GuiObject") and not o.Visible then return false end
                if o:IsA("LayerCollector") and not o.Enabled then return false end
                o=o.Parent
            end
            return true
        end
        -- catatan untuk mencari masalah: folder workspace/exaud_start.txt
        local notes={}
        local function note(t)
            notes[#notes+1]=os.date("%H:%M:%S").." "..t
            pcall(function() writefile("exaud_start.txt",table.concat(notes,"\n")) end)
        end
        note("menunggu layar Play")
        -- Selama layar loading masih ada, script TIDAK menyentuh apa pun milik game.
        -- Tanpa batas waktu: kalau Play tidak terbaca, mulai setelah kamu masuk sendiri.
        local inGame,seen,playLong,hudLong,ticks,blocker=0,0,0,0,0,nil
        while true do
            local play,hud,loading=false,false,false
            local pg=LP:FindFirstChild("PlayerGui")
            if pg then
                for _,o in ipairs(pg:GetDescendants()) do
                    if o:IsA("TextLabel") or o:IsA("TextButton") then
                        local t=tostring(o.Text):lower():match("^%s*(.-)%s*$")
                        if PLAY[t] and shown(o,pg) then play=true end
                        -- tulisan yang tembus pandang tidak dihitung sebagai layar loading
                        if (t:find("loading",1,true) or t:find("memuat",1,true)) and shown(o,pg)
                            and (tonumber(o.TextTransparency) or 0)<0.9 then
                            loading=true
                            pcall(function() blocker=o:GetFullName() end)
                        end
                    end
                end
                -- sudah di dalam game (dijalankan manual): tampilan uang sudah ada
                local bucks=pg:FindFirstChild("BucksIndicatorApp")
                if bucks and bucks.Enabled then
                    for _,o in ipairs(bucks:GetDescendants()) do
                        if o:IsA("TextLabel") and o.Text:match("%d") and shown(o,pg) then hud=true break end
                    end
                end
            end
            -- harus bertahan beberapa detik tanpa tulisan loading
            seen=(play and not loading) and seen+1 or 0
            inGame=(hud and not loading) and inGame+1 or 0
            -- cadangan: ada tulisan "loading" tersisa padahal Play / game sudah tampil
            playLong=play and playLong+1 or 0
            hudLong=hud and hudLong+1 or 0
            if seen>=3 or playLong>=20 then note("tombol Play terlihat") break end
            if inGame>=5 or hudLong>=30 then note("sudah di dalam game") break end
            ticks=ticks+1
            if ticks%20==0 and #notes<30 then
                note("masih menunggu: Play="..tostring(play).." uang="..tostring(hud)
                    .." loading="..tostring(loading and blocker or false))
            end
            task.wait(1)
        end
        task.wait(2)
        note("script dimulai")
    end)
end

local __ok,__err=pcall(function()
local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local UIS=game:GetService("UserInputService")
local TS=game:GetService("TweenService")
local TPS=game:GetService("TeleportService")
local LP=Players.LocalPlayer
local HS=game:GetService("HttpService")
local VERSION="Kaitun V1.0 Beta 77"
local petWork=false
local MAX_OFFER=18
local CFG_VER=3
local LOGO_URL="" -- built-in EXAUD monogram; no external logo dependency

local Fsys=require(RS:WaitForChild("Fsys")).load

local function lm(n)
    local ok,m=pcall(function()
        return Fsys(n)
    end)
    return ok and m or nil,ok
end

local ClientData,cd_ok=lm("ClientData")
local InventoryDB,idb_ok=lm("InventoryDB")
local Router,rt_ok=lm("RouterClient")
local UIManager,um_ok=lm("UIManager")

local KindDB
local kindC={}

local function ekdb()
    if KindDB then return true end
    local ok,m=pcall(function()
        return Fsys("KindDB")
    end)
    if ok and m then
        KindDB=m
        return true
    end
    return false
end

local function kget(id)
    if not id then return nil end
    if kindC[id] then return kindC[id] end
    if ekdb() then
        local ok,d=pcall(function()
            return KindDB[id]
        end)
        if ok and type(d)=="table" then
            kindC[id]=d
            return d
        end
    end
    return nil
end

local Rem={}

local function cr(n)
    if not Router then
        Rem[n]={ok=false}
        return
    end
    local ok,r=pcall(function()
        return Router.get(n)
    end)
    Rem[n]={ok=ok,ref=ok and r or nil}
end

cr("TradeAPI/SendTradeRequest")
cr("TradeAPI/AddItemToOffer")
cr("TradeAPI/RemoveItemFromOffer")

local CFG_PATH="exaud_kaitun_config.json"

local ALL_CATS={
    {key="pets",label="PETS"},
    {key="eggs",label="EGGS"},
    {key="food",label="FOOD"},
    {key="potions",label="POTIONS"},
    {key="toys",label="TOYS"},
    {key="gifts",label="GIFTS"},
    {key="strollers",label="STROLLERS"},
    {key="transport",label="VEHICLES"},
    {key="pet_accessories",label="PET WEAR"},
    {key="stickers",label="STICKERS"},
    {key="roleplay",label="ROLEPLAY"},
    {key="other",label="OTHER"}
}
local function allCatFilter()
    local out={}
    for _,c in ipairs(ALL_CATS) do out[c.key]=true end
    return out
end

local WebTools={actions={},views={},result=nil}
local Config={
    _v=CFG_VER,
    opacity=1,
    notify_sound=true,
    grid_density="normal",
    kaitun_interval=30,
    kaitun_goals={},
    care_spots={},
    pen_history={},
    last_pet="",
    trade_allow="",
    farm={},
    trade_cats=allCatFilter(),
    auto_cats=allCatFilter()
}

local function scfg()
    pcall(function()
        writefile(CFG_PATH,HS:JSONEncode(Config))
    end)
end

local function lcfg()
    pcall(function()
        local raw
        local found=pcall(function() raw=readfile(CFG_PATH) end)
        if not found then raw=readfile("lazyhub_config.json") end
        local r=HS:JSONDecode(raw)
        if type(r)=="table" and (r._v==CFG_VER or r._v==2) then
            for k,v in pairs(r) do
                -- Migration from the older pets-only defaults enables all bag
                -- categories; preserve unrelated display preferences.
                local oldFilter=r._v==2 and (k=="trade_cats" or k=="auto_cats")
                if k~="_v" and not oldFilter and Config[k]~=nil and type(v)==type(Config[k]) then
                    Config[k]=v
                end
            end
        end
    end)
end

lcfg()
Config.opacity=math.clamp(Config.opacity,0.2,1)

local function logcrash(m)
    pcall(function() warn("[EXAUDDD] "..tostring(m)) end)
    pcall(function()
        local p=""
        pcall(function()
            p=readfile("exaud_kaitun_crashes.txt")
        end)
        writefile(
            "exaud_kaitun_crashes.txt",
            p.."\n["..os.date("%Y-%m-%d %H:%M:%S").."] "..tostring(m)
        )
    end)
end

local function logrec(partner,gave,got)
    pcall(function()
        local p=""
        pcall(function()
            p=readfile("exaud_kaitun_trades.csv")
        end)

        if p=="" then
            p="time,partner,gave,got\n"
        end

        local gs,rs={},{}

        for _,g in ipairs(gave or {}) do
            table.insert(gs,tostring(g.id or g))
        end

        for _,r in ipairs(got or {}) do
            table.insert(rs,tostring(r.id or r))
        end

        writefile(
            "exaud_kaitun_trades.csv",
            p..
            os.date("%Y-%m-%d %H:%M:%S")..","..
            tostring(partner)..","..
            table.concat(gs,";")..","..
            table.concat(rs,";").."\n"
        )
    end)
end


-- =========================================================
-- EXAUDDD NEON GREEN THEME
-- =========================================================

local C={
    bg=Color3.fromRGB(2,7,3),
    rail=Color3.fromRGB(5,14,7),
    panel=Color3.fromRGB(7,21,10),
    card=Color3.fromRGB(10,28,13),
    cell=Color3.fromRGB(13,36,17),
    cellOn=Color3.fromRGB(19,67,27),
    chip=Color3.fromRGB(15,43,20),

    -- Nama variabel dipertahankan agar logic asli tidak berubah.
    purple=Color3.fromRGB(57,255,20),
    cyan=Color3.fromRGB(98,255,126),

    red=Color3.fromRGB(255,82,104),
    green=Color3.fromRGB(57,255,20),
    amber=Color3.fromRGB(183,255,82),

    text=Color3.fromRGB(235,255,239),
    dim=Color3.fromRGB(145,202,154),
    muted=Color3.fromRGB(81,128,91),
    info=Color3.fromRGB(190,255,199)
}

local FT,FB,FN,FL=
    Enum.Font.GothamBlack,
    Enum.Font.GothamBold,
    Enum.Font.Gotham,
    Enum.Font.Code

local RARS={
    "common",
    "uncommon",
    "rare",
    "ultra_rare",
    "legendary"
}

local TYPS={
    "NP","R","F","FR","N","NR","NFR","M","MR","MFR"
}

local RCOL={
    common=Color3.fromRGB(150,155,172),
    uncommon=Color3.fromRGB(120,220,140),
    rare=Color3.fromRGB(96,165,250),
    ultra_rare=Color3.fromRGB(192,132,252),
    legendary=Color3.fromRGB(255,196,74)
}

local function nice(r)
    if r=="ultra_rare" then
        return "Ultra-Rare"
    end
    return (tostring(r or "?"):gsub("^%l",string.upper))
end

local function comma(n)
    local s=tostring(math.floor(n or 0))
    local k
    repeat
        s,k=s:gsub("^(-?%d+)(%d%d%d)","%1,%2")
    until k==0
    return s
end

local sndI

local function ps(id)
    if not Config.notify_sound then return end
    pcall(function()
        if not sndI then
            sndI=Instance.new("Sound")
            sndI.Volume=0.4
            sndI.Parent=workspace
        end
        sndI.SoundId="rbxasset://sounds/"..id
        sndI:Play()
    end)
end

local SND={
    click="electronicpingshort.wav",
    done="switch.ogg",
    fail="impact_water.mp3"
}

local LOGO=nil

pcall(function()
    if LOGO_URL~="" then
        local d=game:HttpGet(LOGO_URL)
        writefile("lazyhub_logo.png",d)
        LOGO=getcustomasset("lazyhub_logo.png")
    end
end)



-- Inventory reads are scoped to the current local player only.
-- Never query another player's data, infer missing item identifiers, or invoke
-- any trade/give/claim operation from this reader.
local CAT_LABEL={}
for _,c in ipairs(ALL_CATS) do CAT_LABEL[c.key]=c.label end

local CAT_ALIAS={
    pet="pets",egg="eggs",foods="food",potion="potions",toy="toys",
    gift="gifts",stroller="strollers",vehicle="transport",vehicles="transport",
    pet_accessory="pet_accessories",pet_wear="pet_accessories",
    petwear="pet_accessories",sticker="stickers",role_play="roleplay"
}
local function canonCat(k)
    return CAT_ALIAS[k] or (CAT_LABEL[k] and k) or "other"
end

local function countInventory(inv)
    local total=0
    if type(inv)~="table" then return 0 end
    for k,group in pairs(inv) do
        if type(k)=="string" and type(group)=="table" then
            for _,item in pairs(group) do
                if type(item)=="table" and type(item.id)=="string" then
                    total=total+1
                end
            end
        end
    end
    return total
end

local function normalizeInventory(value)
    if type(value)~="table" then return nil end
    if type(value[LP.Name])=="table" and type(value[LP.Name].inventory)=="table" then
        return value[LP.Name].inventory
    end
    if type(value.inventory)=="table" then return value.inventory end
    -- A direct inventory is a map of category names to item tables.
    if next(value)==nil then return value end
    for k,group in pairs(value) do
        if type(k)=="string" and type(group)=="table" and
            (canonCat(k)~="other" or countInventory({[k]=group})>0) then
            return value
        end
    end
    return nil
end

local function readInventory()
    if not ClientData then ClientData=lm("ClientData") end
    if not ClientData then error("ClientData unavailable") end
    local empty,emptySource
    -- Prefer the local account snapshot: the previous build's direct
    -- inventory getter was unsuccessful on the user's device.
    local ok2,data=pcall(function() return ClientData.get_data() end)
    if ok2 and type(data)=="table" then
        local selfData=data[LP.Name]
        if type(selfData)=="table" and type(selfData.inventory)=="table" then
            local inv=selfData.inventory
            if countInventory(inv)>0 then return inv,"local snapshot" end
            empty,emptySource=inv,"local snapshot"
        end
    end
    local ok,direct=pcall(function() return ClientData.get("inventory") end)
    if ok then
        local inv=normalizeInventory(direct)
        if inv then
            if countInventory(inv)>0 then return inv,"direct" end
            if not empty then empty,emptySource=inv,"direct" end
        end
    end
    if empty then return empty,emptySource end
    error("No readable local inventory from direct getter or local snapshot")
end

local function itemDef(rawCat,cat,id)
    if type(InventoryDB)=="table" then
        for _,k in ipairs({rawCat,cat,cat=="eggs" and "pets" or cat}) do
            local ok,def=pcall(function()
                local group=InventoryDB[k]
                return type(group)=="table" and group[id] or nil
            end)
            if ok and type(def)=="table" then return def end
        end
    end
    -- Optional metadata is never a prerequisite for showing an item.
    if KindDB then return kget(id) end
    return nil
end

local function itemImage(value)
    if type(value)=="number" and value>0 then
        return "rbxassetid://"..tostring(math.floor(value))
    end
    if type(value)~="string" then return "" end
    if value:match("^%d+$") then return "rbxassetid://"..value end
    return value
end

local function build_stacks(cf)
    local inv,source=readInventory()
    local st,arr,seen={}, {}, {}
    local scanned,shown,skipped=0,0,0
    local categoryCounts={}
    -- Prefer explicit egg records when a runtime lists an identical item
    -- under both eggs and pets. De-duplicate by actual unique identifier.
    local rawCats={}
    for k,group in pairs(inv) do
        if type(k)=="string" and type(group)=="table" then
            table.insert(rawCats,k)
        end
    end
    table.sort(rawCats,function(a,b)
        local ae,be=canonCat(a)=="eggs",canonCat(b)=="eggs"
        if ae~=be then return ae end
        return a<b
    end)
    for _,rawCat in ipairs(rawCats) do
        local baseCat=canonCat(rawCat)
        for u,item in pairs(inv[rawCat]) do
            if type(item)=="table" and type(item.id)=="string" then
                local id=item.id
                local unique=type(u)=="string" and u or
                    (type(item.unique)=="string" and item.unique or
                    (type(item.unique_id)=="string" and item.unique_id or nil))
                if not unique or unique=="" then
                    skipped=skipped+1
                elseif not seen[unique] then
                    seen[unique]=true
                    scanned=scanned+1
                    local ok,err=pcall(function()
                        local def=itemDef(rawCat,baseCat,id) or {}
                        local props=type(item.properties)=="table" and item.properties or {}
                        local cat=baseCat
                        local isEgg=baseCat=="eggs" or
                            (baseCat=="pets" and (def.is_egg==true or item.is_egg==true or props.is_egg==true))
                        if isEgg then cat="eggs" end
                        categoryCounts[cat]=(categoryCounts[cat] or 0)+1
                        if cf and next(cf) and not cf[cat] then return end
                        local nm=def.name or item.name or id
                        if type(nm)~="string" then nm=id end
                        local img=itemImage(def.image or item.image)
                        local rar=tostring(def.rarity or item.rarity or "item"):lower()
                        local tag=""
                        if cat=="pets" then
                            if props.mega_neon then tag="M"
                            elseif props.neon then tag="N" end
                            if props.flyable then tag=tag.."F" end
                            if props.rideable then tag=tag.."R" end
                            if tag=="" then tag="NP" end
                        else
                            tag=(CAT_LABEL[cat] or rawCat):sub(1,4)
                        end
                        local key=cat.."|"..id.."|"..tag
                        local stack=st[key]
                        if not stack then
                            stack={key=key,name=nm,image=img,rarity=rar,tag=tag,
                                   category=cat,uniques={}}
                            st[key]=stack
                        end
                        table.insert(stack.uniques,unique)
                        shown=shown+1
                    end)
                    if not ok then
                        skipped=skipped+1
                        -- Do not include item contents or identifiers in logs.
                        logcrash("Inventory row display failed for category "..baseCat)
                    end
                end
            end
        end
    end
    for _,stack in pairs(st) do table.insert(arr,stack) end
    table.sort(arr,function(a,b)
        if a.category~=b.category then return a.category<b.category end
        if a.name==b.name then return a.tag<b.tag end
        return a.name<b.name
    end)
    return st,arr,{source=source,total=scanned,shown=shown,skipped=skipped,categories=categoryCounts}
end


-- =========================================================
-- GUI
-- =========================================================

do -- hanya satu salinan script yang boleh jalan
    local places={}
    pcall(function() places[#places+1]=gethui() end)
    pcall(function() places[#places+1]=LP:FindFirstChild("PlayerGui") end)
    pcall(function() places[#places+1]=game:GetService("CoreGui") end)
    for _,place in ipairs(places) do
        pcall(function()
            for _,old in ipairs(place:GetChildren()) do
                if old.Name=="EXAUDDD" then old:Destroy() end
            end
        end)
    end
end

local gui=Instance.new("ScreenGui")
gui.Name="EXAUDDD"
gui.ResetOnSpawn=false
gui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
gui.Parent=(gethui and gethui()) or LP:WaitForChild("PlayerGui")

local function corner(o,r)
    local c=Instance.new("UICorner")
    c.CornerRadius=UDim.new(0,r or 8)
    c.Parent=o
end

local FADE={}

local function tr(o)
    table.insert(FADE,o)
    return o
end


-- =========================================================
-- MAIN WINDOW + MOBILE RESPONSIVE
-- =========================================================

local root=Instance.new("Frame")
root.Size=UDim2.fromOffset(680,660)
root.AnchorPoint=Vector2.new(0.5,0.5)
root.Position=UDim2.fromScale(0.5,0.5)
root.BackgroundColor3=C.bg
root.BorderSizePixel=0
root.Active=true
root.ClipsDescendants=true
root.Parent=gui

corner(root,16)
tr(root)


-- Seluruh layout internal tetap berukuran asli.
-- UIScale hanya membuat tampilan muat di HP.

local mobileScale=Instance.new("UIScale")
mobileScale.Name="MobileScale"
mobileScale.Scale=1
mobileScale.Parent=root

local viewportConnection

local function updateMobileScale()
    local camera=workspace.CurrentCamera
    if not camera then return end

    local viewport=camera.ViewportSize

    local baseW=math.max(root.Size.X.Offset,1)
    local baseH=math.max(root.Size.Y.Offset,1)

    local margin=UIS.TouchEnabled and 12 or 8

    local scaleX=(viewport.X-(margin*2))/baseW
    local scaleY=(viewport.Y-(margin*2))/baseH

    local fitScale=math.min(scaleX,scaleY)

    -- Maksimum 76% pada perangkat touch.
    -- Jika layar lebih kecil, otomatis turun lagi.
    local maximumScale=UIS.TouchEnabled and 0.76 or 1

    mobileScale.Scale=math.clamp(
        math.min(fitScale,maximumScale),
        0.30,
        maximumScale
    )
end

local function connectViewport()
    if viewportConnection then
        viewportConnection:Disconnect()
        viewportConnection=nil
    end

    local camera=workspace.CurrentCamera

    if camera then
        viewportConnection=
            camera:GetPropertyChangedSignal("ViewportSize"):
            Connect(updateMobileScale)

        updateMobileScale()
    end
end

workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
    task.defer(connectViewport)
end)

root:GetPropertyChangedSignal("Size"):Connect(function()
    task.defer(updateMobileScale)
end)

task.defer(connectViewport)


-- =========================================================
-- HEADER
-- =========================================================

local header=Instance.new("Frame")
header.Size=UDim2.new(1,0,0,50)
header.BackgroundColor3=C.panel
header.BorderSizePixel=0
header.Active=true
header.Parent=root
corner(header,16)
tr(header)

local hfix=Instance.new("Frame")
hfix.Size=UDim2.new(1,0,0,14)
hfix.Position=UDim2.new(0,0,1,-14)
hfix.BackgroundColor3=C.panel
hfix.BorderSizePixel=0
hfix.Parent=header
tr(hfix)

local logo=Instance.new("ImageLabel")
logo.Size=UDim2.fromOffset(30,30)
logo.Position=UDim2.fromOffset(12,10)
logo.BackgroundColor3=LOGO and C.panel or C.green
logo.BorderSizePixel=0
logo.Image=LOGO or ""
logo.ScaleType=Enum.ScaleType.Fit
logo.Parent=header
corner(logo,9)

if not LOGO then
    local l=Instance.new("TextLabel")
    l.Size=UDim2.fromScale(1,1)
    l.BackgroundTransparency=1
    l.Font=FT
    l.Text="E"
    l.TextColor3=Color3.new(1,1,1)
    l.TextSize=16
    l.Parent=logo
end

local brand=Instance.new("TextLabel")
brand.Size=UDim2.fromOffset(200,18)
brand.Position=UDim2.fromOffset(50,5)
brand.BackgroundTransparency=1
brand.Font=FT
brand.Text="EXAUD KAITUN"
brand.TextColor3=C.text
brand.TextSize=17
brand.TextXAlignment=Enum.TextXAlignment.Left
brand.Parent=header

local sub=Instance.new("TextLabel")
sub.Size=UDim2.new(1,-170,0,16)
sub.Position=UDim2.fromOffset(51,23)
sub.BackgroundTransparency=1
sub.Font=FN
sub.Text="V1.0 Beta 77 | based on EXAUDDD V2.1.6"
sub.TextColor3=C.green
sub.TextSize=8
sub.TextXAlignment=Enum.TextXAlignment.Left
sub.TextTruncate=Enum.TextTruncate.AtEnd
sub.Parent=header

local function hbtn(x,t,col)
    local b=Instance.new("TextButton")
    b.Size=UDim2.fromOffset(28,28)
    b.Position=UDim2.new(1,x,0,11)
    b.BackgroundColor3=C.cell
    b.BorderSizePixel=0
    b.Font=FB
    b.Text=t
    b.TextColor3=col
    b.TextSize=14
    b.Parent=header
    corner(b,9)
    tr(b)
    return b
end

local closeBtn=hbtn(-38,"X",C.red)
local minBtn=hbtn(-72,"-",C.amber)

local tradeHud=Instance.new("Frame")
tradeHud.Size=UDim2.new(1,0,0,20)
tradeHud.Position=UDim2.fromOffset(0,50)
tradeHud.BackgroundColor3=C.green
tradeHud.BackgroundTransparency=0.75
tradeHud.BorderSizePixel=0
tradeHud.Visible=false
tradeHud.ZIndex=10
tradeHud.Parent=root

local hudTxt=Instance.new("TextLabel")
hudTxt.Size=UDim2.fromScale(1,1)
hudTxt.BackgroundTransparency=1
hudTxt.Font=FB
hudTxt.Text=""
hudTxt.TextColor3=C.text
hudTxt.TextSize=9
hudTxt.Parent=tradeHud


-- =========================================================
-- LEFT NAVIGATION
-- =========================================================

local RAIL_W=120

local shell=Instance.new("Frame")
shell.Size=UDim2.new(1,0,1,-50)
shell.Position=UDim2.fromOffset(0,50)
shell.BackgroundTransparency=1
shell.Parent=root

local rail=Instance.new("Frame")
rail.Size=UDim2.new(0,RAIL_W,1,0)
rail.BackgroundColor3=C.rail
rail.BorderSizePixel=0
rail.Parent=shell
tr(rail)
corner(rail,14)

local rLay=Instance.new("UIListLayout")
rLay.Padding=UDim.new(0,4)
rLay.SortOrder=Enum.SortOrder.LayoutOrder
rLay.Parent=rail

local rPad=Instance.new("UIPadding")
rPad.PaddingTop=UDim.new(0,10)
rPad.PaddingLeft=UDim.new(0,7)
rPad.PaddingRight=UDim.new(0,7)
rPad.Parent=rail

local pages,navs={},{}
local curTab=""

local function show(name)
    curTab=name

    for n,p in pairs(pages) do
        p.Visible=(n==name)
    end

    for n,b in pairs(navs) do
        local on=(n==name)

        b.BackgroundColor3=on and C.cellOn or C.rail

        local ic=b:FindFirstChild("ic")
        local tx=b:FindFirstChild("tx")
        local fb=b:FindFirstChild("fb")

        if ic then
            ic.ImageColor3=on and C.green or C.muted
        end

        if tx then
            tx.TextColor3=on and C.text or C.muted
        end

        if fb then
            fb.TextColor3=on and C.green or C.muted
        end
    end
end

local navN=0

local function page(nm,lbl,ico)
    navN=navN+1

    local b=Instance.new("TextButton")
    b.Size=UDim2.new(1,0,0,34)
    b.BackgroundColor3=C.rail
    b.BorderSizePixel=0
    b.Text=""
    b.LayoutOrder=navN
    b.Parent=rail
    corner(b,8)

    local ic=Instance.new("ImageLabel")
    ic.Name="ic"
    ic.Size=UDim2.fromOffset(16,16)
    ic.Position=UDim2.fromOffset(10,9)
    ic.BackgroundTransparency=1
    ic.Image=ico
    ic.ImageColor3=C.muted
    ic.ScaleType=Enum.ScaleType.Fit
    ic.Parent=b

    local tx=Instance.new("TextLabel")
    tx.Name="tx"
    tx.Size=UDim2.new(1,-34,1,0)
    tx.Position=UDim2.fromOffset(32,0)
    tx.BackgroundTransparency=1
    tx.Font=FB
    tx.Text=lbl
    tx.TextColor3=C.muted
    tx.TextSize=11
    tx.TextXAlignment=Enum.TextXAlignment.Left
    tx.Parent=b

    local fb=Instance.new("TextLabel")
    fb.Name="fb"
    fb.Size=UDim2.fromOffset(16,16)
    fb.Position=UDim2.fromOffset(10,9)
    fb.BackgroundTransparency=1
    fb.Font=FB
    fb.Text=lbl:sub(1,1)
    fb.TextColor3=C.muted
    fb.TextSize=13
    fb.Parent=b

    task.spawn(function()
        task.wait(1)
        if ic.IsLoaded then
            fb.Visible=false
        end
    end)

    b.MouseButton1Click:Connect(function()
        show(nm)
    end)

    navs[nm]=b

    local p=Instance.new("Frame")
    p.Name=nm
    p.Size=UDim2.new(1,-RAIL_W,1,0)
    p.Position=UDim2.fromOffset(RAIL_W,0)
    p.BackgroundTransparency=1
    p.Visible=false
    p.Parent=shell

    pages[nm]=p
    return p
end

local pTrade=page("trade","TRADE","rbxassetid://6034684949")
local pAuto=page("auto","AUTO TRADE","rbxassetid://6034509993")
local pPets=page("pets","PET TOOLS","rbxassetid://6031225819")
local pSet=page("settings","SETTINGS","rbxassetid://6031280882")

local bagStatus=Instance.new("TextLabel")
bagStatus.Name="InventoryStatus"
bagStatus.LayoutOrder=100
bagStatus.Size=UDim2.new(1,0,0,58)
bagStatus.BackgroundTransparency=1
bagStatus.Font=FN
bagStatus.TextColor3=C.muted
bagStatus.TextSize=10
bagStatus.TextWrapped=true
bagStatus.Text="BAG: waiting..."
bagStatus.Parent=rail

local function reportBag(info)
    if not info then return end
    bagStatus.Text="BAG: "..tostring(info.total).." items\n"..info.source..
        (info.skipped>0 and ("\nSkipped: "..info.skipped) or "")
    bagStatus.TextColor3=info.skipped>0 and C.amber or C.green
    local message="Inventory source="..info.source.." total="..info.total..
        " shown="..info.shown.." skipped="..info.skipped
    local counts={}
    for _,c in ipairs(ALL_CATS) do
        table.insert(counts,c.key.."="..tostring(info.categories[c.key] or 0))
    end
    message=message.."\n"..table.concat(counts," | ")
    print("[EXAUDDD] "..message)
    pcall(function() writefile("exauddd_inventory_status.txt",message) end)
end


-- =========================================================
-- LOG
-- =========================================================

local function mklog(par)
    local col=true

    local st=Instance.new("Frame")
    st.Size=UDim2.new(1,-20,0,36)
    st.Position=UDim2.new(0,10,1,-40)
    st.BackgroundColor3=C.panel
    st.BorderSizePixel=0
    st.Parent=par
    st.ClipsDescendants=true
    corner(st,8)
    tr(st)

    local lb=Instance.new("ScrollingFrame")
    lb.Size=UDim2.new(1,-8,1,-4)
    lb.Position=UDim2.fromOffset(4,2)
    lb.BackgroundTransparency=1
    lb.BorderSizePixel=0
    lb.ScrollBarThickness=2
    lb.ScrollBarImageColor3=C.muted
    lb.CanvasSize=UDim2.new()
    lb.Parent=st

    local ll=Instance.new("UIListLayout")
    ll.Padding=UDim.new(0,1)
    ll.SortOrder=Enum.SortOrder.LayoutOrder
    ll.Parent=lb

    local n,rows=0,{}

    local function lg(msg,c2)
        n=n+1

        local r=Instance.new("Frame")
        r.Size=UDim2.new(1,0,0,12)
        r.BackgroundTransparency=1
        r.LayoutOrder=n
        r.Parent=lb

        local t=Instance.new("TextLabel")
        t.Size=UDim2.fromOffset(38,12)
        t.BackgroundTransparency=1
        t.Font=FL
        t.Text=os.date("%H:%M")
        t.TextColor3=C.muted
        t.TextSize=8
        t.TextXAlignment=Enum.TextXAlignment.Left
        t.Parent=r

        local m=Instance.new("TextLabel")
        m.Size=UDim2.new(1,-42,1,0)
        m.Position=UDim2.fromOffset(42,0)
        m.BackgroundTransparency=1
        m.Font=FL
        m.Text=msg
        m.TextColor3=c2 or C.info
        m.TextSize=9
        m.TextXAlignment=Enum.TextXAlignment.Left
        m.TextTruncate=Enum.TextTruncate.AtEnd
        m.Parent=r

        table.insert(rows,r)

        while #rows>150 do
            rows[1]:Destroy()
            table.remove(rows,1)
        end

        task.defer(function()
            lb.CanvasSize=UDim2.fromOffset(0,ll.AbsoluteContentSize.Y+4)
            lb.CanvasPosition=Vector2.new(
                0,
                math.max(0,lb.CanvasSize.Y.Offset-lb.AbsoluteSize.Y)
            )
        end)
    end

    st.InputBegan:Connect(function(i)
        if i.UserInputType==Enum.UserInputType.MouseButton1
        or i.UserInputType==Enum.UserInputType.Touch then

            col=not col
            st.Size=UDim2.new(1,-20,0,col and 36 or 120)
            st.Position=UDim2.new(0,10,1,col and -40 or -124)
        end
    end)

    return lg
end


-- =========================================================
-- PLAYER POPUP
-- =========================================================

local function mkplayer(par,y)
    local tgt=nil

    local btn=Instance.new("TextButton")
    btn.Size=UDim2.fromOffset(130,26)
    btn.Position=UDim2.fromOffset(10,y)
    btn.BackgroundColor3=C.panel
    btn.BorderSizePixel=0
    btn.Font=FB
    btn.Text="▼ No target"
    btn.TextColor3=C.muted
    btn.TextSize=10
    btn.TextXAlignment=Enum.TextXAlignment.Left
    btn.AutoButtonColor=false
    btn.Parent=par
    corner(btn,7)
    tr(btn)

    local bpad=Instance.new("UIPadding")
    bpad.PaddingLeft=UDim.new(0,8)
    bpad.Parent=btn

    local pop=Instance.new("ScrollingFrame")
    pop.Size=UDim2.fromOffset(220,140)
    pop.Position=UDim2.fromOffset(10,y+28)
    pop.BackgroundColor3=C.panel
    pop.BorderSizePixel=0
    pop.ScrollBarThickness=3
    pop.ScrollBarImageColor3=C.muted
    pop.CanvasSize=UDim2.new()
    pop.Visible=false
    pop.ZIndex=20
    pop.Parent=par
    corner(pop,9)
    tr(pop)

    local pl=Instance.new("UIListLayout")
    pl.Padding=UDim.new(0,3)
    pl.SortOrder=Enum.SortOrder.LayoutOrder
    pl.Parent=pop

    local pp=Instance.new("UIPadding")
    pp.PaddingTop=UDim.new(0,4)
    pp.PaddingLeft=UDim.new(0,4)
    pp.PaddingRight=UDim.new(0,4)
    pp.Parent=pop

    local pR={}

    local sendBtn=Instance.new("TextButton")
    sendBtn.Size=UDim2.fromOffset(76,26)
    sendBtn.Position=UDim2.fromOffset(146,y)
    sendBtn.BackgroundColor3=C.green
    sendBtn.BorderSizePixel=0
    sendBtn.Font=FB
    sendBtn.Text="SEND TRADE"
    sendBtn.TextColor3=C.bg
    sendBtn.TextSize=9
    sendBtn.Visible=false
    sendBtn.Parent=par
    corner(sendBtn,7)

    local function rebuild()
        for _,r in ipairs(pR) do
            r:Destroy()
        end

        pR={}

        for i,p2 in ipairs(Players:GetPlayers()) do
            if p2~=LP then

                local r=Instance.new("TextButton")
                r.Size=UDim2.new(1,0,0,30)
                r.BackgroundColor3=C.cell
                r.BorderSizePixel=0
                r.Text=""
                r.LayoutOrder=i
                r.Parent=pop
                corner(r,7)

                local av=Instance.new("ImageLabel")
                av.Size=UDim2.fromOffset(24,24)
                av.Position=UDim2.fromOffset(4,3)
                av.BackgroundColor3=C.card
                av.BorderSizePixel=0
                av.ScaleType=Enum.ScaleType.Crop
                av.Parent=r
                corner(av,6)

                task.spawn(function()
                    pcall(function()
                        av.Image=Players:GetUserThumbnailAsync(
                            p2.UserId,
                            Enum.ThumbnailType.HeadShot,
                            Enum.ThumbnailSize.Size48x48
                        )
                    end)
                end)

                local dn=Instance.new("TextLabel")
                dn.Size=UDim2.new(1,-36,0,13)
                dn.Position=UDim2.fromOffset(32,3)
                dn.BackgroundTransparency=1
                dn.Font=FB
                dn.TextSize=10
                dn.TextColor3=C.text
                dn.TextXAlignment=Enum.TextXAlignment.Left
                dn.TextTruncate=Enum.TextTruncate.AtEnd
                dn.Text=p2.DisplayName
                dn.Parent=r

                local un=Instance.new("TextLabel")
                un.Size=UDim2.new(1,-36,0,11)
                un.Position=UDim2.fromOffset(32,16)
                un.BackgroundTransparency=1
                un.Font=FN
                un.TextSize=8
                un.TextColor3=C.muted
                un.TextXAlignment=Enum.TextXAlignment.Left
                un.Text="@"..p2.Name
                un.Parent=r

                r.MouseButton1Click:Connect(function()
                    tgt=p2
                    btn.Text="▼ "..p2.DisplayName
                    btn.TextColor3=C.text
                    sendBtn.Visible=true
                    pop.Visible=false
                end)

                table.insert(pR,r)
            end
        end

        pop.CanvasSize=UDim2.fromOffset(0,pl.AbsoluteContentSize.Y+8)
    end

    btn.MouseButton1Click:Connect(function()
        pop.Visible=not pop.Visible
        if pop.Visible then
            rebuild()
        end
    end)

    sendBtn.MouseButton1Click:Connect(function()
        if petWork then return end
        if tgt
        and tgt.Parent
        and Rem["TradeAPI/SendTradeRequest"]
        and Rem["TradeAPI/SendTradeRequest"].ok then

            pcall(function()
                Rem["TradeAPI/SendTradeRequest"].ref:FireServer(tgt)
            end)

            sendBtn.Text="SENT"
            sendBtn.BackgroundColor3=C.muted

            task.delay(3,function()
                sendBtn.Text="SEND TRADE"
                sendBtn.BackgroundColor3=C.green
            end)
        end
    end)

    return {
        get=function()
            return tgt
        end,

        set=function(p2)
            tgt=p2

            if p2 then
                btn.Text="▼ "..p2.DisplayName
                btn.TextColor3=C.text
                sendBtn.Visible=true
            end
        end
    }
end


-- =========================================================
-- CATEGORY POPUP
-- =========================================================

local function mkcat(par,y,def,onChange)
    local act={}

    for k,v in pairs(def) do
        act[k]=v
    end

    local btn=Instance.new("TextButton")
    btn.Size=UDim2.fromOffset(80,26)
    btn.Position=UDim2.new(1,-90,0,y)
    btn.BackgroundColor3=C.panel
    btn.BorderSizePixel=0
    btn.Font=FB
    btn.Text="CATEGORY"
    btn.TextColor3=C.dim
    btn.TextSize=9
    btn.Parent=par
    corner(btn,7)
    tr(btn)

    local pop=Instance.new("Frame")
    pop.Size=UDim2.fromOffset(140,0)
    pop.Position=UDim2.new(1,-150,0,y+28)
    pop.BackgroundColor3=C.panel
    pop.BorderSizePixel=0
    pop.Visible=false
    pop.ZIndex=25
    pop.Parent=par
    corner(pop,9)
    tr(pop)

    local cl=Instance.new("UIListLayout")
    cl.Padding=UDim.new(0,2)
    cl.SortOrder=Enum.SortOrder.LayoutOrder
    cl.Parent=pop

    local cp=Instance.new("UIPadding")
    cp.PaddingTop=UDim.new(0,4)
    cp.PaddingLeft=UDim.new(0,4)
    cp.PaddingRight=UDim.new(0,4)
    cp.PaddingBottom=UDim.new(0,4)
    cp.Parent=pop

    for ci,ci2 in ipairs(ALL_CATS) do
        local r=Instance.new("TextButton")
        r.Size=UDim2.new(1,0,0,20)
        r.BackgroundColor3=act[ci2.key] and C.cellOn or C.cell
        r.BorderSizePixel=0
        r.Font=FB
        r.Text=ci2.label
        r.TextColor3=act[ci2.key] and C.text or C.muted
        r.TextSize=9
        r.LayoutOrder=ci
        r.Parent=pop
        corner(r,5)

        r.MouseButton1Click:Connect(function()
            if act[ci2.key] then
                act[ci2.key]=nil
                r.BackgroundColor3=C.cell
                r.TextColor3=C.muted
            else
                act[ci2.key]=true
                r.BackgroundColor3=C.cellOn
                r.TextColor3=C.text
            end

            if onChange then
                onChange(act)
            end
        end)
    end

    pop.Size=UDim2.fromOffset(140,#ALL_CATS*20+(#ALL_CATS-1)*2+8)

    btn.MouseButton1Click:Connect(function()
        pop.Visible=not pop.Visible
    end)

    return {
        get=function()
            return act
        end
    }
end


-- =========================================================
-- GRID
-- =========================================================

local function mkgrid(par,top,bottom,gridId,catpop)
    local bulkSelection=gridId=="auto"
    local queueRemaining
    local ALL,STACKS={},{}
    local picked={}
    local search,fRar,fTyp="",{},{}
    local rendering=false
    local render
    local loading=false
    local loadStatus="Waiting for inventory..."
    local emL

    -- Read data separately from GUI construction so failures cannot abort
    -- creation of the other pages.
    local function reload()
        if loading or not gui.Parent then return false end
        loading=true
        loadStatus="Loading inventory..."
        if render then render() end
        local ok,st,arr,info=pcall(function()
            return build_stacks(catpop.get())
        end)
        loading=false
        if not gui.Parent then return false end
        if ok then
            STACKS,ALL=st,arr
            -- Remove stale selections on refresh; never reuse missing IDs.
            for key,n in pairs(picked) do
                local stack=STACKS[key]
                if not stack then picked[key]=nil
                else picked[key]=math.min(n,#stack.uniques) end
            end
            loadStatus=info.total==0 and "Bag data loaded but no items found. Tap refresh." or
                (#arr==0 and "No items in selected categories." or nil)
            reportBag(info)
        else
            STACKS,ALL,picked={},{},{}
            loadStatus="Inventory unavailable. Tap refresh.\nSee console / exaud_kaitun_crashes.txt."
            bagStatus.Text="BAG: unavailable"
            bagStatus.TextColor3=C.red
            logcrash(gridId.." inventory: "..tostring(st))
            pcall(function() writefile("exauddd_inventory_status.txt","Inventory unavailable: see console") end)
        end
        return ok,info and info.total or 0
    end

    local function any(t)
        return next(t)~=nil
    end

    local function visible()
        if search=="" and not any(fRar) and not any(fTyp) then
            return ALL
        end

        local out={}

        for _,s in ipairs(ALL) do
            local ok=true

            if search~="" then
                local terms={}

                for term in search:gmatch("[^,]+") do
                    local t=term:match("^%s*(.-)%s*$")

                    if t~="" then
                        table.insert(terms,t:lower())
                    end
                end

                if #terms>0 then
                    local found=false

                    for _,t in ipairs(terms) do
                        if s.name:lower():find(t,1,true) then
                            found=true
                            break
                        end
                    end

                    if not found then
                        ok=false
                    end
                end
            end

            if any(fRar) and not fRar[s.rarity] then
                ok=false
            end

            if any(fTyp) and not fTyp[s.tag] then
                ok=false
            end

            if ok then
                table.insert(out,s)
            end
        end

        return out
    end

    local function tpick()
        local n=0
        for _,c in pairs(picked) do
            n=n+c
        end
        return n
    end

    local function pickLimit(stack)
        if not stack then return 0 end
        local owned=#stack.uniques
        if bulkSelection then return owned end
        return math.max(0,math.min(owned,MAX_OFFER-tpick()+(picked[stack.key] or 0)))
    end

    local function pickStatus()
        local count=tpick()
        if bulkSelection then
            if queueRemaining~=nil then count=queueRemaining end
            return tostring(count).." | "..tostring(math.ceil(count/MAX_OFFER)).."T"
        end
        return tostring(count).."/"..MAX_OFFER
    end

    local sb=Instance.new("TextBox")
    sb.Size=UDim2.new(1,-278,0,26)
    sb.Position=UDim2.fromOffset(10,top)
    sb.BackgroundColor3=C.panel
    sb.BorderSizePixel=0
    sb.Font=FN
    sb.PlaceholderText="Search (ride, fly)"
    sb.Text=""
    sb.TextColor3=C.text
    sb.PlaceholderColor3=C.muted
    sb.TextSize=10
    sb.ClearTextOnFocus=false
    sb.Parent=par
    corner(sb,7)
    tr(sb)

    local fillB=Instance.new("TextButton")
    fillB.Size=UDim2.fromOffset(46,26)
    fillB.Position=UDim2.new(1,-262,0,top)
    fillB.BackgroundColor3=C.panel
    fillB.BorderSizePixel=0
    fillB.Font=FB
    fillB.Text="FILL 18"
    fillB.TextColor3=C.amber
    fillB.TextSize=9
    fillB.Parent=par
    corner(fillB,7)
    tr(fillB)

    local clrB=Instance.new("TextButton")
    clrB.Size=UDim2.fromOffset(40,26)
    clrB.Position=UDim2.new(1,-212,0,top)
    clrB.BackgroundColor3=C.panel
    clrB.BorderSizePixel=0
    clrB.Font=FB
    clrB.Text="CLEAR"
    clrB.TextColor3=C.muted
    clrB.TextSize=9
    clrB.Parent=par
    corner(clrB,7)
    tr(clrB)

    local filtB=Instance.new("TextButton")
    filtB.Size=UDim2.fromOffset(48,26)
    filtB.Position=UDim2.new(1,-168,0,top)
    filtB.BackgroundColor3=C.panel
    filtB.BorderSizePixel=0
    filtB.Font=FB
    filtB.Text="FILTER"
    filtB.TextColor3=C.dim
    filtB.TextSize=9
    filtB.Parent=par
    corner(filtB,7)
    tr(filtB)

    local refB=Instance.new("TextButton")
    refB.Size=UDim2.fromOffset(26,26)
    refB.Position=UDim2.new(1,-116,0,top)
    refB.BackgroundColor3=C.panel
    refB.BorderSizePixel=0
    refB.Font=FB
    refB.Text="⟳"
    refB.TextColor3=C.green
    refB.TextSize=14
    refB.Parent=par
    corner(refB,7)
    tr(refB)

    local dw=Instance.new("Frame")
    dw.Size=UDim2.new(1,-20,0,60)
    dw.Position=UDim2.fromOffset(10,top+30)
    dw.BackgroundColor3=C.panel
    dw.BorderSizePixel=0
    dw.Visible=false
    dw.Parent=par
    corner(dw,8)
    tr(dw)

    local dP=Instance.new("UIPadding")
    dP.PaddingTop=UDim.new(0,4)
    dP.PaddingLeft=UDim.new(0,6)
    dP.Parent=dw

    local dL=Instance.new("UIListLayout")
    dL.Padding=UDim.new(0,2)
    dL.SortOrder=Enum.SortOrder.LayoutOrder
    dL.Parent=dw

    local function cL(t,o)
        local l=Instance.new("TextLabel")
        l.Size=UDim2.new(1,0,0,9)
        l.BackgroundTransparency=1
        l.Font=FN
        l.Text=t
        l.TextColor3=C.muted
        l.TextSize=7
        l.TextXAlignment=Enum.TextXAlignment.Left
        l.LayoutOrder=o
        l.Parent=dw
    end

    local function cR(o)
        local f=Instance.new("Frame")
        f.Size=UDim2.new(1,0,0,16)
        f.BackgroundTransparency=1
        f.LayoutOrder=o
        f.Parent=dw

        local l=Instance.new("UIListLayout")
        l.FillDirection=Enum.FillDirection.Horizontal
        l.Padding=UDim.new(0,2)
        l.SortOrder=Enum.SortOrder.LayoutOrder
        l.Parent=f

        return f
    end

    cL("RARITY",1)
    local rR=cR(2)

    cL("TYPE",3)
    local rT=cR(4)

    local cn=0

    local function chip(p2,lb,col,set,key)
        cn=cn+1

        local b=Instance.new("TextButton")
        b.Size=UDim2.fromOffset(#lb*6+10,14)
        b.BackgroundColor3=C.chip
        b.BorderSizePixel=0
        b.Font=FB
        b.Text=lb
        b.TextColor3=C.muted
        b.TextSize=7
        b.LayoutOrder=cn
        b.Parent=p2
        corner(b,7)

        b.MouseButton1Click:Connect(function()
            if set[key] then
                set[key]=nil
                b.BackgroundColor3=C.chip
                b.TextColor3=C.muted
            else
                set[key]=true
                b.BackgroundColor3=col
                b.TextColor3=C.bg
            end

            if render then
                render()
            end
        end)
    end

    for _,r in ipairs(RARS) do
        chip(rR,nice(r):upper(),RCOL[r],fRar,r)
    end

    for _,t in ipairs(TYPS) do
        chip(rT,t,C.green,fTyp,t)
    end

    local gridTop=top+28

    local grid=Instance.new("ScrollingFrame")
    grid.Position=UDim2.fromOffset(8,gridTop)
    grid.Size=UDim2.new(1,-16,1,-(gridTop+bottom))
    grid.BackgroundColor3=C.panel
    grid.BorderSizePixel=0
    grid.ScrollBarThickness=3
    grid.ScrollBarImageColor3=C.green
    grid.CanvasSize=UDim2.new()
    grid.Parent=par
    corner(grid,9)
    tr(grid)

    local gl=Instance.new("UIGridLayout")
    gl.CellSize=UDim2.fromOffset(76,86)
    gl.CellPadding=UDim2.fromOffset(3,3)
    gl.SortOrder=Enum.SortOrder.LayoutOrder
    gl.Parent=grid

    local gP=Instance.new("UIPadding")
    gP.PaddingTop=UDim.new(0,4)
    gP.PaddingLeft=UDim.new(0,4)
    gP.PaddingBottom=UDim.new(0,4)
    gP.Parent=grid

    emL=Instance.new("TextLabel")
    emL.Size=grid.Size
    emL.Position=grid.Position
    emL.TextWrapped=true
    emL.BackgroundTransparency=1
    emL.Font=FN
    emL.Text="No items match"
    emL.TextColor3=C.muted
    emL.TextSize=11
    emL.Visible=false
    emL.Parent=par

    local selC=Instance.new("TextLabel")
    selC.Size=UDim2.fromOffset(bulkSelection and 74 or 46,22)
    selC.Position=UDim2.new(1,bulkSelection and -84 or -56,0,top+2)
    selC.BackgroundColor3=C.green
    selC.BorderSizePixel=0
    selC.Font=FB
    selC.TextSize=9
    selC.TextColor3=C.bg
    selC.Text=pickStatus()
    selC.ZIndex=5
    selC.Parent=par
    corner(selC,7)


    -- QUANTITY PICKER

    local ov=Instance.new("TextButton")
    ov.Size=UDim2.fromScale(1,1)
    ov.BackgroundColor3=Color3.new(0,0,0)
    ov.BackgroundTransparency=0.45
    ov.Text=""
    ov.Visible=false
    ov.ZIndex=30
    ov.AutoButtonColor=false
    ov.Parent=root
    corner(ov,16)

    local qb=Instance.new("Frame")
    qb.Size=UDim2.fromOffset(250,170)
    qb.Position=UDim2.new(0.5,-125,0.5,-85)
    qb.BackgroundColor3=C.panel
    qb.BorderSizePixel=0
    qb.ZIndex=31
    qb.Parent=ov
    corner(qb,12)

    local qI=Instance.new("ImageLabel")
    qI.Size=UDim2.fromOffset(40,40)
    qI.Position=UDim2.fromOffset(10,10)
    qI.BackgroundColor3=C.cell
    qI.BorderSizePixel=0
    qI.ScaleType=Enum.ScaleType.Fit
    qI.ZIndex=32
    qI.Parent=qb
    corner(qI,8)

    local qN=Instance.new("TextLabel")
    qN.Size=UDim2.fromOffset(175,16)
    qN.Position=UDim2.fromOffset(58,12)
    qN.BackgroundTransparency=1
    qN.Font=FB
    qN.TextSize=12
    qN.TextColor3=C.text
    qN.TextXAlignment=Enum.TextXAlignment.Left
    qN.TextTruncate=Enum.TextTruncate.AtEnd
    qN.ZIndex=32
    qN.Parent=qb

    local qS=Instance.new("TextLabel")
    qS.Size=UDim2.fromOffset(175,12)
    qS.Position=UDim2.fromOffset(58,29)
    qS.BackgroundTransparency=1
    qS.Font=FN
    qS.TextSize=9
    qS.TextColor3=C.muted
    qS.TextXAlignment=Enum.TextXAlignment.Left
    qS.ZIndex=32
    qS.Parent=qb

    local qV=Instance.new("TextBox")
    qV.Size=UDim2.fromOffset(80,34)
    qV.Position=UDim2.fromOffset(85,60)
    qV.BackgroundColor3=C.cell
    qV.BorderSizePixel=0
    qV.Font=FT
    qV.TextSize=16
    qV.TextColor3=C.text
    qV.Text="1"
    qV.ClearTextOnFocus=false
    qV.ZIndex=32
    qV.Parent=qb
    corner(qV,8)

    local function qbt(x,t)
        local b=Instance.new("TextButton")
        b.Size=UDim2.fromOffset(54,34)
        b.Position=UDim2.fromOffset(x,60)
        b.BackgroundColor3=C.cell
        b.BorderSizePixel=0
        b.Font=FT
        b.Text=t
        b.TextColor3=C.green
        b.TextSize=14
        b.ZIndex=32
        b.Parent=qb
        corner(b,8)
        return b
    end

    local qMn,qPl=qbt(10,"-"),qbt(186,"+")

    local qRm=Instance.new("TextButton")
    qRm.Size=UDim2.fromOffset(68,28)
    qRm.Position=UDim2.fromOffset(10,106)
    qRm.BackgroundColor3=C.cell
    qRm.BorderSizePixel=0
    qRm.Font=FB
    qRm.Text="REMOVE"
    qRm.TextColor3=C.red
    qRm.TextSize=9
    qRm.ZIndex=32
    qRm.Parent=qb
    corner(qRm,7)

    local qMx=Instance.new("TextButton")
    qMx.Size=UDim2.fromOffset(68,28)
    qMx.Position=UDim2.fromOffset(84,106)
    qMx.BackgroundColor3=C.cell
    qMx.BorderSizePixel=0
    qMx.Font=FB
    qMx.Text="ALL"
    qMx.TextColor3=C.amber
    qMx.TextSize=9
    qMx.ZIndex=32
    qMx.Parent=qb
    corner(qMx,7)

    local qAd=Instance.new("TextButton")
    qAd.Size=UDim2.fromOffset(82,28)
    qAd.Position=UDim2.fromOffset(158,106)
    qAd.BackgroundColor3=C.green
    qAd.BorderSizePixel=0
    qAd.Font=FT
    qAd.Text="ADD"
    qAd.TextColor3=C.bg
    qAd.TextSize=10
    qAd.ZIndex=32
    qAd.Parent=qb
    corner(qAd,7)

    local qCur

    local function clQ(n)
        if not qCur then return 1 end

        -- Re-resolve the stack after any inventory refresh. Explicit ALL or
        -- typed quantity can select every owned unit in Auto Trade.
        local stack=STACKS[qCur.key]
        if not stack then return 0 end
        return math.clamp(
            math.floor(tonumber(n) or 1),
            0,
            pickLimit(stack)
        )
    end

    local function sQ(n)
        qV.Text=tostring(clQ(n))
    end

    local function oQ(s)
        qCur=s
        qI.Image=s.image~="" and s.image or ""
        qN.Text=s.name
        qS.Text=s.tag.."  "..nice(s.rarity).."  own "..#s.uniques

        sQ(
            picked[s.key]
            -- Opening the picker still defaults to at most one batch.
            -- ALL or entering a larger quantity is an explicit bulk choice.
            or math.min(MAX_OFFER,pickLimit(s))
        )

        ov.Visible=true
    end

    qMn.MouseButton1Click:Connect(function()
        sQ((tonumber(qV.Text) or 1)-1)
    end)

    qPl.MouseButton1Click:Connect(function()
        sQ((tonumber(qV.Text) or 0)+1)
    end)

    qMx.MouseButton1Click:Connect(function()
        local stack=qCur and STACKS[qCur.key]
        sQ(stack and pickLimit(stack) or 0)
    end)

    qV.FocusLost:Connect(function()
        sQ(qV.Text)
    end)

    ov.MouseButton1Click:Connect(function()
        ov.Visible=false
    end)

    qRm.MouseButton1Click:Connect(function()
        if queueRemaining~=nil then return end
        if qCur then
            picked[qCur.key]=nil
        end
        ov.Visible=false
        if render then render() end
    end)

    qAd.MouseButton1Click:Connect(function()
        if queueRemaining~=nil or not qCur then return end

        local n=clQ(qV.Text)

        if n<=0 then
            picked[qCur.key]=nil
        else
            picked[qCur.key]=n
        end

        ov.Visible=false

        if render then
            render()
        end
    end)

    local cells={}

    function render()
        if rendering then return end
        rendering=true
        local ok,err=pcall(function()

        for _,c in ipairs(cells) do
            c:Destroy()
        end

        cells={}

        local vis=visible()
        emL.Text=loadStatus or "No items match"
        emL.Visible=(#vis==0)

        for i,s in ipairs(vis) do
            local n=picked[s.key] or 0

            local cell=Instance.new("TextButton")
            cell.BackgroundColor3=n>0 and C.cellOn or C.cell
            cell.BorderSizePixel=0
            cell.Text=""
            cell.LayoutOrder=i
            cell.AutoButtonColor=false
            cell.Parent=grid
            table.insert(cells,cell)
            corner(cell,8)

            if s.rarity=="ultra_rare" or s.rarity=="legendary" then
                local g2=Instance.new("UIStroke")
                g2.Color=RCOL[s.rarity]
                g2.Thickness=1.5
                g2.Transparency=0.6
                g2.Parent=cell
            end

            local strip=Instance.new("Frame")
            strip.Size=UDim2.new(1,-12,0,3)
            strip.Position=UDim2.fromOffset(6,3)
            strip.BackgroundColor3=RCOL[s.rarity] or C.muted
            strip.BorderSizePixel=0
            strip.Parent=cell
            corner(strip,2)

            local img=Instance.new("ImageLabel")
            img.Size=UDim2.fromOffset(38,38)
            img.Position=UDim2.new(0.5,-19,0,10)
            img.BackgroundTransparency=1
            img.Image=s.image~="" and s.image or "rbxassetid://6031225819"

            if s.image=="" then
                img.ImageColor3=C.muted
            end

            img.ScaleType=Enum.ScaleType.Fit
            img.Parent=cell

            local nm=Instance.new("TextLabel")
            nm.Size=UDim2.new(1,-4,0,11)
            nm.Position=UDim2.fromOffset(2,50)
            nm.BackgroundTransparency=1
            nm.Font=FB
            nm.TextSize=7
            nm.TextColor3=C.text
            nm.TextTruncate=Enum.TextTruncate.AtEnd
            nm.Text=s.name
            nm.Parent=cell

            local ct=
                n>0
                and (#s.uniques..">"..n)
                or (s.tag.." x"..#s.uniques)

            local meta=Instance.new("TextLabel")
            meta.Size=UDim2.new(1,-4,0,10)
            meta.Position=UDim2.fromOffset(2,62)
            meta.BackgroundTransparency=1
            meta.Font=FN
            meta.TextSize=7
            meta.TextColor3=n>0 and C.text or C.muted
            meta.Text=ct
            meta.Parent=cell

            if n>0 then
                local edge=Instance.new("Frame")
                edge.Size=UDim2.new(0,3,1,-8)
                edge.Position=UDim2.fromOffset(0,4)
                edge.BackgroundColor3=C.green
                edge.BorderSizePixel=0
                edge.Parent=cell
                corner(edge,2)

                local badge=Instance.new("TextLabel")
                badge.Size=UDim2.fromOffset(22,14)
                badge.Position=UDim2.new(1,-26,0,8)
                badge.BackgroundColor3=C.green
                badge.BorderSizePixel=0
                badge.Font=FB
                badge.TextSize=8
                badge.TextColor3=C.bg
                badge.Text=tostring(n)
                badge.Parent=cell
                corner(badge,7)
            end

            if s.tag:find("M") then
                local st2=Instance.new("TextLabel")
                st2.Size=UDim2.fromOffset(10,10)
                st2.Position=UDim2.fromOffset(2,2)
                st2.BackgroundTransparency=1
                st2.Font=FT
                st2.Text="*"
                st2.TextColor3=C.amber
                st2.TextSize=10
                st2.Parent=cell

            elseif s.tag:find("N") then
                local st2=Instance.new("TextLabel")
                st2.Size=UDim2.fromOffset(8,8)
                st2.Position=UDim2.fromOffset(2,2)
                st2.BackgroundTransparency=1
                st2.Font=FB
                st2.Text="*"
                st2.TextColor3=C.green
                st2.TextSize=8
                st2.Parent=cell
            end

            local lt=0

            cell.MouseButton1Click:Connect(function()
                if queueRemaining~=nil then return end
                local now=tick()

                if now-lt<0.35 then
                    -- Keep quick double-tap to a single batch, so the
                    -- whole stock is selected only explicitly in the picker.
                    picked[s.key]=math.min(MAX_OFFER,pickLimit(s))

                    if render then
                        render()
                    end
                else
                    lt=now

                    task.delay(0.36,function()
                        if queueRemaining==nil and tick()-lt>=0.35 then
                            oQ(s)
                        end
                    end)
                end
            end)

        end

        grid.CanvasSize=UDim2.fromOffset(0,gl.AbsoluteContentSize.Y+10)
        selC.Text=pickStatus()

        end)
        rendering=false
        if not ok then
            for _,c in ipairs(cells) do
                pcall(function() c:Destroy() end)
            end
            cells={}
            STACKS,ALL,picked={},{},{}
            loadStatus="Inventory display error. Tap refresh.\nSee console / exaud_kaitun_crashes.txt."
            emL.Text=loadStatus
            emL.Visible=true
            selC.Text=pickStatus()
            logcrash(gridId.." display: "..tostring(err))
        end
    end

    local dbT=0

    local function dbR()
        dbT=tick()
        local t=dbT

        task.delay(0.15,function()
            if dbT==t and render then
                render()
            end
        end)
    end

    sb:GetPropertyChangedSignal("Text"):Connect(function()
        search=sb.Text
        dbR()
    end)

    filtB.MouseButton1Click:Connect(function()
        local o=not dw.Visible

        dw.Visible=o
        filtB.Text=o and "HIDE" or "FILTER"
        filtB.TextColor3=o and C.green or C.dim

        local gt=o and (top+30+64) or gridTop

        grid.Position=UDim2.fromOffset(10,gt)
        grid.Size=UDim2.new(1,-20,1,-(gt+bottom))
        emL.Position=grid.Position
        emL.Size=grid.Size

        task.defer(render)
    end)

    clrB.MouseButton1Click:Connect(function()
        if queueRemaining~=nil then return end
        picked={}
        render()
    end)

    refB.MouseButton1Click:Connect(function()
        if loading or queueRemaining~=nil then return end
        reload()
        picked={}
        render()
    end)

    fillB.MouseButton1Click:Connect(function()
        if queueRemaining~=nil then return end
        local rem=MAX_OFFER-tpick()

        if rem<=0 then
            return
        end

        local vis=visible()
        local sorted={}

        for _,s in ipairs(vis) do
            table.insert(sorted,s)
        end

        table.sort(sorted,function(a,b)
            return #a.uniques>#b.uniques
        end)

        for _,s in ipairs(sorted) do
            if rem<=0 then
                break
            end

            local al=picked[s.key] or 0
            local av=#s.uniques-al

            if av>0 then
                local take=math.min(av,rem)
                picked[s.key]=al+take
                rem=rem-take
            end
        end

        render()
    end)

    render()

    return {
        render=render,

        refresh=function()
            local ok,total=reload()
            render()
            return ok,total
        end,

        stacks=function()
            return STACKS
        end,

        picked=function()
            return picked
        end,

        total=tpick,

        setQueueRemaining=function(n)
            if not bulkSelection then return end
            queueRemaining=n
            if n~=nil then ov.Visible=false end
            selC.Text=pickStatus()
        end,

        clear=function()
            picked={}
            render()
        end,

        -- pilih dari web: {{name="Dog",count=4},{name="Neon Cat",count=1}}
        pickNames=function(list,partial)
            local chosen={}
            for _,want in ipairs(list) do
                local name=tostring(want.name or ""):lower():match("^%s*(.-)%s*$")
                local need=tonumber(want.count)
                if name=="" or not need or need<1 or need%1~=0 or need>1000 then return nil,"Isi item tidak valid" end
                -- awalan: "neon"/"mega", lalu "fr"/"fly"/"ride". Nama polos = pet biasa saja.
                local kind,flag="",""
                if name:sub(1,5)=="neon " then kind,name="N",name:sub(6)
                elseif name:sub(1,5)=="mega " then kind,name="M",name:sub(6) end
                for _,f in ipairs({{"fr ","FR"},{"fly ","F"},{"ride ","R"}}) do
                    if name:sub(1,#f[1])==f[1] then flag,name=f[2],name:sub(#f[1]+1) break end
                end
                local tag=kind..flag
                if tag=="" then tag="NP" end
                local keys={}
                for key,s in pairs(STACKS) do
                    if tostring(s.name):lower()==name and (s.category=="pets" and s.tag==tag
                        or s.category~="pets" and kind=="" and flag=="") then keys[#keys+1]=key end
                end
                table.sort(keys)
                for _,key in ipairs(keys) do
                    local n=math.min(need,#STACKS[key].uniques-(chosen[key] or 0))
                    if n>0 then chosen[key]=(chosen[key] or 0)+n need=need-n end
                end
                if need>0 and not partial then return nil,"Item tidak cukup: "..tostring(want.name) end
            end
            if not next(chosen) then return nil,"Tidak ada item yang diminta di HP ini" end
            picked=chosen
            render()
            return true
        end,

        -- Trade Hub: pilih unique tertentu (hasil aturan item)
        pickUniques=function(list)
            STACKS["__hub"]={key="__hub",name="__hub",tag="",category="hub",image="",rarity="",uniques=list}
            picked={__hub=#list}
            render()
        end,

        get_uniques=function()
            local out={}

            for key,n in pairs(picked) do
                local s=STACKS[key]

                if s then
                    for i=1,math.min(n,#s.uniques) do
                        table.insert(out,s.uniques[i])
                    end
                end
            end

            return out
        end,

        get_chunks=function()
            local all={}

            for key,n in pairs(picked) do
                local s=STACKS[key]

                if s then
                    for i=1,math.min(n,#s.uniques) do
                        table.insert(all,s.uniques[i])
                    end
                end
            end

            local ch={}

            for i=1,#all,MAX_OFFER do
                local c={}

                for j=i,math.min(i+MAX_OFFER-1,#all) do
                    table.insert(c,all[j])
                end

                table.insert(ch,c)
            end

            return ch,#all
        end,

        setCatFilter=function()
            reload()
            render()
        end
    }
end


-- =========================================================
-- TRADE TAB
-- =========================================================

local trLogStrip
local function trLog(msg,col) end

local trGrid

local trPl=mkplayer(pTrade,6)

local trCat=mkcat(
    pTrade,
    6,
    Config.trade_cats,
    function(f)
        Config.trade_cats=f
        scfg()

        if trGrid then
            trGrid.setCatFilter()
        end
    end
)

local trModeQ=true

local mSw=Instance.new("Frame")
mSw.Size=UDim2.fromOffset(180,24)
mSw.Position=UDim2.new(0.5,-90,0,6)
mSw.BackgroundColor3=C.panel
mSw.BorderSizePixel=0
mSw.Parent=pTrade
corner(mSw,7)
tr(mSw)

local mQ=Instance.new("TextButton")
mQ.Size=UDim2.new(0.5,0,1,0)
mQ.BackgroundColor3=C.green
mQ.BorderSizePixel=0
mQ.Font=FB
mQ.Text="QUEUE"
mQ.TextColor3=C.bg
mQ.TextSize=9
mQ.Parent=mSw
corner(mQ,7)

local mI=Instance.new("TextButton")
mI.Size=UDim2.new(0.5,0,1,0)
mI.Position=UDim2.new(0.5,0,0,0)
mI.BackgroundColor3=C.panel
mI.BorderSizePixel=0
mI.Font=FB
mI.Text="INSTANT"
mI.TextColor3=C.muted
mI.TextSize=9
mI.Parent=mSw
corner(mI,7)

trGrid=mkgrid(pTrade,36,38,"trade",trCat)

local trFire=Instance.new("TextButton")
trFire.Size=UDim2.new(1,-16,0,30)
trFire.Position=UDim2.new(0,8,1,-34)
trFire.BackgroundColor3=C.green
trFire.BorderSizePixel=0
trFire.Font=FT
trFire.Text="PUT IN TRADE"
trFire.TextColor3=C.bg
trFire.TextSize=12
trFire.Parent=pTrade
corner(trFire,8)

local instCnt=Instance.new("TextLabel")
instCnt.Size=UDim2.new(1,-16,0,26)
instCnt.Position=UDim2.new(0,8,1,-34)
instCnt.BackgroundColor3=C.card
instCnt.BorderSizePixel=0
instCnt.Font=FT
instCnt.Text="0/"..MAX_OFFER
instCnt.TextColor3=C.text
instCnt.TextSize=13
instCnt.Visible=false
instCnt.Parent=pTrade
corner(instCnt,8)

local function swMode(q)
    trModeQ=q

    mQ.BackgroundColor3=q and C.green or C.panel
    mQ.TextColor3=q and C.bg or C.muted

    mI.BackgroundColor3=q and C.panel or C.green
    mI.TextColor3=q and C.muted or C.bg

    trFire.Visible=q
    instCnt.Visible=not q

    trGrid.clear()
end

mQ.MouseButton1Click:Connect(function()
    swMode(true)
end)

mI.MouseButton1Click:Connect(function()
    swMode(false)
end)

local function gts()
    if not UIManager then return nil end

    local ok,app=pcall(function()
        return UIManager.apps.TradeApp
    end)

    if not ok or not app then
        return nil
    end

    local o2,s=pcall(function()
        return app:_get_local_trade_state()
    end)

    return o2 and s or nil
end

local function gta()
    if not UIManager then return nil end

    local ok,app=pcall(function()
        return UIManager.apps.TradeApp
    end)

    return ok and app or nil
end

local function moc()
    local s=gts()

    if not s then
        return 0
    end

    local ok,it=pcall(function()
        return s.sender_offer.items
    end)

    return ok and type(it)=="table" and #it or 0
end

local trBusy=false

trFire.MouseButton1Click:Connect(function()
    if trBusy or petWork then return end

    local s=gts()

    if not s then
        trLog("No trade box open.",C.amber)
        return
    end

    local ch,tot=trGrid.get_chunks()

    if tot==0 then
        trLog("Nothing picked.",C.amber)
        return
    end

    local chunk=ch[1]

    trBusy=true
    trFire.Text="FILLING..."
    trFire.BackgroundColor3=C.cell

    task.spawn(function()
        local ok2,e2=pcall(function()
            trLog("Adding "..#chunk.." items...",C.green)

            for _,u in ipairs(chunk) do
                if not gts() then
                    trLog("Trade closed.",C.red)
                    break
                end

                pcall(function()
                    Rem["TradeAPI/AddItemToOffer"].ref:FireServer(u)
                end)
            end

            task.wait(0.3)

            local mc=moc()

            trLog("Offer: "..mc.."/"..MAX_OFFER,C.green)
            ps(SND.done)

            if tot>MAX_OFFER then
                trLog((tot-MAX_OFFER).." remaining for next trade.",C.amber)
            end

            trGrid.clear()
            trGrid.refresh()
        end)

        if not ok2 then
            trLog("Error: "..tostring(e2),C.red)
            logcrash("trade: "..tostring(e2))
        end

        trBusy=false
        trFire.Text="PUT IN TRADE"
        trFire.BackgroundColor3=C.green
    end)
end)

local instAdding=false

local function instAdd(stack)
    if instAdding or petWork then return end

    local s=gts()

    if not s then
        trLog("Open a trade first.",C.amber)
        return
    end

    local mc=moc()

    if mc>=MAX_OFFER then
        trLog(MAX_OFFER.."/"..MAX_OFFER.." full.",C.red)
        return
    end

    if #stack.uniques==0 then
        return
    end

    instAdding=true

    pcall(function()
        Rem["TradeAPI/AddItemToOffer"].ref:FireServer(stack.uniques[1])
    end)

    task.wait(0.08)

    instAdding=false
    instCnt.Text=(mc+1).."/"..MAX_OFFER
    instCnt.TextColor3=(mc+1)>=MAX_OFFER and C.red or C.text

    task.defer(function()
        trGrid.refresh()
    end)
end


-- =========================================================
-- AUTO TRADE TAB
-- =========================================================

local atLog=mklog(pAuto)
local atGrid

local atPl=mkplayer(pAuto,6)

local atCat=mkcat(
    pAuto,
    6,
    Config.auto_cats,
    function(f)
        Config.auto_cats=f
        scfg()

        if atGrid then
            atGrid.setCatFilter()
        end
    end
)

local autoAccept=Config.auto_accept or false
local autoRetry=Config.auto_retry~=false
local forceAll=Config.force_accept_all or false

local function tgb(x,w,txt,on,col,par,y)
    local b=Instance.new("TextButton")
    b.Size=UDim2.fromOffset(w,24)
    b.Position=UDim2.fromOffset(x,y)
    b.BackgroundColor3=C.panel
    b.BorderSizePixel=0
    b.Font=FB
    b.Text=txt
    b.TextColor3=on and (col or C.green) or C.red
    b.TextSize=9
    b.Parent=par
    corner(b,7)
    tr(b)
    return b
end

local atAcc=tgb(
    10,
    90,
    autoAccept and "ACCEPT: ON" or "ACCEPT: OFF",
    autoAccept,
    C.green,
    pAuto,
    36
)

local atRet=tgb(
    106,
    80,
    autoRetry and "RETRY: ON" or "RETRY: OFF",
    autoRetry,
    C.green,
    pAuto,
    36
)

local atFrc=tgb(
    192,
    80,
    forceAll and "FORCE: ON" or "FORCE: OFF",
    forceAll,
    C.red,
    pAuto,
    36
)

local atCount=Instance.new("TextLabel")
atCount.Size=UDim2.fromOffset(80,16)
atCount.Position=UDim2.new(1,-90,0,40)
atCount.BackgroundTransparency=1
atCount.Font=FT
atCount.Text="0 trades"
atCount.TextColor3=C.green
atCount.TextSize=11
atCount.TextXAlignment=Enum.TextXAlignment.Right
atCount.Parent=pAuto

-- ===== DAFTAR USERNAME YANG BOLEH MENERIMA AUTO TRADE (diisi di HP) =====
local Allow={}
function Allow.names()
    local list,seen={},{}
    for word in tostring(Config.trade_allow or ""):gmatch("[^,%s]+") do
        local n=word:gsub("^@",""):lower()
        if n~="" and not seen[n] then seen[n]=true list[#list+1]=n end
    end
    return list
end
-- hanya username (bukan display name, karena display name bisa ditiru)
function Allow.ok(plr)
    local list=Allow.names()
    if #list==0 then return true end
    local name=plr and tostring(plr.Name):lower()
    for _,n in ipairs(list) do if n==name then return true end end
    return false
end
-- pemain di server yang ada di daftar, urut sesuai daftar
function Allow.online()
    local out={}
    local players=game:GetService("Players"):GetPlayers()
    for _,n in ipairs(Allow.names()) do
        for _,p in ipairs(players) do
            if p~=LP and tostring(p.Name):lower()==n then out[#out+1]=p end
        end
    end
    return out
end
do
    local box=Instance.new("TextBox")
    box.Position=UDim2.fromOffset(230,6)
    box.Size=UDim2.new(1,-326,0,26)
    box.BackgroundColor3=C.card
    box.BorderSizePixel=0
    box.Font=FN
    box.TextSize=10
    box.TextColor3=C.text
    box.PlaceholderText="Username penerima (pisah koma)"
    box.ClearTextOnFocus=false
    box.ClipsDescendants=true
    box.Text=tostring(Config.trade_allow or "")
    box.Parent=pAuto
    corner(box,7)
    box.FocusLost:Connect(function()
        Config.trade_allow=box.Text:sub(1,300)
        scfg()
        local n=#Allow.names()
        atLog(n>0 and ("Hanya "..n.." username yang bisa dikirimi") or "Daftar kosong: target bebas",C.green)
    end)
end

atAcc.MouseButton1Click:Connect(function()
    autoAccept=not autoAccept
    atAcc.Text=autoAccept and "ACCEPT: ON" or "ACCEPT: OFF"
    atAcc.TextColor3=autoAccept and C.green or C.red
    Config.auto_accept=autoAccept
    scfg()
end)

atRet.MouseButton1Click:Connect(function()
    autoRetry=not autoRetry
    atRet.Text=autoRetry and "RETRY: ON" or "RETRY: OFF"
    atRet.TextColor3=autoRetry and C.green or C.red
    Config.auto_retry=autoRetry
    scfg()
end)

atFrc.MouseButton1Click:Connect(function()
    forceAll=not forceAll
    atFrc.Text=forceAll and "FORCE: ON" or "FORCE: OFF"
    atFrc.TextColor3=forceAll and C.red or C.muted
    Config.force_accept_all=forceAll
    scfg()

    atLog(
        forceAll and "FORCE: accepting ALL dialogs" or "Force off",
        forceAll and C.red or C.muted
    )
end)

atGrid=mkgrid(pAuto,64,76,"auto",atCat)

local prevBar=Instance.new("Frame")
prevBar.Size=UDim2.new(1,-16,0,18)
prevBar.Position=UDim2.new(0,8,1,-72)
prevBar.BackgroundColor3=C.card
prevBar.BorderSizePixel=0
prevBar.Parent=pAuto
corner(prevBar,7)

local prevTxt=Instance.new("TextLabel")
prevTxt.Size=UDim2.fromScale(1,1)
prevTxt.BackgroundTransparency=1
prevTxt.Font=FL
prevTxt.Text="IDLE"
prevTxt.TextColor3=C.muted
prevTxt.TextSize=9
prevTxt.Parent=prevBar

local atStartBtn=Instance.new("TextButton")
atStartBtn.Size=UDim2.new(1,-16,0,30)
atStartBtn.Position=UDim2.new(0,8,1,-38)
atStartBtn.BackgroundColor3=C.green
atStartBtn.BorderSizePixel=0
atStartBtn.Font=FT
atStartBtn.Text="START AUTO TRADE"
atStartBtn.TextColor3=C.bg
atStartBtn.TextSize=12
atStartBtn.Parent=pAuto
corner(atStartBtn,8)

local atRunning=false
local autoWorkerActive=false
local tradesDone=0

local STATES={
    IDLE="IDLE",
    REQ="REQUESTING",
    WAIT="WAITING",
    FILL="FILLING",
    NEG="NEGOTIATING",
    CONF="CONFIRMING"
}

local function upP(s2,d)
    prevTxt.Text="["..s2.."] "..(d or "")
    prevTxt.TextColor3=s2==STATES.IDLE and C.muted or C.text
end

-- Auto Trade only: compare the actual open trade's participants and the
-- local offer before any existing item-fill action. Manual Trade is unchanged.
local function sameAutoPlayer(a,b)
    if a==nil or b==nil then return false end
    if a==b then return true end
    local ok,uid1,uid2=pcall(function() return a.UserId,b.UserId end)
    return ok and type(uid1)=="number" and uid1==uid2
end

local function inspectAutoTrade(target)
    local st=gts()
    if type(st)~="table" then return nil,nil,"NO TRADE" end
    local mine,partner
    if sameAutoPlayer(st.sender,LP) then
        mine,partner=st.sender_offer,st.recipient
    elseif sameAutoPlayer(st.recipient,LP) then
        mine,partner=st.recipient_offer,st.sender
    else
        return nil,nil,"Cannot identify local participant"
    end
    if not sameAutoPlayer(partner,target) then
        return nil,nil,"Different trade target"
    end
    if type(mine)~="table" or type(mine.items)~="table" then
        -- Read-only fallback if the state does not directly expose an offer.
        local ok,offer=pcall(function() return gta():_get_my_offer() end)
        if ok then mine=offer end
    end
    if type(mine)~="table" or type(mine.items)~="table" then
        return nil,nil,"Local offer unavailable"
    end
    return st,#mine.items,nil
end

local function doAuto()
    if petWork then upP("WAITING","Pet Tools running"); return end
    if autoWorkerActive then
        upP("WAITING","Previous run is stopping")
        return
    end
    local target=atPl.get()

    -- dengan daftar username: target kosong / keluar server diisi dari daftar
    if #Allow.names()>0 and (not target or not target.Parent) then
        target=Allow.online()[1]
        if target then
            atPl.set(target)
            atLog("Target dari daftar: @"..target.Name,C.green)
        end
    end

    if target and not Allow.ok(target) then
        atLog("@"..target.Name.." tidak ada di daftar username.",C.red)
        upP("STOPPED","target di luar daftar")
        return
    end

    if not target or not target.Parent then
        atLog("No valid target.",C.red)
        return
    end

    local chunks,total=atGrid.get_chunks()

    if total==0 then
        atLog("No items picked.",C.red)
        return
    end

    atRunning=true
    autoWorkerActive=true
    atGrid.setQueueRemaining(total)
    atCount.Text="0/"..#chunks.." trades"
    atStartBtn.Text="STOP"
    atStartBtn.BackgroundColor3=C.red

    atLog(
        "Auto: "..total.." items, "..#chunks.." trade(s)",
        C.green
    )

    local startT=tick()

    task.spawn(function()
        local cursor=1
        local sentCount=0
        local stopReason

        local function failAuto(reason)
            stopReason=reason
            atLog(reason,C.red)
            pcall(function()
                warn("[EXAUDDD] Auto Trade: "..reason)
                writefile("exauddd_autotrade_status.txt",reason)
            end)
        end

        local function verifyBatchRemoved(chunk,nextChunk)
            local consecutive=0
            for attempt=1,8 do
                if not atRunning or not gui.Parent then return false,"Stopped" end
                local ok,bag=pcall(readInventory)
                if ok and type(bag)=="table" then
                    local owned={}
                    for _,group in pairs(bag) do
                        if type(group)=="table" then
                            for key,item in pairs(group) do
                                if type(item)=="table" and type(item.id)=="string" then
                                    local uid=type(key)=="string" and key or
                                        (type(item.unique)=="string" and item.unique or
                                        (type(item.unique_id)=="string" and item.unique_id or nil))
                                    if uid and uid~="" then owned[uid]=true end
                                end
                            end
                        end
                    end
                    local removed=true
                    for _,uid in ipairs(chunk) do
                        if owned[uid] then removed=false; break end
                    end
                    -- If another batch is queued, make sure those items still
                    -- exist; a transient empty snapshot is not success.
                    local nextPresent=true
                    if nextChunk then
                        for _,uid in ipairs(nextChunk) do
                            if not owned[uid] then nextPresent=false; break end
                        end
                    end
                    if removed and nextPresent then
                        consecutive=consecutive+1
                        if consecutive>=2 then return true end
                    else
                        consecutive=0
                    end
                else
                    consecutive=0
                end
                if attempt<8 then task.wait(0.75) end
            end
            return false,"Batch transfer not verified; check bag"
        end

        local ok2,e2=pcall(function()
            while atRunning and cursor<=#chunks do

                local chunk=chunks[cursor]
                local tn=cursor.."/"..#chunks
                local skip=false

                if not target.Parent then
                    atLog("Target left. Waiting...",C.amber)
                    upP("WAITING","rejoin")

                    local uid=target.UserId
                    local rej=false

                    for w=1,120 do
                        if not atRunning then
                            return
                        end

                        task.wait(2)

                        for _,p in ipairs(Players:GetPlayers()) do
                            if p.UserId==uid then
                                target=p
                                atPl.set(p)
                                rej=true
                                break
                            end
                        end

                        if rej then
                            break
                        end
                    end

                    if not rej then
                        atLog("Target gone.",C.red)
                        break
                    end

                    atLog("Rejoined.",C.green)
                end

                -- An already-open matching trade does not need another
                -- request. Do not press Accept before filling the offer.
                local opened=false
                local initial,initialCount,initialErr=inspectAutoTrade(target)
                if initial then
                    opened=true
                    atLog("["..tn.."] Using open trade",C.green)
                elseif initialErr~="NO TRADE" then
                    failAuto(initialErr)
                    break
                else
                    upP(STATES.REQ,"Trade "..tn)
                    atLog("["..tn.."] Requesting...",C.green)
                    ps(SND.click)
                    upP(STATES.WAIT,"Waiting for selected player")
                    local request=Rem["TradeAPI/SendTradeRequest"]
                    if not request or not request.ok or not request.ref then
                        failAuto("Trade request unavailable")
                        break
                    end
                    local sent,sendError=pcall(function()
                        request.ref:FireServer(target)
                    end)
                    if not sent then
                        failAuto("Trade request failed")
                        logcrash("auto request: "..tostring(sendError))
                        break
                    end
                    for w=1,120 do
                        if not atRunning or not gui.Parent then return end
                        local st,count,reason=inspectAutoTrade(target)
                        if st then
                            opened=true
                            initial,initialCount=st,count
                            break
                        elseif reason~="NO TRADE" and reason~="Local offer unavailable" then
                            failAuto(reason)
                            break
                        end
                        task.wait(0.25)
                    end
                    if stopReason then break end
                end

                if not opened then
                    atLog("["..tn.."] Timeout",C.amber)
                    ps(SND.fail)
                    if autoRetry and atRunning then
                        atLog("Retry 5s...",C.muted)
                        task.wait(5)
                    else
                        failAuto("Trade did not open")
                        break
                    end
                    skip=true
                end

                if not skip then
                    local fresh,ownCount,reason=inspectAutoTrade(target)
                    if not fresh then
                        failAuto(reason or "Trade closed before filling")
                        break
                    end
                    if fresh.current_stage~="negotiation" then
                        failAuto("Trade is not in negotiation")
                        break
                    end
                    if ownCount~=0 then
                        -- Do not mix an existing offer with the new selection.
                        failAuto("Clear your existing offer, then Start again")
                        break
                    end
                    atLog("["..tn.."] Opened",C.green)
                    upP(STATES.FILL,tn.." 0/"..#chunk)
                    local add=Rem["TradeAPI/AddItemToOffer"]
                    if not add or not add.ok or not add.ref then
                        failAuto("Add item function unavailable")
                        break
                    end
                    local filled=0
                    for ci,u in ipairs(chunk) do
                        if not atRunning or not gui.Parent then return end
                        local st,count,why=inspectAutoTrade(target)
                        if not st or st.current_stage~="negotiation" or count~=filled then
                            failAuto(why or "Offer changed before item was added")
                            break
                        end
                        -- Use the existing working manual Trade add function.
                        local sent,addError=pcall(function() add.ref:FireServer(u) end)
                        if not sent then
                            failAuto("Add item failed at "..ci.."/"..#chunk)
                            logcrash("auto add: "..tostring(addError))
                            break
                        end
                        local observed=false
                        for w=1,20 do
                            if not atRunning or not gui.Parent then return end
                            task.wait(0.15)
                            local live,n,err=inspectAutoTrade(target)
                            if not live or live.current_stage~="negotiation" then
                                failAuto(err or "Trade changed while filling")
                                break
                            end
                            if n==ci then
                                observed=true
                                break
                            elseif n~=filled then
                                failAuto("Offer changed unexpectedly")
                                break
                            end
                        end
                        if stopReason then break end
                        if not observed then
                            failAuto("Item not accepted: "..ci.."/"..#chunk)
                            break
                        end
                        filled=ci
                        upP(STATES.FILL,tn.." "..filled.."/"..#chunk)
                    end
                    -- Never proceed to the original acceptance flow after a
                    -- partial or failed fill.
                    if stopReason then break end
                    if not atRunning or not gui.Parent then return end
                    local ready,readyCount,readyErr=inspectAutoTrade(target)
                    if not ready or ready.current_stage~="negotiation" or readyCount~=#chunk or filled~=#chunk then
                        failAuto(readyErr or "Offer does not match selected quantity")
                        break
                    end
                    atLog("["..tn.."] Filled "..filled.."/"..#chunk,C.green)
                    pcall(function()
                        print("[EXAUDDD] Auto Trade: offer filled "..filled.."/"..#chunk)
                        writefile("exauddd_autotrade_status.txt","Offer filled "..filled.."/"..#chunk)
                    end)

                    upP(STATES.NEG,tn)

                    pcall(function()
                        gta():_on_accept_pressed()
                    end)

                    local negOk=false

                    for w=1,20 do
                        if not atRunning then
                            return
                        end

                        task.wait(0.5)

                        local st,n,why=inspectAutoTrade(target)
                        if not st or n~=#chunk then
                            failAuto(why or "Offer changed during negotiation")
                            skip=true
                            break
                        end
                        if st.current_stage=="confirmation" then
                            negOk=true
                            break
                        end
                        if st.current_stage=="negotiation" then
                            pcall(function() gta():_on_accept_pressed() end)
                        else
                            failAuto("Unexpected trade stage")
                            skip=true
                            break
                        end
                    end

                    if stopReason then break end
                    if not skip and negOk then
                        local finalState,finalCount,finalErr=inspectAutoTrade(target)
                        if not finalState or finalState.current_stage~="confirmation" or finalCount~=#chunk then
                            failAuto(finalErr or "Offer changed before confirmation")
                            break
                        end
                        upP(STATES.CONF,tn)

                        pcall(function()
                            gta():_on_confirm_pressed()
                        end)

                        local done=false

                        for w=1,20 do
                            if not atRunning then
                                return
                            end

                            task.wait(0.5)

                            -- The existing confirmation method is retained,
                            -- but never call it after the selected trade closes
                            -- or the local offer changes.
                            if not gts() then
                                done=true
                                break
                            end
                            local live,n,why=inspectAutoTrade(target)
                            if not live or live.current_stage~="confirmation" or n~=#chunk then
                                failAuto(why or "Offer changed during confirmation")
                                break
                            end
                            pcall(function() gta():_on_confirm_pressed() end)
                        end

                        if stopReason then break end
                        if done then
                            -- Confirm that the selected inventory records
                            -- disappeared before advancing a multi-trade queue.
                            upP("VERIFYING",tn)
                            local verified,verifyError=verifyBatchRemoved(chunk,chunks[cursor+1])
                            if not verified then
                                if atRunning then failAuto(verifyError or "Batch not verified") end
                                break
                            end
                            tradesDone=tradesDone+1
                            sentCount=sentCount+#chunk
                            atGrid.setQueueRemaining(total-sentCount)
                            atCount.Text=cursor.."/"..#chunks.." trades"
                            upP("BATCH DONE",sentCount.."/"..total.." items")

                            local got={}

                            pcall(function()
                                local st=gts()

                                if st then
                                    for _,it in ipairs(st.recipient_offer.items) do
                                        table.insert(got,it)
                                    end
                                end
                            end)

                            atLog(
                                "["..tn.."] DONE #"..tradesDone,
                                C.green
                            )

                            ps(SND.done)
                            logrec(target.Name,chunk,got)

                            cursor=cursor+1

                            local el=math.max(tick()-startT,0.01)
                            local tpm=(cursor-1)/(el/60)
                            local rem=#chunks-cursor+1
                            local eta=rem>0 and math.ceil(rem/(tpm/60)) or 0

                            atLog(
                                ("%.1f/min ETA %ds"):format(tpm,eta),
                                C.info
                            )

                            task.wait(1)
                            atGrid.refresh()

                            if cursor>#chunks then
                                break
                            end
                        else
                            failAuto("Confirmation still pending; review in Roblox")
                            break
                        end
                    elseif not skip then
                        failAuto("Negotiation pending; review in Roblox")
                        break
                    end
                end

                if atRunning and cursor<=#chunks then
                    atLog("Cooldown 3s...",C.muted)
                    task.wait(3)
                end
            end
        end)

        if not ok2 then
            failAuto("Auto Trade error; see console")
            logcrash("auto: "..tostring(e2))
        end

        atRunning=false
        atStartBtn.Text="START AUTO TRADE"
        atStartBtn.BackgroundColor3=C.green
        -- The queue was an immutable snapshot of chosen item identifiers.
        -- Do not leave stale selection counts pointing at replacement items.
        if gui.Parent then
            pcall(function()
                atGrid.clear()
                atGrid.setQueueRemaining(nil)
                atGrid.refresh()
            end)
        end
        autoWorkerActive=false
        if stopReason then
            upP("STOPPED",sentCount.."/"..total.." sent | "..stopReason)
        elseif cursor>#chunks then
            upP("DONE",sentCount.."/"..total.." items | "..#chunks.." trades")
            atLog("Queue exhausted.",C.green)
            ps(SND.done)
        else
            upP("STOPPED",sentCount.."/"..total.." items")
        end
    end)
end

atStartBtn.MouseButton1Click:Connect(function()
    if atRunning then
        atRunning=false
        atLog("Stopping...",C.amber)
        return
    end

    doAuto()
end)

task.spawn(function()
    task.wait(2)

    while gui.Parent do
        local iv=(autoAccept or forceAll) and 0.15 or 2
        task.wait(iv)

        if not petWork and (autoAccept or forceAll) then
            pcall(function()
                if not UIManager then
                    return
                end

                local da=UIManager.apps.DialogApp

                if da
                and da.ticket_count
                and da.completed_ticket
                and da.ticket_count>da.completed_ticket then

                    da.force_response_signal:Fire(
                        da.completed_ticket+1,
                        table.pack("Accept")
                    )

                    atLog("Auto-accepted",C.green)
                end
            end)
        end
    end
end)


-- Pet Tools page; independent of the existing Trade and Auto Trade grids.
-- The Fuse/Recycle API shapes are from public references, not remotely loaded code.
do
local petUIOk,petUIErr=pcall(function()
-- Pet Tools core. All plans use a local inventory snapshot and exact item IDs.
local function petFlag(v)
    return v==true or v==1 or v=="true"
end

local function petAge(props)
    local a=props.age or props.Age
    local n=tonumber(a)
    if n and n>=1 and n<=6 and n%1==0 then return n end
    if type(a)=="string" then
        local s=a:lower():gsub("[^%a]","")
        local names={newborn=1,junior=2,preteen=3,teen=4,postteen=5,fullgrown=6,
            reborn=1,twinkle=2,sparkle=3,flare=4,sunshine=5,luminous=6}
        return names[s]
    end
end

local function petKindSnapshot()
    local bag,source=readInventory()
    local out,active={},{}
    -- Protect records referenced by the equipped / pet-pen managers if present.
    if ClientData then
        pcall(function()
            local data=ClientData.get_data()
            local selfData=type(data)=="table" and data[LP.Name]
            if type(selfData)~="table" then return end
            local visited={}
            local function walk(t,depth)
                if type(t)~="table" or depth>7 or visited[t] then return end
                visited[t]=true
                for k,v in pairs(t) do
                    if type(k)=="string" then active[k]=true end
                    if type(v)=="string" then active[v]=true
                    elseif type(v)=="table" then walk(v,depth+1) end
                end
            end
            walk(selfData.idle_progression_manager,0)
            walk(selfData.pet_char_wrappers,0)
            walk(selfData.equipped_pets,0)
        end)
    end
    -- Exclude eggs even when the game mirrors their IDs in the pets category.
    local eggs={}
    for raw,items in pairs(bag) do
        if canonCat(raw)=="eggs" and type(items)=="table" then
            for k,v in pairs(items) do
                local uid=type(k)=="string" and k or (type(v)=="table" and (v.unique or v.unique_id))
                if type(uid)=="string" then eggs[uid]=true end
            end
        end
    end
    for raw,items in pairs(bag) do
        if canonCat(raw)=="pets" and type(items)=="table" then
            for k,item in pairs(items) do
                if type(item)=="table" and type(item.id)=="string" then
                    local uid=type(k)=="string" and k or (item.unique or item.unique_id)
                    if type(uid)=="string" and uid~="" and not eggs[uid] and not out[uid] then
                        local p=type(item.properties)=="table" and item.properties or {}
                        local def=itemDef(raw,"pets",item.id) or {}
                        if not (petFlag(def.is_egg) or petFlag(item.is_egg) or petFlag(p.is_egg)
                            or def.category=="eggs" or item.category=="eggs") then
                            local r=tostring(def.rarity or item.rarity or "unknown"):lower():gsub("[%s%-]+","_")
                            local locked=active[uid] or petFlag(p.locked) or petFlag(p.Locked)
                                or petFlag(p.is_locked) or petFlag(p.favorite) or petFlag(p.Favorite)
                                or petFlag(item.locked) or petFlag(item.favorite)
                                or petFlag(p.equipped) or petFlag(p.in_pet_pen)
                            out[uid]={uid=uid,id=item.id,name=tostring(def.name or item.name or item.id),
                                rarity=r,age=petAge(p),neon=petFlag(p.neon),mega=petFlag(p.mega_neon),
                                special=petFlag(p.flyable) or petFlag(p.rideable),locked=not not locked,
                                -- kunci/favorit/dipakai pemain (bukan sekadar ada di pet pen)
                                userlock=petFlag(p.locked) or petFlag(p.Locked) or petFlag(p.is_locked)
                                    or petFlag(p.favorite) or petFlag(p.Favorite) or petFlag(p.equipped)
                                    or petFlag(item.locked) or petFlag(item.favorite)}
                        end
                    end
                end
            end
        end
    end
    return out,source
end

local function sortedPets(snapshot)
    local a={}
    for _,p in pairs(snapshot) do a[#a+1]=p end
    table.sort(a,function(x,y)
        if x.id==y.id then return x.uid<y.uid end
        return x.id<y.id
    end)
    return a
end

local function fuseEligible(p,mode,special)
    return p and not p.locked and not p.mega and p.age==6
        and (special or not p.special)
        and (mode=="both" or (mode=="mega" and p.neon) or (mode=="neon" and not p.neon))
end

local function makeFusePlan(snapshot,mode,special)
    local buckets,plan,rows={},{},{}
    for _,p in ipairs(sortedPets(snapshot)) do
        if fuseEligible(p,mode,special) then
            local key=p.id.."|"..(p.neon and "mega" or "neon")
            if not buckets[key] then buckets[key]={pet=p,ids={}} end
            local ids=buckets[key].ids
            ids[#ids+1]=p.uid
        end
    end
    local keys={}
    for key in pairs(buckets) do keys[#keys+1]=key end
    table.sort(keys)
    for _,key in ipairs(keys) do
        local b=buckets[key]
        local count=math.floor(#b.ids/4)
        if count>0 then
            local label=b.pet.neon and "MEGA" or "NEON"
            rows[#rows+1]=b.pet.name.."  |  "..label.." x"..count.."  ("..(count*4).." pets)"
            for i=1,count*4,4 do
                plan[#plan+1]={id=b.pet.id,name=b.pet.name,sourceNeon=b.pet.neon,
                    ids={b.ids[i],b.ids[i+1],b.ids[i+2],b.ids[i+3]}}
            end
        end
    end
    return plan,rows
end

-- dipakai AUTO FUSE di luar blok ini
WebTools.petKindSnapshot,WebTools.makeFusePlan=petKindSnapshot,makeFusePlan

local function recycleEligible(p,rarities,query)
    if not p or p.locked or p.special or p.neon or p.mega then return false end
    -- Reserve mature and unknown-age pets for fusion / manual review.
    if not p.age or p.age>=6 or not rarities[p.rarity] then return false end
    return query=="" or p.name:lower():find(query,1,true)~=nil or p.id:lower():find(query,1,true)~=nil
end

local function makeRecyclePlan(snapshot,rarities,query,keep,limit)
    local plan,rows,counts,chosen,groups={}, {}, {}, {}, {}
    -- Keep at least N normal pets of every species, even if all are selected.
    -- Protected normal pets are counted toward the retained stock.
    for _,p in pairs(snapshot) do
        if not p.neon and not p.mega then counts[p.id]=(counts[p.id] or 0)+1 end
    end
    for _,p in ipairs(sortedPets(snapshot)) do
        if #plan>=limit then break end
        if recycleEligible(p,rarities,query) and counts[p.id]-(chosen[p.id] or 0)>keep then
            chosen[p.id]=(chosen[p.id] or 0)+1
            plan[#plan+1]=p
            if not groups[p.id] then groups[p.id]={name=p.name,rarity=p.rarity,n=0} end
            groups[p.id].n=groups[p.id].n+1
        end
    end
    local keys={}
    for k in pairs(groups) do keys[#keys+1]=k end
    table.sort(keys)
    for _,k in ipairs(keys) do
        local g=groups[k]
        rows[#rows+1]=g.name.."  |  "..g.rarity:gsub("_"," ").."  x"..g.n
    end
    return plan,rows
end

local page=pPets
local mode="fuse"
local fuseMode="both"
local includeSpecial=false
local rarities={}
local preview
local cancelled=false

local function label(parent,txt,x,y,w,wx,h,col)
    local l=Instance.new("TextLabel")
    l.Size=UDim2.new(w,wx,0,h)
    l.Position=UDim2.new(x,8,0,y)
    l.BackgroundTransparency=1
    l.Font=FN
    l.Text=txt
    l.TextSize=12
    l.TextColor3=col or C.text
    l.TextXAlignment=Enum.TextXAlignment.Left
    l.TextWrapped=true
    l.Parent=parent
    return l
end
local function btn(parent,txt,x,y,w,wx,h)
    local b=Instance.new("TextButton")
    b.Position=UDim2.new(x,8,0,y)
    b.Size=UDim2.new(w,wx,0,h)
    b.BackgroundColor3=C.cell
    b.BorderSizePixel=0
    b.Font=FB
    b.Text=txt
    b.TextColor3=C.text
    b.TextSize=11
    b.Parent=parent
    corner(b,8)
    tr(b)
    return b
end
local function input(parent,placeholder,value,x,w,y)
    local b=Instance.new("TextBox")
    b.Position=UDim2.new(x,8,0,y)
    b.Size=UDim2.new(w,-16,0,32)
    b.BackgroundColor3=C.cell
    b.BorderSizePixel=0
    b.Font=FN
    b.TextColor3=C.text
    b.PlaceholderColor3=C.muted
    b.TextSize=12
    b.Text=value
    b.PlaceholderText=placeholder
    b.ClearTextOnFocus=false
    b.Parent=parent
    corner(b,8)
    tr(b)
    return b
end
label(page,"PET TOOLS",0,6,1,-16,24,C.green).Font=FT
local fuseTab=btn(page,"AUTO FUSE",0,34,0.5,-12,32)
local relTab=btn(page,"RECYCLE",0.5,34,0.5,-16,32)
local fPanel=Instance.new("Frame")
fPanel.Size=UDim2.new(1,0,0,106)
fPanel.Position=UDim2.fromOffset(0,72)
fPanel.BackgroundTransparency=1
fPanel.Parent=page
local rPanel=fPanel:Clone()
rPanel.Parent=page
local fPick=btn(fPanel,"MODE: NEON + MEGA",0,0,0.55,-12,32)
local fSpecial=btn(fPanel,"FLY / RIDE: OFF",0.55,0,0.45,-16,32)
label(fPanel,"All eligible species. No potions used. Locked, active, and Mega pets are excluded.",0,36,1,-16,50,C.dim)
local rButtons={}
local rl={"common","uncommon","rare","ultra_rare","legendary"}
for i,key in ipairs(rl) do
    local short=({Common="Common",Uncommon="Uncommon",Rare="Rare"})[nice(key)] or (key=="ultra_rare" and "Ultra Rare" or "Legendary")
    rButtons[key]=btn(rPanel,short,(i-1)/5,0,0.2,-8,30)
    rButtons[key].TextSize=10
end
local nameBox=input(rPanel,"Pet name (optional)","",0,0.52,35)
local keepBox=input(rPanel,"Keep per type","4",0.52,0.24,35)
local limitBox=input(rPanel,"Max recycle","100",0.76,0.24,35)
label(rPanel,"Name filter  |  Keep per species  |  Max count",0,68,1,-16,24,C.dim)
local status=label(page,"SCAN to preview the inventory.",0,180,1,-16,36,C.green)
local scroll=Instance.new("ScrollingFrame")
scroll.Size=UDim2.new(1,-16,1,-300)
scroll.Position=UDim2.fromOffset(8,220)
scroll.BackgroundColor3=C.panel
scroll.BorderSizePixel=0
scroll.ScrollBarThickness=5
scroll.ScrollBarImageColor3=C.green
scroll.CanvasSize=UDim2.fromOffset(0,0)
scroll.Parent=page
corner(scroll,8)
tr(scroll)
local layout=Instance.new("UIListLayout")
layout.Padding=UDim.new(0,3)
layout.SortOrder=Enum.SortOrder.LayoutOrder
layout.Parent=scroll
local scan=btn(page,"SCAN INVENTORY",0,0,0.42,-12,32)
scan.Position=UDim2.new(0,8,1,-70)
local execute=btn(page,"START FUSE",0.42,0,0.58,-16,32)
execute.Position=UDim2.new(0.42,8,1,-70)
local bottom=label(page,"",0,0,1,-16,28,C.dim)
bottom.Position=UDim2.new(0,8,1,-32)

local function rows(values)
    for _,o in ipairs(scroll:GetChildren()) do
        if o:IsA("TextLabel") then o:Destroy() end
    end
    WebTools.petRows={}
    for i=1,math.min(#values,8) do WebTools.petRows[i]=tostring(values[i]):sub(1,140) end
    local view=values
    if #view==0 then view={"No matching pets."} end
    for i,t in ipairs(view) do
        local l=label(scroll,"  "..t,0,0,1,-8,28,C.text)
        l.Position=UDim2.fromOffset(0,0)
        l.LayoutOrder=i
        l.BackgroundColor3=C.cell
        l.BackgroundTransparency=0
        corner(l,5)
    end
    scroll.CanvasSize=UDim2.fromOffset(0,#view*31+4)
end
local function notice(s,color)
    status.Text=s
    status.TextColor3=color or C.green
end
local function invalidate()
    preview=nil
    rows({"Run SCAN to refresh."})
    notice("SCAN to preview the inventory.",C.dim)
    execute.Text=mode=="fuse" and "START FUSE" or "REVIEW RECYCLE"
    execute.BackgroundColor3=C.cell
end
local function paint()
    fPanel.Visible=mode=="fuse"
    rPanel.Visible=mode=="recycle"
    fuseTab.BackgroundColor3=mode=="fuse" and C.cellOn or C.cell
    relTab.BackgroundColor3=mode=="recycle" and C.cellOn or C.cell
    fPick.Text="MODE: "..({both="NEON + MEGA",neon="NEON",mega="MEGA"})[fuseMode]
    fSpecial.Text="FLY / RIDE: "..(includeSpecial and "ON" or "OFF")
    fSpecial.TextColor3=includeSpecial and C.amber or C.muted
    for key,b in pairs(rButtons) do b.BackgroundColor3=rarities[key] and C.cellOn or C.cell end
    bottom.Text=mode=="fuse" and "Fuse only the ready groups shown. Scan again for new pets."
        or "Permanent release. Protected: locked, active, F/R, Neon, Mega and full grown."
end
local function switch(nextMode)
    if petWork then return end
    mode=nextMode
    paint()
    invalidate()
end
fuseTab.MouseButton1Click:Connect(function() switch("fuse") end)
relTab.MouseButton1Click:Connect(function() switch("recycle") end)
fPick.MouseButton1Click:Connect(function()
    if petWork then return end
    fuseMode=({both="neon",neon="mega",mega="both"})[fuseMode]
    paint() invalidate()
end)
fSpecial.MouseButton1Click:Connect(function()
    if petWork then return end
    includeSpecial=not includeSpecial
    paint() invalidate()
end)
for key,b in pairs(rButtons) do
    b.MouseButton1Click:Connect(function()
        if petWork then return end
        rarities[key]=not rarities[key]
        paint() invalidate()
    end)
end
for _,b in ipairs({nameBox,keepBox,limitBox}) do
    b:GetPropertyChangedSignal("Text"):Connect(function() if not petWork then invalidate() end end)
end

local function settings()
    local k,n=tonumber(keepBox.Text),tonumber(limitBox.Text)
    if not k or not n or k<0 or n<1 or k>100000 or n>100000 or k%1~=0 or n%1~=0 then
        error("Enter a whole Keep (0+) and Max count (1+).",0)
    end
    local copy={}
    for r,on in pairs(rarities) do if on then copy[r]=true end end
    return copy,nameBox.Text:lower():match("^%s*(.-)%s*$"),k,n
end
local function refreshPreview()
    local snap,source=petKindSnapshot()
    local plan,items
    if mode=="fuse" then
        plan,items=makeFusePlan(snap,fuseMode,includeSpecial)
        preview={mode=mode,plan=plan,source=source,fuseMode=fuseMode,special=includeSpecial}
        notice(#plan.." fuse groups | "..(#plan*4).." pets",#plan>0 and C.green or C.dim)
    else
        local filter,query,keep,limit=settings()
        if not next(filter) then error("Choose at least one rarity first.",0) end
        plan,items=makeRecyclePlan(snap,filter,query,keep,limit)
        preview={mode=mode,plan=plan,source=source,filter=filter,query=query,keep=keep}
        notice(#plan.." normal pets selected for permanent recycle.",#plan>0 and C.amber or C.dim)
    end
    rows(items)
    execute.Text=mode=="fuse" and "START FUSE" or "REVIEW RECYCLE"
    execute.BackgroundColor3=#plan>0 and (mode=="fuse" and C.cellOn or C.red) or C.cell
end
scan.MouseButton1Click:Connect(function()
    if petWork then return end
    local ok,err=pcall(refreshPreview)
    if not ok then preview=nil; rows({}); notice(tostring(err),C.red) end
end)
WebTools.actions.pet_scan_fuse=function(p)
    if petWork then error("Pet Tools sedang berjalan",0) end
    switch("fuse")
    fuseMode=({both=true,neon=true,mega=true})[p.mode] and p.mode or "both"
    includeSpecial=p.special=="on"
    paint() invalidate() refreshPreview()
    if preview then preview.web=true end
end
WebTools.actions.pet_scan_recycle=function(p)
    if petWork then error("Pet Tools sedang berjalan",0) end
    if not ({common=true,uncommon=true,rare=true,ultra_rare=true,legendary=true})[p.rarity] then error("Pilih rarity",0) end
    local keep,limit=tonumber(p.keep),tonumber(p.limit)
    if not keep or not limit or keep<0 or keep>100000 or limit<1 or limit>1000 or keep%1~=0 or limit%1~=0 then error("Batas tidak valid",0) end
    switch("recycle")
    rarities={} rarities[p.rarity]=true
    nameBox.Text=tostring(p.name or ""):sub(1,80)
    keepBox.Text=tostring(keep) limitBox.Text=tostring(limit)
    paint() invalidate() refreshPreview()
    if preview then preview.web=true end
end
WebTools.views.pets=function()
    return {count=preview and preview.web and #preview.plan or 0,scan=preview and preview.web and preview.mode or nil,busy=petWork,mode=mode,summary=tostring(status.Text):sub(1,160),rows=WebTools.petRows or {}}
end
local function canRun()
    if not gui.Parent or cancelled or trBusy or instAdding or atRunning or autoWorkerActive then return false end
    local app=gta()
    if not app then return false end
    local ok,state=pcall(function() return app:_get_local_trade_state() end)
    return ok and state==nil
end
local function assertReady()
    if not canRun() then error("Stopped: close trade or finish current activity.",0) end
end
local function ref(name)
    if not Router then Router=lm("RouterClient") end
    if not Router then error("Router unavailable.",0) end
    local r=Router.get(name)
    if not r then error("Action unavailable: "..name,0) end
    return r
end
local function sameSource(expected,actual)
    if expected~=actual then error("Inventory source changed. Scan again.",0) end
end
local function verify(source,condition,timeout)
    local confirmations=0
    for i=1,timeout do
        task.wait(0.75)
        local ok,snap,actual=pcall(petKindSnapshot)
        if ok and actual==source and condition(snap) then
            confirmations=confirmations+1
            if confirmations>=2 then return true end
        else
            confirmations=0
        end
    end
    return false
end
local function runFuse(job)
    local fuse=ref("PetAPI/DoNeonFusion")
    local done=0
    for _,group in ipairs(job.plan) do
        assertReady()
        local before,source=petKindSnapshot()
        sameSource(job.source,source)
        for _,uid in ipairs(group.ids) do
            local p=before[uid]
            if not fuseEligible(p,job.fuseMode,job.special) or p.id~=group.id or p.neon~=group.sourceNeon then
                error("Pet changed since preview. Scan again.",0)
            end
        end
        notice("Fusing "..group.name.." | "..done.."/"..#job.plan,C.green)
        -- One call per group. Never retry an unverified irreversible action.
        fuse:InvokeServer(group.ids)
        if not verify(source,function(after)
            for _,uid in ipairs(group.ids) do if after[uid] then return false end end
            for uid,p in pairs(after) do
                if p.id==group.id and not before[uid] and
                    (group.sourceNeon and p.mega or (not group.sourceNeon and p.neon and not p.mega)) then
                    return true
                end
            end
            return false
        end,16) then error("Fuse result not verified. Check inventory before retry.",0) end
        done=done+1
        notice("Verified "..done.."/"..#job.plan.." fuse groups.",C.green)
    end
    return "DONE | "..done.." fusion(s) verified."
end

-- Recycler-specific diagnostics. Never write account identifiers or pet UIDs.
local recTrace={}
local recNavigation
local recReleasePending
local recClaimPending
local function recordRecycle(message,color)
    local msg=tostring(message)
    recTrace[#recTrace+1]=os.date("%H:%M:%S").." "..msg
    if #recTrace>60 then table.remove(recTrace,1) end
    pcall(function() writefile("exauddd_recycle_status.txt",table.concat(recTrace,"\n")) end)
    if gui.Parent then notice(msg,color or C.dim) end
end
local function stopRecycle(message)
    recordRecycle(message,C.red)
    error(message,0)
end
local function characterRoot()
    local character=LP.Character
    if not character then return nil end
    local ok,root=pcall(function() return character:FindFirstChild("HumanoidRootPart") end)
    return ok and root or nil
end
local function recyclerPosition(part)
    local ok,pos=pcall(function()
        if part:IsA("BasePart") then return part.Position end
        return part:GetPivot().Position
    end)
    return ok and pos or nil
end
local function recyclerDistance(part)
    local root=characterRoot()
    local pos=recyclerPosition(part)
    if root and pos then
        local ok,d=pcall(function() return (root.Position-pos).Magnitude end)
        if ok then return d end
    end
end
local function findRecycler(preferred)
    local cs=game:GetService("CollectionService")
    local tagged=cs:GetTagged("PetRecycler")
    local found,unique={},{}
    local visible=0
    for _,part in ipairs(tagged) do
        if part:IsDescendantOf(workspace) then
            visible=visible+1
            local node=part
            while node and node.Parent do
                local id=node.Name:match("/([^/]+)$")
                if id and id~="" then
                    if not preferred or id==preferred then
                        local r={part=part,id=id,distance=recyclerDistance(part)}
                        found[#found+1]=r
                        unique[id]=true
                    end
                    break
                end
                node=node.Parent
            end
        end
    end
    local count=0
    for _ in pairs(unique) do count=count+1 end
    local detail="tags "..#tagged..", loaded "..visible..", machines "..count
    if #found==0 then return nil,detail end
    -- Multiple tagged parts of ONE furniture are valid. Use the original
    -- tag enumeration order, like the reference implementation.
    if count==1 then return found[1],detail end
    -- If several genuine machines are loaded, identify the nearest one.
    -- Without a reliable distance, never guess which furniture to activate.
    local nearest
    for _,r in ipairs(found) do
        if r.distance==nil then return nil,detail end
        if not nearest or r.distance<nearest.distance then nearest=r end
    end
    return nearest,detail
end
local function ticketBalance(expected)
    local key="pet_recycler_tickets_2026"
    local function numeric(v)
        if type(v)=="number" and v==v and v>=0 and v<math.huge then return v end
    end
    if not expected or expected=="local snapshot" then
        local ok,balance=pcall(function()
            local data=ClientData.get_data()
            local me=type(data)=="table" and data[LP.Name]
            if type(me)~="table" then return nil end
            local n=numeric(me[key])
            if n~=nil then return n end
            for _,k in ipairs({"currencies","currency","wallet"}) do
                local group=me[k]
                if type(group)=="table" then
                    n=numeric(group[key])
                    if n~=nil then return n end
                end
            end
        end)
        if ok and balance~=nil then return balance,"local snapshot" end
    end
    if not expected or expected=="direct" then
        local ok,v=pcall(function() return ClientData.get(key) end)
        if ok and numeric(v)~=nil then return v,"direct" end
    end
end
local function startTracked(call)
    local state={done=false}
    task.spawn(function()
        local ok,value=pcall(call)
        state.ok=ok
        state.value=value
        state.done=true
    end)
    return state
end
local function stillRunning(state)
    return state and not state.done
end
local function checkNavigationStop()
    -- TradeApp may be temporarily unavailable during a map transition.
    if cancelled or not gui.Parent or trBusy or instAdding or atRunning or autoWorkerActive then
        stopRecycle("Stopped before release. No new pets sent.")
    end
end
local function waitRecycler()
    local current,detail=findRecycler()
    if current then return current end
    if not stillRunning(recNavigation) then
        local interiors=lm("InteriorsM")
        if not interiors then stopRecycle("Nursery module unavailable.") end
        recordRecycle("Opening Nursery...",C.dim)
        -- enter_smooth can yield after the new interior is already visible.
        -- Discover the furniture in parallel instead of blocking on its return.
        recNavigation=startTracked(function() return interiors.enter_smooth("Nursery","MainDoor",{}) end)
    else
        recordRecycle("Waiting for previous Nursery load...",C.dim)
    end
    for i=1,100 do
        checkNavigationStop()
        current,detail=findRecycler()
        if current then
            task.wait(0.5)
            checkNavigationStop()
            local stable=findRecycler(current.id)
            if stable then
                recordRecycle("Recycler detected ("..detail..").",C.green)
                return stable
            end
        end
        if i==1 or i%10==0 then
            recordRecycle("Waiting for Recycler "..math.floor(i*0.5).."s | "..detail,C.dim)
        end
        if recNavigation and recNavigation.done and not recNavigation.ok and i>=10 then
            stopRecycle("Nursery load failed. Open Nursery manually; "..detail..".")
        end
        task.wait(0.5)
    end
    stopRecycle("Recycler not found | "..detail..". Open Nursery manually and scan again.")
end
local function approachRecycler(recycler)
    -- Use ordinary character movement; do not teleport the character or
    -- guess a furniture identifier from an unrelated object.
    local distance=recyclerDistance(recycler.part)
    if not distance or distance<=12 then return end
    local root=characterRoot()
    local pos=recyclerPosition(recycler.part)
    local ok,humanoid=pcall(function() return LP.Character:FindFirstChildOfClass("Humanoid") end)
    if not ok or not humanoid or not root or not pos then
        stopRecycle("Move your character close to the Recycler and scan again.")
    end
    recordRecycle("Walking to Recycler...",C.dim)
    local moved=pcall(function()
        local delta=root.Position-pos
        local flat=Vector3.new(delta.X,0,delta.Z)
        local goal=pos
        if flat.Magnitude>0.1 then goal=pos+flat.Unit*5 end
        humanoid:MoveTo(goal)
    end)
    if not moved then stopRecycle("Move close to the Recycler manually.") end
    for i=1,24 do
        checkNavigationStop()
        local d=recyclerDistance(recycler.part)
        if d and d<=12 then return end
        task.wait(0.5)
    end
    stopRecycle("Recycler is too far away. Walk closer, then scan again.")
end
local function runRecycle(job)
    recTrace={}
    if stillRunning(recReleasePending) or stillRunning(recClaimPending) then
        stopRecycle("Previous Recycler request still pending. Rejoin and check inventory before retry.")
    end
    assertReady()
    local recycler=waitRecycler()
    approachRecycler(recycler)
    assertReady()
    recordRecycle("Recycler ready. Checking inventory and tickets...",C.green)
    local release=ref("HousingAPI/ActivateInteriorFurniture")
    local claim=ref("PetRecyclerAPI/TicketsCollected")
    local done,tickets=0,0
    for i=1,#job.plan,18 do
        assertReady()
        local before,source=petKindSnapshot()
        sameSource(job.source,source)
        local counts={}
        for _,p in pairs(before) do
            if not p.neon and not p.mega then counts[p.id]=(counts[p.id] or 0)+1 end
        end
        local batch,set={},{}
        for j=i,math.min(i+17,#job.plan) do
            local p=job.plan[j]
            local now=before[p.uid]
            if not recycleEligible(now,job.filter,job.query) or now.id~=p.id or
                (counts[p.id] or 0)<=job.keep then
                stopRecycle("Recycle selection changed or Keep limit reached. Scan again.")
            end
            counts[p.id]=counts[p.id]-1
            batch[#batch+1]=p.uid
            set[p.uid]=true
        end
        local balance,balanceSource=ticketBalance()
        if balance==nil then stopRecycle("Ticket balance unreadable. No pets released in this batch.") end
        local current,detail=findRecycler(recycler.id)
        if not current or not LP.Character then stopRecycle("Recycler moved or character unavailable | "..detail) end
        local distance=recyclerDistance(current.part)
        if distance and distance>12 then stopRecycle("Move close to Recycler before the next batch.") end
        assertReady()
        recordRecycle("Releasing "..#batch.." selected pets | "..done.."/"..#job.plan,C.amber)
        -- Send exactly once, then observe the inventory independently of the
        -- remote response (the furniture call may yield inside the game).
        local char=LP.Character
        recReleasePending=startTracked(function()
            return release:InvokeServer(current.id,current.part.Name,{uniques=set},char)
        end)
        local confirmations=0
        local removed=false
        for attempt=1,36 do
            task.wait(0.75)
            local ok,after,actual=pcall(petKindSnapshot)
            local gone=ok and actual==source
            if gone then
                for _,uid in ipairs(batch) do if after[uid] then gone=false;break end end
                for j=i+#batch,math.min(i+#batch+17,#job.plan) do
                    if not after[job.plan[j].uid] then gone=false;break end
                end
            end
            confirmations=gone and confirmations+1 or 0
            if confirmations>=2 then removed=true;break end
            if attempt%8==0 then
                recordRecycle("Waiting for release | "..(recReleasePending.done and "reply received" or "request pending").." | "..math.floor(attempt*0.75).."s",C.dim)
            end
        end
        if not removed then
            if not recReleasePending.done then
                stopRecycle("Release request pending. Check bag / rejoin before retry. No resend.")
            elseif not recReleasePending.ok then
                stopRecycle("Release call failed; check bag and Nursery. No resend.")
            elseif recReleasePending.value==false then
                stopRecycle("Recycler rejected release. Check selected pets and stand near the machine.")
            else
                stopRecycle("No inventory change. Check game confirmation and Recycler before retry.")
            end
        end
        recordRecycle("Released "..#batch.." pets verified. Claiming tickets...",C.green)
        -- Only claim an already-verified release. Never repeat the release call.
        local gain
        for attempt=1,60 do
            local now=ticketBalance(balanceSource)
            if now~=nil and now>balance then gain=now-balance;break end
            if not stillRunning(recClaimPending) then
                recClaimPending=startTracked(function() return claim:InvokeServer() end)
            end
            if attempt%10==0 then recordRecycle("Waiting for tickets | "..attempt.."s",C.dim) end
            task.wait(1)
        end
        if not gain then
            local now=ticketBalance(balanceSource)
            if now~=nil and now>balance then gain=now-balance end
        end
        if not gain then stopRecycle("Pets released, but tickets not verified. Check Nursery; do not retry these pets.") end
        done=done+#batch
        tickets=tickets+gain
        recordRecycle("Verified "..done.."/"..#job.plan.." | +"..tickets.." tickets",C.green)
        -- Do not issue another batch while any previous request is unresolved.
        if i+18<=#job.plan and (stillRunning(recReleasePending) or stillRunning(recClaimPending)) then
            stopRecycle("Verified "..done.." pets, but previous request still pending. Rejoin before next batch.")
        end
    end
    local result="DONE | "..done.." pets released | +"..tickets.." tickets"
    recordRecycle(result,C.green)
    return result
end
local function setInputsEnabled(on)
    for _,b in ipairs({nameBox,keepBox,limitBox}) do b.TextEditable=on end
end
local function onExecute()
    if petWork then
        cancelled=true
        execute.Text="STOPPING..."
        notice("Stopping after current action is checked.",C.amber)
        return
    end
    if not preview or #preview.plan==0 then notice("Scan and select valid pets first.",C.red);return end
    if mode=="recycle" and not preview.armed then
        preview.armed=true
        execute.Text="CONFIRM RECYCLE "..#preview.plan
        notice("PERMANENT: review list, then press CONFIRM.",C.red)
        return
    end
    cancelled=false
    if not canRun() then notice("Close trade / wait for Trade to finish.",C.red);return end
    local job=preview
    preview=nil
    petWork=true
    -- Generic dialog acceptance must remain off after an inventory-changing
    -- operation in case the game leaves a confirmation prompt pending.
    autoAccept=false
    forceAll=false
    atAcc.Text="ACCEPT: OFF"
    atAcc.TextColor3=C.red
    atFrc.Text="FORCE: OFF"
    atFrc.TextColor3=C.muted
    Config.auto_accept=false
    Config.force_accept_all=false
    scfg()
    setInputsEnabled(false)
    execute.Text="STOP"
    execute.BackgroundColor3=C.red
    scan.Text="RUNNING..."
    task.spawn(function()
        local ok,result=pcall(job.mode=="fuse" and runFuse or runRecycle,job)
        if job.mode=="recycle" and not ok then recordRecycle(tostring(result),C.red) end
        if gui.Parent then
            pcall(function()
                trGrid.clear() atGrid.clear()
                trGrid.refresh() atGrid.refresh()
            end)
            setInputsEnabled(true)
            rows({ok and result or "Check your inventory. Scan before another run."})
            notice(ok and result or tostring(result),ok and C.green or C.red)
            execute.Text=job.mode=="fuse" and "START FUSE" or "REVIEW RECYCLE"
            execute.BackgroundColor3=C.cell
            scan.Text="SCAN INVENTORY"
        end
        petWork=false
    end)
end
execute.MouseButton1Click:Connect(onExecute)
-- eksekusi dari web hanya untuk hasil scan web yang jumlahnya sama dengan yang dikonfirmasi
WebTools.actions.pet_execute=function(p)
    if petWork then error("Pet Tools sedang berjalan",0) end
    if not preview or not preview.web or preview.mode~=p.mode or #preview.plan==0 or #preview.plan~=tonumber(p.count) then
        error("Hasil scan sudah berubah. Scan ulang dari web.",0)
    end
    if preview.mode=="recycle" then preview.armed=true end
    onExecute()
    if not petWork then error(tostring(status.Text),0) end
end
WebTools.actions.pet_stop=function() if petWork then onExecute() end end
paint()
invalidate()
end)
if not petUIOk then
    petWork=false
    logcrash("Pet Tools UI: "..tostring(petUIErr))
    pcall(function()
        local l=Instance.new("TextLabel")
        l.Size=UDim2.new(1,-16,0,70)
        l.Position=UDim2.fromOffset(8,8)
        l.TextWrapped=true
        l.BackgroundColor3=C.panel
        l.TextColor3=C.red
        l.Text="Pet Tools unavailable. Trade remains available."
        l.Parent=pPets
    end)
end
end


-- =========================================================
-- SETTINGS
-- =========================================================

local function sH(y,t)
    local l=Instance.new("TextLabel")
    l.Size=UDim2.new(1,-20,0,12)
    l.Position=UDim2.fromOffset(12,y)
    l.BackgroundTransparency=1
    l.Font=FN
    l.Text=t
    l.TextColor3=C.muted
    l.TextSize=8
    l.TextXAlignment=Enum.TextXAlignment.Left
    l.Parent=pSet
end

local function sC(y,h)
    local f=Instance.new("Frame")
    f.Size=UDim2.new(1,-24,0,h)
    f.Position=UDim2.fromOffset(12,y)
    f.BackgroundColor3=C.card
    f.BorderSizePixel=0
    f.Parent=pSet
    corner(f,9)
    tr(f)
    return f
end

sH(6,"APPEARANCE")

local opC=sC(18,42)

local opT=Instance.new("TextLabel")
opT.Size=UDim2.new(1,-70,0,14)
opT.Position=UDim2.fromOffset(10,4)
opT.BackgroundTransparency=1
opT.Font=FB
opT.Text="Opacity"
opT.TextColor3=C.text
opT.TextSize=11
opT.TextXAlignment=Enum.TextXAlignment.Left
opT.Parent=opC

local opV=Instance.new("TextLabel")
opV.Size=UDim2.fromOffset(40,14)
opV.Position=UDim2.new(1,-48,0,4)
opV.BackgroundTransparency=1
opV.Font=FT
opV.Text=math.floor(Config.opacity*100).."%"
opV.TextColor3=C.green
opV.TextSize=11
opV.TextXAlignment=Enum.TextXAlignment.Right
opV.Parent=opC

local trk=Instance.new("TextButton")
trk.Size=UDim2.new(1,-20,0,10)
trk.Position=UDim2.fromOffset(10,24)
trk.BackgroundColor3=C.cell
trk.BorderSizePixel=0
trk.Text=""
trk.AutoButtonColor=false
trk.Parent=opC
corner(trk,5)

local fil=Instance.new("Frame")
fil.Size=UDim2.fromScale(Config.opacity,1)
fil.BackgroundColor3=C.green
fil.BorderSizePixel=0
fil.Parent=trk
corner(fil,5)

local knb=Instance.new("Frame")
knb.Size=UDim2.fromOffset(12,12)
knb.Position=UDim2.new(Config.opacity,-12,0.5,-6)
knb.BackgroundColor3=C.text
knb.BorderSizePixel=0
knb.Parent=trk
corner(knb,6)

sH(64,"SOUND")

local snC=sC(76,32)

local snT=Instance.new("TextLabel")
snT.Size=UDim2.new(1,-70,0,14)
snT.Position=UDim2.fromOffset(10,6)
snT.BackgroundTransparency=1
snT.Font=FB
snT.Text="Notifications"
snT.TextColor3=C.text
snT.TextSize=11
snT.TextXAlignment=Enum.TextXAlignment.Left
snT.Parent=snC

local snB=Instance.new("TextButton")
snB.Size=UDim2.fromOffset(50,22)
snB.Position=UDim2.new(1,-58,0.5,-11)
snB.BackgroundColor3=Config.notify_sound and C.green or C.muted
snB.BorderSizePixel=0
snB.Font=FB
snB.Text=Config.notify_sound and "ON" or "OFF"
snB.TextColor3=C.bg
snB.TextSize=9
snB.Parent=snC
corner(snB,7)

snB.MouseButton1Click:Connect(function()
    Config.notify_sound=not Config.notify_sound
    snB.Text=Config.notify_sound and "ON" or "OFF"
    snB.BackgroundColor3=Config.notify_sound and C.green or C.muted
    scfg()
end)

sH(112,"GRID")

local gdC=sC(124,32)

local gdT=Instance.new("TextLabel")
gdT.Size=UDim2.new(1,-70,0,14)
gdT.Position=UDim2.fromOffset(10,6)
gdT.BackgroundTransparency=1
gdT.Font=FB
gdT.Text="Cell size"
gdT.TextColor3=C.text
gdT.TextSize=11
gdT.TextXAlignment=Enum.TextXAlignment.Left
gdT.Parent=gdC

local gdB=Instance.new("TextButton")
gdB.Size=UDim2.fromOffset(60,22)
gdB.Position=UDim2.new(1,-68,0.5,-11)
gdB.BackgroundColor3=C.green
gdB.BorderSizePixel=0
gdB.Font=FB
gdB.Text="NORMAL"
gdB.TextColor3=C.bg
gdB.TextSize=9
gdB.Parent=gdC
corner(gdB,7)

gdB.MouseButton1Click:Connect(function()
    local cp=gdB.Text=="NORMAL"

    gdB.Text=cp and "COMPACT" or "NORMAL"

    for _,pg in pairs(pages) do
        for _,ch in ipairs(pg:GetDescendants()) do
            if ch:IsA("UIGridLayout")
            and ch.Parent:IsA("ScrollingFrame") then

                ch.CellSize=
                    cp
                    and UDim2.fromOffset(62,72)
                    or UDim2.fromOffset(76,86)
            end
        end
    end
end)

sH(160,"SESSION")

local rjC=sC(172,32)

local rjT=Instance.new("TextLabel")
rjT.Size=UDim2.new(1,-70,0,14)
rjT.Position=UDim2.fromOffset(10,6)
rjT.BackgroundTransparency=1
rjT.Font=FB
rjT.Text="Rejoin server"
rjT.TextColor3=C.text
rjT.TextSize=11
rjT.TextXAlignment=Enum.TextXAlignment.Left
rjT.Parent=rjC

local rjB=Instance.new("TextButton")
rjB.Size=UDim2.fromOffset(56,22)
rjB.Position=UDim2.new(1,-64,0.5,-11)
rjB.BackgroundColor3=C.green
rjB.BorderSizePixel=0
rjB.Font=FT
rjB.Text="REJOIN"
rjB.TextColor3=C.bg
rjB.TextSize=9
rjB.Parent=rjC
corner(rjB,7)

rjB.MouseButton1Click:Connect(function()
    pcall(function()
        TPS:Teleport(game.PlaceId,LP)
    end)
end)

local rstC=sC(210,32)

local rstT=Instance.new("TextLabel")
rstT.Size=UDim2.new(1,-70,0,14)
rstT.Position=UDim2.fromOffset(10,6)
rstT.BackgroundTransparency=1
rstT.Font=FB
rstT.Text="Reset all"
rstT.TextColor3=C.text
rstT.TextSize=11
rstT.TextXAlignment=Enum.TextXAlignment.Left
rstT.Parent=rstC

local rstB=Instance.new("TextButton")
rstB.Size=UDim2.fromOffset(56,22)
rstB.Position=UDim2.new(1,-64,0.5,-11)
rstB.BackgroundColor3=C.red
rstB.BorderSizePixel=0
rstB.Font=FT
rstB.Text="RESET"
rstB.TextColor3=Color3.new(1,1,1)
rstB.TextSize=9
rstB.Parent=rstC
corner(rstB,7)

rstB.MouseButton1Click:Connect(function()
    pcall(function()
        if atRunning then
            atRunning=false
        end
    end)

    trGrid.clear()
    atGrid.clear()
    trGrid.refresh()
    atGrid.refresh()

    trLog("Reset.",C.amber)
    atLog("Reset.",C.amber)
end)

sH(248,"HEALTH")

local hcC=sC(260,10)
local hcY=4

for n,d in pairs(Rem) do
    local l=Instance.new("TextLabel")
    l.Size=UDim2.new(1,-10,0,10)
    l.Position=UDim2.fromOffset(5,hcY)
    l.BackgroundTransparency=1
    l.Font=FL
    l.TextSize=8
    l.TextColor3=d.ok and C.green or C.red
    l.TextXAlignment=Enum.TextXAlignment.Left
    l.Text=(d.ok and "OK" or "XX").."  "..n
    l.Parent=hcC

    hcY=hcY+12
end

hcC.Size=UDim2.new(
    1,
    -24,
    0,
    math.max(hcY+2,16)
)

sH(hcY+268,"ABOUT")

local abC=sC(hcY+280,52)

local abT=Instance.new("TextLabel")
abT.Size=UDim2.new(1,-12,0,44)
abT.Position=UDim2.fromOffset(6,4)
abT.BackgroundTransparency=1
abT.Font=FN
abT.Text=
    "EXAUDDD v"..VERSION..
    "\nby Creator of the Lana mod based on Xavier"..
    "\nTrade edition. Queue/instant mode. Auto trade with cursor chunking."
abT.TextColor3=C.muted
abT.TextSize=9
abT.TextXAlignment=Enum.TextXAlignment.Left
abT.TextYAlignment=Enum.TextYAlignment.Top
abT.TextWrapped=true
abT.Parent=abC


-- =========================================================
-- OPACITY
-- =========================================================

local function setOp(a)
    Config.opacity=a

    for _,o in ipairs(FADE) do
        o.BackgroundTransparency=1-a
    end

    opV.Text=math.floor(a*100).."%"
end

do
    local dg=false

    local function upd(px)
        local rel=math.clamp(
            (px-trk.AbsolutePosition.X)/trk.AbsoluteSize.X,
            0.2,
            1
        )

        fil.Size=UDim2.fromScale(rel,1)
        knb.Position=UDim2.new(rel,-12,0.5,-6)

        setOp(rel)
    end

    trk.InputBegan:Connect(function(i)
        if i.UserInputType==Enum.UserInputType.MouseButton1
        or i.UserInputType==Enum.UserInputType.Touch then

            dg=true
            upd(i.Position.X)
        end
    end)

    UIS.InputChanged:Connect(function(i)
        if dg and (
            i.UserInputType==Enum.UserInputType.MouseMovement
            or i.UserInputType==Enum.UserInputType.Touch
        ) then

            upd(i.Position.X)
        end
    end)

    UIS.InputEnded:Connect(function(i)
        if i.UserInputType==Enum.UserInputType.MouseButton1
        or i.UserInputType==Enum.UserInputType.Touch then

            if dg then
                dg=false
                scfg()
            end
        end
    end)
end


-- =========================================================
-- MOBILE + DESKTOP WINDOW DRAG
-- =========================================================

do
    local dragging=false
    local dragStart
    local startPosition

    header.InputBegan:Connect(function(i)
        if i.UserInputType==Enum.UserInputType.MouseButton1
        or i.UserInputType==Enum.UserInputType.Touch then

            dragging=true
            dragStart=i.Position
            startPosition=root.Position
        end
    end)

    UIS.InputChanged:Connect(function(i)
        if dragging and (
            i.UserInputType==Enum.UserInputType.MouseMovement
            or i.UserInputType==Enum.UserInputType.Touch
        ) then

            local dt=i.Position-dragStart

            root.Position=UDim2.new(
                startPosition.X.Scale,
                startPosition.X.Offset+dt.X,
                startPosition.Y.Scale,
                startPosition.Y.Offset+dt.Y
            )
        end
    end)

    UIS.InputEnded:Connect(function(i)
        if i.UserInputType==Enum.UserInputType.MouseButton1
        or i.UserInputType==Enum.UserInputType.Touch then

            dragging=false
        end
    end)
end


-- =========================================================
-- RESIZE
-- =========================================================

local grip=Instance.new("TextButton")
grip.Size=UDim2.fromOffset(16,16)
grip.Position=UDim2.new(1,-18,1,-18)
grip.BackgroundColor3=C.green
grip.BorderSizePixel=0
grip.Text=""
grip.AutoButtonColor=false
grip.ZIndex=6
grip.Parent=root
corner(grip,8)

do
    local rz=false
    local sp
    local ss

    grip.InputBegan:Connect(function(i)
        if i.UserInputType==Enum.UserInputType.MouseButton1
        or i.UserInputType==Enum.UserInputType.Touch then

            rz=true
            sp=i.Position

            ss=Vector2.new(
                root.Size.X.Offset,
                root.Size.Y.Offset
            )
        end
    end)

    UIS.InputChanged:Connect(function(i)
        if rz and (
            i.UserInputType==Enum.UserInputType.MouseMovement
            or i.UserInputType==Enum.UserInputType.Touch
        ) then

            local scale=math.max(mobileScale.Scale,0.01)
            local dt=(i.Position-sp)/scale

            root.Size=UDim2.fromOffset(
                math.max(500,ss.X+dt.X),
                math.max(440,ss.Y+dt.Y)
            )
        end
    end)

    UIS.InputEnded:Connect(function(i)
        if i.UserInputType==Enum.UserInputType.MouseButton1
        or i.UserInputType==Enum.UserInputType.Touch then

            rz=false
        end
    end)
end


-- =========================================================
-- MINIMIZED ORB
-- =========================================================

local orb=Instance.new("TextButton")
orb.Size=UDim2.fromOffset(48,48)
orb.Position=UDim2.fromOffset(32,180)
orb.BackgroundColor3=Color3.fromRGB(5,18,8)
orb.BorderSizePixel=0
orb.Text=""
orb.Visible=false
orb.AutoButtonColor=false
orb.Parent=gui
corner(orb,24)

local orbStroke=Instance.new("UIStroke")
orbStroke.Color=C.green
orbStroke.Thickness=2
orbStroke.Transparency=0.25
orbStroke.Parent=orb

if LOGO then
    local oi=Instance.new("ImageLabel")
    oi.Size=UDim2.fromOffset(34,34)
    oi.Position=UDim2.fromOffset(7,7)
    oi.BackgroundTransparency=1
    oi.Image=LOGO
    oi.ScaleType=Enum.ScaleType.Fit
    oi.Parent=orb
else
    local ol=Instance.new("TextLabel")
    ol.Size=UDim2.fromScale(1,1)
    ol.BackgroundTransparency=1
    ol.Font=FT
    ol.Text="E"
    ol.TextColor3=C.green
    ol.TextSize=20
    ol.Parent=orb
end

local orbC=Instance.new("TextLabel")
orbC.Size=UDim2.fromOffset(18,12)
orbC.Position=UDim2.new(1,-18,0,-2)
orbC.BackgroundColor3=C.green
orbC.BorderSizePixel=0
orbC.Font=FB
orbC.TextSize=8
orbC.TextColor3=C.bg
orbC.Text=""
orbC.Visible=false
orbC.Parent=orb
corner(orbC,6)

do
    local d2,mv,sp2,sa2

    orb.InputBegan:Connect(function(i)
        if i.UserInputType==Enum.UserInputType.MouseButton1
        or i.UserInputType==Enum.UserInputType.Touch then

            d2,mv,sp2,sa2=
                true,
                false,
                i.Position,
                orb.AbsolutePosition
        end
    end)

    UIS.InputChanged:Connect(function(i)
        if d2 and (
            i.UserInputType==Enum.UserInputType.MouseMovement
            or i.UserInputType==Enum.UserInputType.Touch
        ) then

            local dt=i.Position-sp2

            if math.abs(dt.X)+math.abs(dt.Y)>6 then
                mv=true
            end

            orb.Position=UDim2.fromOffset(
                sa2.X+dt.X,
                sa2.Y+dt.Y
            )
        end
    end)

    UIS.InputEnded:Connect(function(i)
        if (
            i.UserInputType==Enum.UserInputType.MouseButton1
            or i.UserInputType==Enum.UserInputType.Touch
        ) and d2 then

            d2=false

            if not mv then
                orb.Visible=false
                root.Visible=true
            end
        end
    end)
end

minBtn.MouseButton1Click:Connect(function()
    root.Visible=false
    orb.Visible=true

    if tradesDone>0 then
        orbC.Text=tostring(tradesDone)
        orbC.Visible=true
    end
end)

closeBtn.MouseButton1Click:Connect(function()
    gui:Destroy()
end)

UIS.InputBegan:Connect(function(i,g)
    if g then return end

    if i.KeyCode==Enum.KeyCode.RightShift then
        if root.Visible then
            root.Visible=false
            orb.Visible=true
        else
            orb.Visible=false
            root.Visible=true
        end
    end
end)


-- =========================================================
-- HUD WATCHER
-- =========================================================

local lastMy,lastTh=0,0

task.spawn(function()
    while gui.Parent do
        local iv=(curTab=="trade" or atRunning) and 0.3 or 2
        task.wait(iv)

        pcall(function()
            local st=gts()

            if st then
                local mc,tc=0,0

                pcall(function()
                    mc=#st.sender_offer.items
                    tc=#st.recipient_offer.items
                end)

                hudTxt.Text=
                    "TRADE | You: "..
                    mc.."/"..MAX_OFFER..
                    " | Them: "..tc

                tradeHud.Visible=true

                if not trModeQ then
                    instCnt.Text=mc.."/"..MAX_OFFER
                    instCnt.TextColor3=mc>=MAX_OFFER and C.red or C.text
                end

                if mc~=lastMy then
                    lastMy=mc
                end

                if tc~=lastTh then
                    lastTh=tc
                end
            else
                tradeHud.Visible=false

                if lastMy>0 or lastTh>0 then
                    lastMy=0
                    lastTh=0

                    task.defer(function()
                        trGrid.refresh()
                        atGrid.refresh()
                    end)
                end
            end
        end)
    end
end)

-- EXAUD KAITUN: local read-only session monitoring.
-- No game actions originate from this dashboard.
do
    local okDash, dashErr=pcall(function()
        local dashboard=page("dashboard","DASHBOARD","")
        navs.dashboard.LayoutOrder=0
        local function line(parent,txt,x,y,w,h,size,col,font)
            local l=Instance.new("TextLabel")
            l.BackgroundTransparency=1
            l.Position=UDim2.fromOffset(x,y)
            l.Size=UDim2.fromOffset(w,h)
            l.Font=font or FN
            l.Text=txt
            l.TextSize=size
            l.TextColor3=col or C.text
            l.TextXAlignment=Enum.TextXAlignment.Left
            l.TextWrapped=true
            l.Parent=parent
            return l
        end
        local function button(txt,x,y,w,fn)
            local b=Instance.new("TextButton")
            b.Position=UDim2.fromOffset(x,y)
            b.Size=UDim2.fromOffset(w,34)
            b.BackgroundColor3=C.cell
            b.BorderSizePixel=0
            b.Text=txt
            b.Font=FB
            b.TextSize=11
            b.TextColor3=C.text
            b.Parent=dashboard
            corner(b,8)
            tr(b)
            b.MouseButton1Click:Connect(fn)
            return b
        end
        line(dashboard,"SESSION MONITOR",14,12,530,24,18,C.green,FT)
        line(dashboard,LP.Name.."  |  local inventory only",14,40,530,18,11,C.dim)
        local status=line(dashboard,"Waiting for local data...",14,60,530,26,11,C.amber)
        local cards={}
        local definitions={
            {"bucks","Bucks"},
            {"potions","XP Potion"},
            {"gingerbread","Gingerbread"},
            {"tickets","Recycler Tickets"},
            {"pets","Pets"},
            {"eggs","Eggs"}
        }
        for i,def in ipairs(definitions) do
            local x=14+((i-1)%2)*268
            local y=94+math.floor((i-1)/2)*92
            local f=Instance.new("Frame")
            f.BackgroundColor3=C.card
            f.BorderSizePixel=0
            f.Position=UDim2.fromOffset(x,y)
            f.Size=UDim2.fromOffset(254,82)
            f.Parent=dashboard
            corner(f,10)
            tr(f)
            line(f,def[2],10,6,234,18,11,C.dim,FB)
            local value=line(f,"—",10,24,234,27,21,C.green,FT)
            local detail=line(f,"No reading yet",10,54,234,20,10,C.muted)
            cards[def[1]]={value=value,detail=detail}
        end

        -- BEGIN PURE MONITOR CORE (also exercised by offline Lua tests)
        local function numeric(v)
            if type(v)=="number" and v==v and v>=0 and v<math.huge then return v end
        end
        local function walletValue(me,keys)
            if type(me)~="table" then return nil end
            local groups={me}
            for _,name in ipairs({"currencies","currency","wallet"}) do
                if type(me[name])=="table" then groups[#groups+1]=me[name] end
            end
            for _,key in ipairs(keys) do
                for _,group in ipairs(groups) do
                    local n=numeric(group[key])
                    if n~=nil then return n,key end
                end
            end
        end
        local function normalizedId(v)
            return tostring(v or ""):lower():gsub("[^%w]+","_"):gsub("^_+",""):gsub("_+$","")
        end
        local potionIds={age_up_potion=true,ageup_potion=true,ageuppotion=true,xp_potion=true,pet_age_potion=true}
        local function ageStage(v)
            local n=tonumber(v)
            if n and n>=1 and n<=6 and n%1==0 then return n end
            if type(v)=="string" then
                return ({newborn=1,junior=2,preteen=3,teen=4,postteen=5,fullgrown=6,
                    reborn=1,twinkle=2,sparkle=3,flare=4,sunshine=5,luminous=6})[v:lower():gsub("[^%a]","")]
            end
        end
        local function flag(v) return v==true or v==1 or v=="true" end
        local function goalNumber(v)
            if type(v)~="number" and type(v)~="string" then return nil end
            if type(v)=="string" then v=v:gsub(",","") end
            local n=tonumber(v)
            if n and n==math.floor(n) and n>=1 and n<=1000000000 then return n end
        end
        local function goalProgress(value,target)
            if numeric(value)==nil or not goalNumber(target) then return nil,nil end
            target=goalNumber(target)
            return math.min(1,value/target),math.max(0,target-value)
        end
        -- Inspect only explicit known labels in local needs fields. Unknown shapes are not treated as empty tasks.
        local function observeNeeds(me)
            local result={available=false,names={},clipped=false}
            if type(me)~="table" then return result end
            local aliases={
                hungry="Hungry",hunger="Hungry",thirsty="Thirsty",thirst="Thirsty",
                sleepy="Sleepy",sleep="Sleepy",dirty="Dirty",shower="Dirty",
                bored="Bored",sick="Sick",school="School",camping="Camping",
                playground="Playground",pool_party="Pool Party",beach_party="Beach Party",
                salon="Salon",pizza_party="Pizza Party",toilet="Toilet",walk="Walk",ride="Ride",
                pet_me="Pet Me",play="Play",tricks="Tricks"
            }
            local seen,labels={},{}
            local visits=0
            local function capture(x)
                if type(x)=="string" then
                    local label=aliases[normalizedId(x)]
                    if label then labels[label]=true end
                end
            end
            local function walk(t,depth)
                if type(t)~="table" or seen[t] then return end
                if depth>6 or visits>=500 then result.clipped=true; return end
                seen[t]=true
                visits=visits+1
                for k,v in pairs(t) do
                    if visits>=500 then result.clipped=true; break end
                    if type(v)=="table" or v==true then capture(k) end
                    if type(v)=="table" then
                        capture(v.kind); capture(v.type); capture(v.ailment); capture(v.ailment_type)
                        walk(v,depth+1)
                    elseif type(k)=="number" then capture(v) end
                end
            end
            local candidates={}
            if type(me.ailments)=="table" then candidates[#candidates+1]=me.ailments end
            if type(me.ailments_manager)=="table" then
                local m=me.ailments_manager
                if type(m.ailments)=="table" then candidates[#candidates+1]=m.ailments end
                if type(m.baby_ailments)=="table" then candidates[#candidates+1]=m.baby_ailments end
                if type(m.pet_ailments)=="table" then candidates[#candidates+1]=m.pet_ailments end
            end
            for _,t in ipairs(candidates) do result.available=true; walk(t,0) end
            for name in pairs(labels) do result.names[#result.names+1]=name end
            table.sort(result.names)
            return result
        end
        local function inventoryMetrics(bag)
            if type(bag)~="table" then return {} end
            local result={potions=0,pets=0,eggs=0,age={growing=0,full=0,luminous=0,mega=0,unknown=0,stages={0,0,0,0,0,0}}}
            local seen={}
            local groups={}
            for raw,items in pairs(bag) do
                if type(raw)=="string" and type(items)=="table" then
                    groups[#groups+1]={raw=raw,cat=canonCat(raw),items=items}
                end
            end
            table.sort(groups,function(a,b)
                local order={eggs=1,potions=2,food=3,pets=4}
                local av,bv=order[a.cat] or 5,order[b.cat] or 5
                if av==bv then return a.raw<b.raw end
                return av<bv
            end)
            for _,group in ipairs(groups) do
                for key,item in pairs(group.items) do
                    if type(item)=="table" and type(item.id)=="string" then
                        local uid=type(key)=="string" and key or item.unique or item.unique_id
                        if type(uid)=="string" and uid~="" and not seen[uid] then
                            seen[uid]=true
                            local def=itemDef(group.raw,group.cat,item.id) or {}
                            local props=type(item.properties)=="table" and item.properties or {}
                            local id=normalizedId(item.id)
                            local name=normalizedId(def.name or item.name)
                            if potionIds[id] or potionIds[name] then
                                result.potions=result.potions+1
                            elseif group.cat=="eggs" or def.is_egg==true or item.is_egg==true or props.is_egg==true then
                                result.eggs=result.eggs+1
                            elseif group.cat=="pets" then
                                result.pets=result.pets+1
                                local age=result.age
                                local stage=ageStage(props.age or props.Age)
                                if flag(props.mega_neon) then age.mega=age.mega+1
                                elseif stage==nil then age.unknown=age.unknown+1
                                else
                                    age.stages[stage]=age.stages[stage]+1
                                    if stage<6 then age.growing=age.growing+1
                                    elseif flag(props.neon) then age.luminous=age.luminous+1
                                    else age.full=age.full+1 end
                                end
                            end
                        end
                    end
                end
            end
            return result
        end
        local function netRate(base,value,now)
            if not base or value==nil then return nil,nil end
            local change=value-base.value
            local elapsed=now-base.at
            return change,elapsed>=60 and change*3600/elapsed or nil
        end
        -- END PURE MONITOR CORE

        -- BEGIN FARM ENGINE CORE: local scheduler with isolated mock executor.
        local priorities={
            Sick=1,Hungry=2,Thirsty=3,Sleepy=4,Dirty=5,Toilet=6,
            School=7,Camping=8,Playground=9,["Pool Party"]=10,["Beach Party"]=11,
            Salon=12,["Pizza Party"]=13,Bored=14,Walk=15,Ride=16,["Pet Me"]=17,Play=18,Tricks=19
        }
        local function orderedNeeds(names)
            local found,out={},{}
            for _,name in ipairs(names or {}) do
                if priorities[name] and not found[name] then
                    found[name]=true
                    out[#out+1]=name
                end
            end
            table.sort(out,function(a,b) return priorities[a]<priorities[b] end)
            return out
        end
        local needGuide={
            Sick="Visit the hospital and heal your pet.",
            Hungry="Select pet food and feed your pet.",
            Thirsty="Give your pet a drink.",
            Sleepy="Place your pet in a bed or crib.",
            Dirty="Use a shower or bathtub for your pet.",
            Toilet="Use the appropriate toilet or litter furniture.",
            School="Visit the school with your pet.",
            Camping="Visit the campsite with your pet.",
            Playground="Visit the playground with your pet.",
            ["Pool Party"]="Visit the location shown by the task icon.",
            ["Beach Party"]="Visit the beach party location.",
            Salon="Visit the salon with your pet.",
            ["Pizza Party"]="Visit the pizza shop with your pet.",
            Bored="Follow the task icon to a suitable activity.",
            Walk="Walk with your pet following you.",
            Ride="Ride your pet if eligible; follow the task prompt.",
            ["Pet Me"]="Use the pet interaction menu to pet it.",
            Play="Play with your pet using a suitable toy.",
            Tricks="Use an available pet trick."
        }
        local function newEngine()
            return {mode="watch",running=false,queue={},active=nil,state="STOPPED",
                completed=0,failed=0,logs={},started=0,deadline=0,remaining=0,lastRevision=nil,previousNeeds=nil,observedGone=0}
        end
        local function engineLog(e,msg)
            if e.logs[1]~=msg then table.insert(e.logs,1,msg) end
            while #e.logs>7 do table.remove(e.logs) end
        end
        local function stopEngine(e)
            e.running=false
            e.queue={}
            e.active=nil
            e.state="STOPPED"
            e.remaining=0
            engineLog(e,"Stopped by user")
        end
        local function startEngine(e,mode,now)
            e.mode=mode=="mock" and "mock" or "watch"
            e.running=true
            e.active=nil
            e.queue={}
            e.completed=0
            e.failed=0
            e.logs={}
            e.started=now
            e.lastRevision=nil
            e.previousNeeds=nil
            e.observedGone=0
            e.remaining=0
            e.state="WAITING"
            if e.mode=="mock" then
                e.queue=orderedNeeds({"Sleepy","Hungry","Dirty","Thirsty","Sleepy"})
                engineLog(e,"Mock fixture loaded (4 unique needs)")
            else
                engineLog(e,"Watch mode: only observed labels, no actions")
            end
        end
        local function observeEngine(e,names,revision,valid)
            if not e.running or e.mode~="watch" then return end
            if not valid then
                e.queue={}
                e.active=nil
                e.state="WAITING FOR FRESH DATA"
                e.lastRevision=nil
                e.previousNeeds=nil
                return
            end
            if e.lastRevision==revision then return end
            e.lastRevision=revision
            e.queue=orderedNeeds(names)
            local current={}
            for _,name in ipairs(e.queue) do current[name]=true end
            if e.previousNeeds then
                for name in pairs(e.previousNeeds) do
                    if not current[name] then
                        e.observedGone=e.observedGone+1
                        engineLog(e,"Label cleared: "..name.." (not reward verified)")
                    end
                end
            end
            e.previousNeeds=current
            e.active=e.queue[1]
            if e.active then
                e.state="GUIDE ACTIVE"
                engineLog(e,"Observed priority: "..e.active)
            else
                e.state="NO RECOGNIZED LABELS"
                engineLog(e,"No recognized need labels in snapshot")
            end
        end
        local function stepMock(e,now)
            if not e.running or e.mode~="mock" then return end
            if e.active then
                e.remaining=math.max(0,math.ceil(e.finishAt-now))
                if now>=e.deadline then
                    e.failed=e.failed+1
                    engineLog(e,"Mock timeout: "..e.active)
                    e.active=nil
                    e.remaining=0
                elseif now>=e.finishAt then
                    e.completed=e.completed+1
                    engineLog(e,"Mock completed: "..e.active)
                    e.active=nil
                    e.remaining=0
                end
            end
            if not e.active then
                if #e.queue==0 then
                    e.running=false
                    e.state="SIMULATION FINISHED"
                    engineLog(e,"Mock run ended")
                    return
                end
                e.active=table.remove(e.queue,1)
                e.finishAt=now+4
                e.deadline=now+15
                e.remaining=4
                e.state="MOCK RUNNING"
                engineLog(e,"Mock start: "..e.active)
            end
        end
        -- END FARM ENGINE CORE


        local start=time()
        local base={}
        local tracking=true
        local interval=Config.kaitun_interval
        if interval~=10 and interval~=30 and interval~=60 then interval=30 end
        local lastRead=-math.huge
        local busy=false
        local requested=true
        local lastResult={}
        local farmSnapshot
        local farmFailed=false
        local uptime=line(dashboard,"Uptime: 00:00:00",14,376,530,22,14,C.text,FB)
        local operations=line(dashboard,"Trade / Pet Tools: idle",14,402,530,20,11,C.dim)
        local note=line(dashboard,"Net change includes spending, trades and rewards. Rates need at least 60 seconds.",14,430,530,40,11,C.muted)
        local toggle,frequency
        toggle=button("PAUSE MONITOR",14,478,164,function()
            tracking=not tracking
            toggle.Text=tracking and "PAUSE MONITOR" or "RESUME MONITOR"
            if tracking then requested=true
            else status.Text="Paused • balances from last reading" end
        end)
        frequency=button("POLL "..interval.."s",188,478,164,function()
            interval=interval==10 and 30 or interval==30 and 60 or 10
            Config.kaitun_interval=interval
            scfg()
            frequency.Text="POLL "..interval.."s"
            if tracking then requested=true end
        end)
        button("REFRESH",362,478,168,function()
            requested=true
        end)
        button("RESET SESSION",14,522,164,function()
            start=time()
            base={}
            requested=true
            status.Text="Session reset • waiting for next reading"
            for _,c in pairs(cards) do c.detail.Text="Awaiting fresh baseline" end
        end)
        WebTools.actions.monitor_pause=function() tracking=false toggle.Text="RESUME MONITOR" status.Text="Paused" end
        WebTools.actions.monitor_resume=function() tracking=true requested=true toggle.Text="PAUSE MONITOR" end
        WebTools.actions.monitor_refresh=function() requested=true end
        WebTools.actions.monitor_reset=function() start=time() base={} requested=true end
        WebTools.actions.monitor_interval=function(p)
            local n=tonumber(p.seconds)
            if n~=10 and n~=30 and n~=60 then error("Interval tidak valid",0) end
            interval=n Config.kaitun_interval=n scfg() frequency.Text="POLL "..n.."s"
            if tracking then requested=true end
        end
        WebTools.views.monitor=function()
            local snap=farmSnapshot
            local r={tracking=tracking,interval=interval,uptime=uptime.Text,operations=operations.Text,goals={}}
            for _,k in ipairs({"bucks","potions","gingerbread","tickets","pets","eggs"}) do
                r[k]=cards[k].value.Text
            end
            for _,k in ipairs({"bucks","potions","gingerbread"}) do r.goals[k]=Config.kaitun_goals[k] end
            if snap and snap.needs and type(snap.needs.names)=="table" then r.needs={} for i=1,math.min(#snap.needs.names,12) do r.needs[i]=tostring(snap.needs.names[i]):sub(1,50) end end
            return r
        end
        line(dashboard,"FARM TRACKER: goals and pet growth. FARM ENGINE: live guide or test simulation.",188,516,342,58,11,C.amber)

        -- FARM PLANNER: same read-only snapshot and polling loop as dashboard.
        -- This page never invokes game actions.
        local farmPaint
        do
            local okFarm,errFarm=pcall(function()
                local farm=page("farm","FARM TRACKER","")
                navs.farm.LayoutOrder=1
                navs.trade.LayoutOrder=2
                navs.auto.LayoutOrder=3
                navs.pets.LayoutOrder=4
                navs.settings.LayoutOrder=5
                line(farm,"FARM TRACKER",14,10,530,24,18,C.green,FT)
                local updated=line(farm,"Waiting for data",14,36,530,18,11,C.dim)
                local goals={}
                local goalDefs={{"bucks","Bucks"},{"potions","XP Potion"},{"gingerbread","Gingerbread"}}
                local function setGoal(k,n)
                    Config.kaitun_goals[k]=n
                    scfg()
                end
                for i,d in ipairs(goalDefs) do
                    local k,label=d[1],d[2]
                    local y=62+(i-1)*84
                    local f=Instance.new("Frame")
                    f.Size=UDim2.fromOffset(522,76)
                    f.Position=UDim2.fromOffset(14,y)
                    f.BackgroundColor3=C.card
                    f.BorderSizePixel=0
                    f.Parent=farm
                    corner(f,9)
                    tr(f)
                    line(f,label.." balance target",10,4,320,18,12,C.text,FB)
                    local input=Instance.new("TextBox")
                    input.Size=UDim2.fromOffset(132,25)
                    input.Position=UDim2.fromOffset(380,6)
                    input.BackgroundColor3=C.cell
                    input.BorderSizePixel=0
                    input.Font=FB
                    input.TextSize=12
                    input.TextColor3=C.text
                    input.PlaceholderText="Set target"
                    input.ClearTextOnFocus=false
                    input.Parent=f
                    corner(input,6)
                    local n=goalNumber(Config.kaitun_goals[k])
                    input.Text=n and tostring(n) or ""
                    local progress=line(f,"Waiting for data",10,26,365,22,11,C.dim)
                    local track=Instance.new("Frame")
                    track.Position=UDim2.fromOffset(10,55)
                    track.Size=UDim2.fromOffset(502,9)
                    track.BackgroundColor3=C.cell
                    track.BorderSizePixel=0
                    track.Parent=f
                    corner(track,5)
                    local fill=Instance.new("Frame")
                    fill.Size=UDim2.fromScale(0,1)
                    fill.BackgroundColor3=C.green
                    fill.BorderSizePixel=0
                    fill.Parent=track
                    corner(fill,5)
                    goals[k]={progress=progress,fill=fill,input=input}
                    input.FocusLost:Connect(function()
                        local raw=input.Text
                        if raw=="" then
                            setGoal(k,nil)
                        else
                            local parsed=goalNumber(raw)
                            if parsed then
                                setGoal(k,parsed)
                                input.Text=tostring(parsed)
                            else
                                local old=goalNumber(Config.kaitun_goals[k])
                                input.Text=old and tostring(old) or ""
                                updated.Text="Enter a whole number between 1 and 1,000,000,000."
                                return
                            end
                        end
                        if farmPaint then farmPaint() end
                    end)
                end
                line(farm,"PET GROWTH",14,318,522,22,14,C.green,FB)
                WebTools.actions.set_goal=function(p)
                    local k=p.metric
                    if not ({bucks=true,potions=true,gingerbread=true})[k] then error("Target tidak valid",0) end
                    local n=goalNumber(p.value)
                    if not n then error("Target harus 1–1000000000",0) end
                    setGoal(k,n) goals[k].input.Text=tostring(n)
                end
                local ageStats=line(farm,"Waiting for inventory",14,341,522,42,12,C.text)
                local ageDetails=line(farm,"",14,386,522,32,11,C.dim)
                line(farm,"OBSERVED NEEDS",14,430,522,22,14,C.green,FB)
                local needsInfo=line(farm,"Waiting for local needs snapshot",14,454,522,48,11,C.text)
                local disclaimer=line(farm,"Tracker only. No care tasks, hatching or movement are performed automatically.",14,520,522,36,11,C.amber)
                farmPaint=function()
                    local snap=farmSnapshot
                    updated.Text=snap and ("Last snapshot: "..snap.stamp.."  |  "..(tracking and "Monitor on" or "Paused")) or "Waiting for data"
                    if farmFailed then updated.Text="Read failed • last successful snapshot shown" end
                    for key,g in pairs(goals) do
                        local target=goalNumber(Config.kaitun_goals[key])
                        local value=snap and snap.values[key]
                        local ratio,remaining=goalProgress(value,target)
                        g.fill.Size=UDim2.fromScale(ratio or 0,1)
                        if value==nil then g.progress.Text="Data unavailable"
                        elseif not target then g.progress.Text=comma(value).." now  |  set a target to track"
                        elseif remaining==0 then g.progress.Text=comma(value).." / "..comma(target).."  |  TARGET REACHED"
                        else g.progress.Text=comma(value).." / "..comma(target).."  |  "..comma(remaining).." left" end
                    end
                    local a=snap and snap.values.age
                    if a then
                        ageStats.Text="Growing: "..a.growing.."  |  Full grown: "..a.full.."  |  Luminous: "..a.luminous.."\nMega: "..a.mega.."  |  Unknown age: "..a.unknown
                        ageDetails.Text=string.format("Stages 1–6:  %d / %d / %d / %d / %d / %d",a.stages[1],a.stages[2],a.stages[3],a.stages[4],a.stages[5],a.stages[6])
                    else ageStats.Text="Inventory unavailable"; ageDetails.Text="" end
                    local needs=snap and snap.needs
                    if not needs or not needs.available then
                        needsInfo.Text="Needs not detected in supported snapshot fields."
                    elseif #needs.names==0 then
                        needsInfo.Text="Needs snapshot found; no recognized need labels. This does not prove all needs are complete."
                    else
                        needsInfo.Text=table.concat(needs.names," • ")..(needs.clipped and " • scan limited" or "")
                    end
                end
            end)
            if not okFarm then logcrash("Farm Tracker UI: "..tostring(errFarm)) end
        end

        local engine=newEngine()
        local enginePaint
        do
            local okEngine,errEngine=pcall(function()
                local pg=page("engine","FARM ENGINE","")
                navs.engine.LayoutOrder=2
                navs.trade.LayoutOrder=3
                navs.auto.LayoutOrder=4
                navs.pets.LayoutOrder=5
                navs.settings.LayoutOrder=6
                local function btn(txt,x,y,w,fn)
                    local b=Instance.new("TextButton")
                    b.Position=UDim2.fromOffset(x,y)
                    b.Size=UDim2.fromOffset(w,37)
                    b.BackgroundColor3=C.cell
                    b.BorderSizePixel=0
                    b.Text=txt
                    b.TextColor3=C.text
                    b.TextSize=12
                    b.Font=FB
                    b.Parent=pg
                    corner(b,8)
                    tr(b)
                    b.MouseButton1Click:Connect(fn)
                    return b
                end
                line(pg,"FARM ENGINE",14,12,530,24,18,C.green,FT)
                line(pg,"Live manual mission guide or isolated simulation.",14,39,530,24,11,C.dim)
                local modeLabel=line(pg,"STOPPED",14,75,522,24,15,C.amber,FB)
                local main=Instance.new("Frame")
                main.Size=UDim2.fromOffset(522,110)
                main.Position=UDim2.fromOffset(14,106)
                main.BackgroundColor3=C.card
                main.BorderSizePixel=0
                main.Parent=pg
                corner(main,10)
                tr(main)
                line(main,"PRIORITY NEED",12,8,496,19,11,C.dim,FB)
                local active=line(main,"—",12,28,496,30,22,C.green,FT)
                local counter=line(main,"Mock results: 0 completed / 0 timed out",12,64,496,32,11,C.text)
                btn("LIVE GUIDE",14,230,166,function()
                    startEngine(engine,"watch",time())
                    if tracking then requested=true end
                end)
                btn("TEST SIMULATION",192,230,166,function()
                    startEngine(engine,"mock",time())
                end)
                btn("STOP",370,230,166,function() stopEngine(engine) end)
                WebTools.actions.engine_guide=function() startEngine(engine,"watch",time()) if tracking then requested=true end end
                WebTools.actions.engine_sim=function() startEngine(engine,"mock",time()) end
                WebTools.actions.engine_stop=function() stopEngine(engine) end
                WebTools.views.engine=function() return {running=engine.running,mode=engine.mode,state=tostring(engine.state)} end
                line(pg,"QUEUE",14,285,522,22,13,C.green,FB)
                local queue=line(pg,"—",14,310,522,64,12,C.text)
                line(pg,"ENGINE LOG",14,382,522,22,13,C.green,FB)
                local log=line(pg,"No events yet",14,407,522,112,11,C.dim)
                log.TextYAlignment=Enum.TextYAlignment.Top
                line(pg,"Live guide is read-only: complete tasks manually. Cleared labels do not prove rewards. Simulation is separate.",14,534,522,48,11,C.amber)
                enginePaint=function()
                    modeLabel.Text=(engine.mode=="mock" and "SIMULATION" or "LIVE GUIDE").."  |  "..engine.state
                    modeLabel.TextColor3=engine.running and C.green or C.amber
                    active.Text=(engine.active or "—")..(engine.mode=="mock" and engine.active and ("  ·  "..engine.remaining.."s") or "")
                    counter.Text=engine.mode=="mock" and ("Mock results: "..engine.completed.." completed / "..engine.failed.." timed out") or ((engine.active and (needGuide[engine.active] or "Follow the in-game task prompt.") or "Waiting for recognized needs.").." | Cleared labels: "..engine.observedGone)
                    local queued={}
                    for i,v in ipairs(engine.queue) do
                        if i<=12 then queued[#queued+1]=i..". "..v end
                    end
                    queue.Text=#queued>0 and table.concat(queued,"  |  ") or "Queue empty"
                    log.Text=#engine.logs>0 and table.concat(engine.logs,"\n") or "No events yet"
                end
                enginePaint()
            end)
            if not okEngine then logcrash("Farm Engine UI: "..tostring(errEngine)) end
        end

        local function refresh()
            if busy then return end
            busy=true
            local ok,err=pcall(function()
                local now=time()
                local me
                if ClientData then
                    local readOk,data=pcall(function() return ClientData.get_data() end)
                    if readOk and type(data)=="table" and type(data[LP.Name])=="table" then
                        me=data[LP.Name]
                    end
                end
                local bag=me and me.inventory
                if type(bag)~="table" then
                    local got,result=pcall(readInventory)
                    if got then bag=result end
                end
                local values=inventoryMetrics(bag)
                values.bucks=walletValue(me,{"bucks","money"})
                values.gingerbread=walletValue(me,{"gingerbread","gingerbread_2026","gingerbread_2025"})
                values.tickets=walletValue(me,{"pet_recycler_tickets_2026"})
                farmSnapshot={values=values,needs=observeNeeds(me),stamp=os.date("%H:%M:%S"),at=now}
                farmFailed=false
                local count=0
                for key,c in pairs(cards) do
                    local value=values[key]
                    if value~=nil then
                        count=count+1
                        lastResult[key]=value
                        if not base[key] then base[key]={value=value,at=now} end
                        local delta,rate=netRate(base[key],value,now)
                        c.value.Text=comma(value)
                        local sign=delta>=0 and "+" or ""
                        c.detail.Text=sign..comma(delta).." net"..(rate and ("  |  "..(rate>=0 and "+" or "")..comma(rate).."/h") or "  |  warming up")
                    else
                        c.value.Text=lastResult[key]~=nil and comma(lastResult[key]) or "N/A"
                        c.detail.Text=lastResult[key]~=nil and "Stale • data unavailable" or "Not detected"
                    end
                end
                status.Text=(tracking and "" or "Paused • ").."Read "..os.date("%H:%M:%S").."  |  "..count.."/6 metrics detected"
                status.TextColor3=count==6 and C.green or C.amber
                lastRead=now
            end)
            if not ok then
                farmFailed=true
                lastRead=time()
                status.Text="Read failed • retry on next refresh"
                status.TextColor3=C.amber
                for _,c in pairs(cards) do c.detail.Text="Stale • read failed" end
                logcrash("Kaitun monitor: "..tostring(err))
            end
            busy=false
        end
        task.spawn(function()
            while gui.Parent do
                local elapsed=math.max(0,math.floor(time()-start))
                uptime.Text=string.format("Uptime: %02d:%02d:%02d",math.floor(elapsed/3600),math.floor(elapsed/60)%60,elapsed%60)
                operations.Text="Auto Trade: "..(atRunning and "RUNNING" or "idle").."  |  Pet Tools: "..(petWork and "BUSY" or "idle").."  |  Trades: "..tostring(tradesDone)
                if requested or (tracking and time()-lastRead>=(engine.running and engine.mode=="watch" and 5 or interval)) then
                    requested=false
                    refresh()
                end
                if engine.running then
                    if engine.mode=="mock" then stepMock(engine,time())
                    else
                        local snap=farmSnapshot
                        local valid=tracking and not farmFailed and snap and snap.needs.available
                            and not snap.needs.clipped and time()-snap.at<=interval+5
                        observeEngine(engine,valid and snap.needs.names or {},valid and snap.at or nil,valid)
                    end
                end
                if curTab=="engine" and enginePaint then
                    local painted,paintErr=pcall(enginePaint)
                    if not painted then logcrash("Farm Engine render: "..tostring(paintErr)); enginePaint=nil end
                end
                if curTab=="farm" and farmPaint then
                    local painted,paintErr=pcall(farmPaint)
                    if not painted then logcrash("Farm Tracker render: "..tostring(paintErr)); farmPaint=nil end
                end
                task.wait(1)
            end
        end)
    end)
    if not okDash then
        logcrash("Kaitun dashboard startup: "..tostring(dashErr))
    end
end

-- =========================================================
-- AUTO CARE: mandi, bermain, pindah lokasi.
-- Sukses hanya dihitung kalau need benar-benar hilang dari data lokal.
-- =========================================================
do
local okCare,errCare=pcall(function()
    local PFS=game:GetService("PathfindingService")
    local pg=page("care","AUTO CARE","")
    navs.care.LayoutOrder=2
    for i,n in ipairs({"engine","trade","auto","pets","settings"}) do
        if navs[n] then navs[n].LayoutOrder=i+2 end
    end

    -- Nama label need (huruf kecil) -> nama tugas
    local ALIAS={
        dirty="Dirty",shower="Dirty",bored="Bored",play="Play",ride="Ride",pet_me="Pet Me",mystery="Mystery",toilet="Toilet",
        sick="Sick",
        school="School",sleepy="Sleepy",sleep="Sleepy",hungry="Hungry",hunger="Hungry",
        thirsty="Thirsty",thirst="Thirsty",salon="Salon",pizza_party="Pizza Party",camping="Camping",
        playground="Playground",cat_cafe="Cat Cafe",catcafe="Cat Cafe",pet_cafe="Cat Cafe",cafe="Cat Cafe",pool_party="Pool Party",beach_party="Beach Party",walk="Walk",
        party="Party",admin_party="Party",christmas_party="Party",go_to_party="Party",go_to_the_party="Party"
    }
    local ORDER={"Mystery","Sick","Party","Hungry","Thirsty","Sleepy","Dirty","Toilet","Pet Me","School","Salon","Pizza Party","Cat Cafe","Camping",
        "Playground","Pool Party","Beach Party","Bored","Play","Ride","Walk"}
    -- Tugas yang memakai furniture di rumah
    local FURNITURE={
        Dirty={words={"shower","bathtub","bath"},doing="Memandikan pet",item="shower/bathtub"},
        Sleepy={words={"crib","petbed","bed"},doing="Menidurkan pet",item="kasur/crib"},
        Hungry={words={"petfoodbowl","foodbowl"},doing="Memberi makan",item="mangkuk makanan pet"},
        Thirsty={words={"petwaterbowl","waterbowl"},doing="Memberi minum",item="mangkuk air pet"},
        Toilet={words={"litter","toilet"},doing="Membawa pet ke toilet",item="toilet atau litter box"},
        Bored={words={"piano"},doing="Bermain piano",item="piano"}
    }
    local INTERIOR={School="School",Salon="Salon",["Pizza Party"]="PizzaShop"}
    -- Kata kunci part di workspace.StaticMap; kalau tidak ketemu pakai titik tersimpan
    local MAPSPOT={
        Camping={"campsiteorigin","campsite"},
        Playground={"playground","parkailment"},
        ["Beach Party"]={"beachpartyailmenttarget","beachparty"},
        ["Pool Party"]={"poolparty","pool"},
        ["Cat Cafe"]={"catcafe","cat_cafe","cafe"}
    }

    local running=false
    local session=0
    local cooldown={}
    local logs={}
    local done,failed=0,0
    local statusL,needL,logL,startB

    local Farm={} -- diisi bagian FARM SETTINGS
    local penAllowed=function() return true end

    local function say(msg)
        if Farm.note then pcall(Farm.note,msg) end
        table.insert(logs,1,os.date("%H:%M:%S").."  "..msg)
        while #logs>12 do table.remove(logs) end
        if logL then logL.Text=table.concat(logs,"\n") end
        pcall(function() writefile("exaud_care_status.txt",table.concat(logs,"\n")) end)
    end

    local function me()
        if not ClientData then ClientData=lm("ClientData") end
        local ok,d=pcall(function() return ClientData.get_data()[LP.Name] end)
        return ok and type(d)=="table" and d or nil
    end

    local function activePet()
        local d=me()
        local w=d and d.pet_char_wrappers
        if type(w)~="table" then return nil end
        local first=type(w[1])=="table" and w[1] or nil
        if not first then
            for _,p in pairs(w) do
                if type(p)=="table" then first=p break end
            end
        end
        if first then return first.char,first.pet_unique end
    end

    local rawKinds={}
    local perPet={} -- pet yang pernah punya daftar need sendiri
    local progress={} -- persen tiap need (0..1) kalau game menyediakannya
    local taskPet      -- pet yang sedang dikerjakan
    local mysteryOptions={} -- pilihan di balik tanda tanya (bukan need)
    local place        -- tujuan pindah terakhir
    local pickPet      -- diisi di bawah
    local mimicsBusy=false -- sedang antre/main minigame

    -- Return: daftar tugas, atau nil kalau data need tidak terbaca
    local function readNeeds()
        local d=me()
        if not d then return nil end
        local m=type(d.ailments_manager)=="table" and d.ailments_manager or {}
        local sources={}
        for _,t in pairs({d.ailments,m.ailments,m.pet_ailments}) do
            if type(t)=="table" then sources[#sources+1]=t end
        end
        if #sources==0 then return nil end
        local _,uid=activePet()
        rawKinds={}
        progress={}
        mysteryOptions={}
        if not uid then return {} end
        local own,keyedByPet={},false
        for _,t in pairs(sources) do
            if type(t[uid])=="table" then own[#own+1]=t[uid] end
            for k,v in pairs(t) do
                if type(k)=="string" and type(v)=="table" and not v.kind
                    and not ALIAS[k:lower()] and #k>20 then keyedByPet=true end
            end
        end
        if #own>0 then perPet[uid]=true end
        if perPet[uid] or keyedByPet then sources=own end
        for _,t in ipairs(sources) do
            for k,v in pairs(t) do
                local kind=type(v)=="table" and (v.kind or v.ailment_type) or k
                if type(kind)=="string" and #kind<30 then
                    rawKinds[#rawKinds+1]=kind
                    local n=ALIAS[kind:lower():gsub("[^%w]+","_")]
                    if n and type(v)=="table" and type(v.progress)=="number" then
                        progress[n]=v.progress
                    end
                end
            end
        end
        local found,seen={},{}
        local function capture(x)
            if type(x)=="string" then
                local n=ALIAS[x:lower():gsub("[^%w]+","_")]
                if not n and #x<30 and x:lower():find("cafe",1,true) then n="Cat Cafe" end
                -- pesta event (nama datanya bisa beda); pizza/pool/beach party sudah punya sendiri
                if not n and #x<30 then
                    local low=x:lower()
                    if low:find("party",1,true) and not (low:find("pizza",1,true) or low:find("pool",1,true)
                        or low:find("beach",1,true) or low:find("hat",1,true)) then n="Party" end
                end
                if n then found[n]=true end
            end
        end
        local function walk(t,depth)
            if seen[t] or depth>6 then return end
            seen[t]=true
            for k,v in pairs(t) do
                if type(v)=="table" or v==true then capture(k) end
                if type(v)=="table" then
                    capture(v.kind) capture(v.ailment) capture(v.ailment_type)
                    walk(v,depth+1)
                elseif type(k)=="number" then capture(v) end
            end
        end
        for _,kind in ipairs(rawKinds) do capture(kind) end
        if next(found)==nil then -- susunan data lain: telusuri lebih dalam
            for _,t in ipairs(sources) do walk(t,0) end
        end
        if found.Mystery then
            local visited={}
            local function options(t,depth)
                if visited[t] or depth>5 then return end
                visited[t]=true
                for k,v in pairs(t) do
                    for _,x in ipairs({k,v}) do
                        if type(x)=="string" then
                            local low=x:lower()
                            if ALIAS[low] and ALIAS[low]~="Mystery" then mysteryOptions[#mysteryOptions+1]=low end
                        elseif type(x)=="table" then options(x,depth+1) end
                    end
                end
            end
            for _,t in ipairs(sources) do
                for k,v in pairs(t) do
                    if type(v)=="table" and tostring(v.kind or k):lower():find("mystery",1,true) then
                        options(v,0)
                    end
                end
            end
        end
        local out={}
        for _,n in ipairs(ORDER) do
            if found[n] then out[#out+1]=n end
        end
        return out
    end

    local function petName()
        local _,uid=activePet()
        if not uid then return nil end
        local d=me()
        local pets=d and type(d.inventory)=="table" and d.inventory.pets
        local item=type(pets)=="table" and pets[uid]
        if type(item)~="table" then return "Pet" end
        local def=itemDef("pets","pets",item.id) or {}
        return tostring(def.name or item.id)
    end

    local function hasNeed(name)
        local list=readNeeds()
        if not list then return nil end
        for _,n in ipairs(list) do
            if n==name then return true end
        end
        return false
    end

    local function alive(id)
        return running and session==id and gui.Parent and not petWork
            and not mimicsBusy and not atRunning and not autoWorkerActive and gts()==nil
    end

    local function pause(id,sec)
        local untilT=tick()+sec
        while tick()<untilT do
            if not alive(id) then error("STOP",0) end
            task.wait(0.25)
        end
    end

    local function body()
        local ch=LP.Character
        local hum=ch and ch:FindFirstChildOfClass("Humanoid")
        local hrp=ch and ch:FindFirstChild("HumanoidRootPart")
        if not hum or not hrp then error("Karakter belum siap",0) end
        return ch,hum,hrp
    end

    local function remote(name)
        if not Router then Router=lm("RouterClient") end
        local ok,r=pcall(function() return Router.get(name) end)
        if not ok or not r then error("Remote tidak ada: "..name,0) end
        return r
    end

    -- InvokeServer bisa menggantung, jadi jangan ditunggu di loop utama
    local function invoke(name,...)
        local r=remote(name)
        local args=table.pack(...)
        task.spawn(function()
            local ok,e=pcall(function() r:InvokeServer(table.unpack(args,1,args.n)) end)
            if not ok then say(name.." gagal: "..tostring(e)) end
        end)
    end

    local function petModel()
        local char=activePet()
        if char and char.Parent then return char end
        error("Equip pet dulu",0)
    end

    -- Jalan biasa (bukan teleport) dengan pathfinding
    local function walkTo(id,goal)
        local _,hum,hrp=body()
        if (hrp.Position-goal).Magnitude<=6 then return end
        local points={}
        pcall(function()
            local path=PFS:CreatePath({AgentRadius=2,AgentHeight=5,AgentCanJump=true})
            path:ComputeAsync(hrp.Position,goal)
            if path.Status==Enum.PathStatus.Success then points=path:GetWaypoints() end
        end)
        if #points==0 then points={{Position=goal}} end
        for _,wp in ipairs(points) do
            if not alive(id) then error("STOP",0) end
            if wp.Action==Enum.PathWaypointAction.Jump then hum.Jump=true end
            hum:MoveTo(wp.Position)
            local t=tick()
            while (Vector3.new(hrp.Position.X,0,hrp.Position.Z)
                -Vector3.new(wp.Position.X,0,wp.Position.Z)).Magnitude>4 do
                if tick()-t>6 then
                    hum.Jump=true
                    error("Karakter tersangkut saat jalan",0)
                end
                if not alive(id) then error("STOP",0) end
                task.wait(0.1)
            end
        end
    end

    -- Coba jalan dulu; kalau tersangkut, pindahkan langsung ke dekat tujuan
    local function goTo(id,goal)
        local ok,e=pcall(walkTo,id,goal)
        if ok then return end
        if tostring(e)=="STOP" or not alive(id) then error("STOP",0) end
        say("Jalan terhalang, pindah langsung ke tujuan")
        local ch,hum,hrp=body()
        hum.Sit=false
        ch:PivotTo(CFrame.new(goal+Vector3.new(0,4,0)))
        hrp.AssemblyLinearVelocity=Vector3.new(0,0,0)
        pause(id,1.5)
        if (hrp.Position-goal).Magnitude>15 then
            error("Tidak bisa mendekati tujuan",0)
        end
    end

    -- Pindah lokasi lewat modul interior milik game
    local function enter(id,name,door,opts)
        local interiors=lm("InteriorsM")
        if not interiors then error("InteriorsM tidak tersedia",0) end
        say("Pindah ke "..name)
        place=name
        local failed_=false
        task.spawn(function()
            local ok,e=pcall(function() interiors.enter_smooth(name,door,opts or {}) end)
            if not ok then failed_=true say("Gagal masuk "..name..": "..tostring(e)) end
        end)
        pause(id,6)
        return not failed_
    end

    local function spotOrigin()
        local map=workspace:FindFirstChild("StaticMap")
        if not map then return nil end
        local ok,p=pcall(function() return map:GetPivot().Position end)
        return ok and p or nil
    end

    local function currentArea()
        local folder=workspace:FindFirstChild("Interiors")
        if not folder then return nil end
        for _,m in ipairs(folder:GetChildren()) do
            local ok,p=pcall(function() return m:GetPivot().Position end)
            if ok then return m.Name,p end
        end
    end

    local function savedSpot(need)
        local v=Config.care_spots[need]
        if type(v)=="table" and type(v.off)=="table" then return v end
    end

    local function findMapSpot(need)
        local map=workspace:FindFirstChild("StaticMap")
        if not map then return nil end
        local all=map:GetDescendants()
        for _,word in ipairs(MAPSPOT[need]) do
            for _,o in ipairs(all) do
                if o:IsA("BasePart") and o.Name:lower():find(word,1,true) then
                    return o.Position
                end
            end
        end
    end

    local function findFurniture(words)
        local interiors=workspace:FindFirstChild("HouseInteriors")
        local folder=interiors and interiors:FindFirstChild("furniture")
        if not folder then return nil end
        for _,word in ipairs(words) do
            for _,model in ipairs(folder:GetDescendants()) do
                if model:IsA("Model") and model.Name:lower():find(word,1,true) then
                    local node,fid=model,nil
                    while node and node~=folder and not fid do
                        fid=node.Name:match("/([^/]+)$")
                        node=node.Parent
                    end
                    local blocks=model:FindFirstChild("UseBlocks")
                    local seat=blocks and blocks:FindFirstChildWhichIsA("BasePart",true)
                        or model:FindFirstChild("Seat1",true)
                    if fid and seat and seat:IsA("BasePart") then return fid,seat end
                end
            end
        end
    end

    local outsideHome -- diisi setelah findButton tersedia

    -- Tunggu sampai need hilang (2x pembacaan berturut-turut)
    local function samePet()
        local _,uid=activePet()
        if taskPet and uid~=taskPet then error("Pet diganti, deteksi ulang",0) end
    end

    local function waitCleared(id,need,timeout,each)
        local clear=0
        local t=tick()
        local started=t
        local last=progress[need] or 0
        while tick()-t<timeout and tick()-started<600 do
            samePet()
            if each then each() end
            pause(id,2)
            if hasNeed(need)==false then
                clear=clear+1
                if clear>=2 then return true end
            else
                clear=0
                local now=progress[need]
                if now and now>last then
                    last=now
                    t=tick()
                    statusL.Text="MENGERJAKAN: "..need.." "..math.floor(now*100).."%"
                end
            end
        end
        return false
    end

    local function useFurniture(id,need)
        local f=FURNITURE[need]
        local fid,seat=findFurniture(f.words)
        if outsideHome() then fid=nil end
        if not fid then
            enter(id,"housing","MainDoor",{house_owner=LP})
            -- Furniture bisa telat dimuat setelah pindah
            for i=1,10 do
                fid,seat=findFurniture(f.words)
                if fid then break end
                pause(id,1)
            end
        end
        if not fid then error("Pasang dulu "..f.item.." di rumah",0) end
        goTo(id,seat.Position)
        say(f.doing)
        invoke("HousingAPI/ActivateFurniture",LP,fid,seat.Name,{cframe=seat.CFrame},petModel())
        return waitCleared(id,need,90)
    end

    local function findToy()
        local ok,bag=pcall(readInventory)
        if not ok then return nil end
        local first
        for raw,items in pairs(bag) do
            if canonCat(raw)=="toys" and type(items)=="table" then
                for uid,item in pairs(items) do
                    if type(uid)=="string" and type(item)=="table" and type(item.id)=="string" then
                        if item.id:find("squeaky") then return uid end
                        if item.id:find("bone") or item.id:find("ball") or item.id:find("frisbee") then
                            first=uid
                        end
                    end
                end
            end
        end
        return first
    end

    local function play(id)
        local toy=findToy()
        if not toy then error("Tidak ada mainan lempar (squeaky bone / ball / frisbee)",0) end
        petModel()
        say("Bermain lempar mainan ("..tostring(toy):sub(1,6)..")")
        invoke("ToolAPI/Equip",toy,{})
        pause(id,1)
        local cleared=waitCleared(id,"Play",45,function()
            invoke("PetObjectAPI/CreatePetObject","__Enum_PetObjectCreatorType_1",
                {reaction_name="ThrowToyReaction",unique_id=toy})
            pause(id,3)
        end)
        pcall(function() invoke("ToolAPI/Unequip",toy,{}) end)
        return cleared
    end

    local function fire(name,...)
        local r=remote(name)
        local args=table.pack(...)
        local ok,e=pcall(function() r:FireServer(table.unpack(args,1,args.n)) end)
        if not ok then say(name.." gagal: "..tostring(e)) end
    end

    -- Kursi = part bernama sit/seat yang berada di dalam objek "stroller"
    local function findStrollerSeat()
        local ch,_,hrp=body()
        local best,bestD
        for _,root in ipairs({ch,workspace}) do
            for _,o in ipairs(root:GetDescendants()) do
                local n=o.Name:lower()
                if (n:find("sit",1,true) or n:find("seat",1,true)) and o:IsA("BasePart") then
                    local p,inStroller=o.Parent,false
                    while p and p~=root and not inStroller do
                        inStroller=p.Name:lower():find("stroller",1,true)~=nil
                        p=p.Parent
                    end
                    if inStroller then
                        local d=(o.Position-hrp.Position).Magnitude
                        if d<15 and (not bestD or d<bestD) then best,bestD=o,d end
                    end
                end
            end
            if best then return best end
        end
    end

    local function seated(pet,seat)
        local root=pet:FindFirstChild("HumanoidRootPart") or pet.PrimaryPart
        return root~=nil and (root.Position-seat.Position).Magnitude<=4
    end

    local function ride(id)
        local ok,bag=pcall(readInventory)
        local stroller
        for raw,items in pairs(ok and bag or {}) do
            if canonCat(raw)=="strollers" and type(items)=="table" then
                for uid in pairs(items) do
                    if type(uid)=="string" then stroller=uid break end
                end
            end
        end
        if not stroller then error("Tidak ada stroller di tas",0) end
        local pet=petModel()
        say("Equip stroller")
        invoke("ToolAPI/Equip",stroller,{})
        pause(id,2)
        local seat=findStrollerSeat()
        if not seat then
            local names={}
            for _,c in ipairs(LP.Character:GetChildren()) do
                if not c:IsA("BasePart") and not c:IsA("Accessory") then names[#names+1]=c.Name end
            end
            say("Isi karakter: "..table.concat(names,", "))
            error("Kursi stroller tidak ketemu",0)
        end
        local placed=false
        for attempt=1,3 do
            say("Angkat pet, taruh di stroller ("..attempt.."/3)")
            fire("AdoptAPI/HoldBaby",pet)
            pause(id,1.5)
            invoke("AdoptAPI/UseStroller",LP,pet,seat)
            pause(id,2)
            if seated(pet,seat) then placed=true break end
        end
        if not placed then
            say("Kursi: "..seat:GetFullName())
            fire("AdoptAPI/EjectBaby",pet)
            pcall(function() invoke("ToolAPI/Unequip",stroller,{}) end)
            error("Pet belum naik ke stroller",0)
        end
        say("Pet sudah di stroller, jalan")
        local _,hum,hrp=body()
        local center=hrp.Position
        local side=1
        local cleared=waitCleared(id,"Ride",90,function()
            hum:MoveTo(center+Vector3.new(side*14,0,0))
            side=-side
        end)
        fire("AdoptAPI/EjectBaby",pet)
        pcall(function() invoke("ToolAPI/Unequip",stroller,{}) end)
        return cleared
    end

    -- Bolak-balik kecil di sekitar titik supaya terhitung aktif
    local function wander(id,need,timeout,range)
        local _,hum,hrp=body()
        local center=hrp.Position
        local side=1
        return waitCleared(id,need,timeout,function()
            hum:MoveTo(center+Vector3.new(side*(range or 7),0,0))
            side=-side
        end)
    end

    -- Usap pet: gerakan sentuh asli di layar (tap pet, lalu gesek bolak-balik),
    -- ditambah remote sebagai cadangan
    local function screenOf(pet)
        local part=pet:FindFirstChild("HumanoidRootPart") or pet.PrimaryPart
        if not part then return nil end
        local v,onScreen=workspace.CurrentCamera:WorldToViewportPoint(part.Position)
        if not onScreen then return nil end
        local inset=game:GetService("GuiService"):GetGuiInset()
        return v.X,v.Y+inset.Y
    end

    local function touch(vim,state,x,y)
        if UIS.TouchEnabled then
            vim:SendTouchEvent(1,state,x,y)
        elseif state==1 then
            vim:SendMouseMoveEvent(x,y,game)
        else
            vim:SendMouseButtonEvent(x,y,0,state==0,game,0)
        end
    end

    local function tap(vim,x,y)
        touch(vim,0,x,y)
        task.wait(0.08)
        touch(vim,2,x,y)
    end

    local function rub(vim,x,y)
        touch(vim,0,x-60,y)
        for i=1,6 do
            local from=i%2==1 and -60 or 60
            for step=1,6 do
                touch(vim,1,x+from*(1-step/3),y)
                task.wait(0.03)
            end
        end
        touch(vim,2,x-60,y)
    end

    -- Tekan tombol GUI game: sinyal tombol (kalau executor bisa) atau sentuhan
    local function pressButton(vim,btn)
        if firesignal then
            local ok=pcall(function()
                firesignal(btn.MouseButton1Down)
                firesignal(btn.MouseButton1Click)
                firesignal(btn.Activated)
                firesignal(btn.MouseButton1Up)
            end)
            if ok then return true end
        end
        if not vim then return false end
        local p=btn.AbsolutePosition+btn.AbsoluteSize/2
        local inset=game:GetService("GuiService"):GetGuiInset()
        tap(vim,p.X,p.Y+inset.Y)
        return true
    end

    local function shownOnScreen(o,top)
        while o and o~=top do
            if o:IsA("GuiObject") and not o.Visible then return false end
            if o:IsA("LayerCollector") and not o.Enabled then return false end
            o=o.Parent
        end
        return true
    end

    -- BAHASA: kata kunci Inggris + padanannya. Tambah baris di sini kalau ada bahasa baru.
    local L10N={words={
        ["yes"]={"ya","iya","s\195\173","si","sim","oui","ja"},
        ["done"]={"selesai","listo","hecho","pronto","feito"},
        ["next"]={"selanjutnya","berikutnya","lanjut","siguiente","pr\195\179ximo"},
        ["back"]={"kembali","atr\195\161s","voltar"},
        ["pick up"]={"ambil","angkat","recoger","pegar"},
        ["drink"]={"minum","beber"},
        ["exit home"]={"keluar rumah","keluar dari rumah","salir de casa","sair da casa"},
        ["skip tutorial"]={"lewati tutorial","lewati panduan","saltar tutorial","pular tutorial"},
        ["nice!"]={"bagus!","keren!","mantap!"},
        ["play"]={"main","mainkan","jugar","jogar"},
        ["parent"]={"orang tua","orangtua"},
        ["baby"]={"bayi"},
        ["claim!"]={"klaim!","ambil!"},
        ["okay"]={"ok","oke","okey","baik","mengerti","aceptar","entendido"},
        ["doctor heart"]={"dokter heart","dokter jantung"},
        ["doctor"]={"dokter","m\195\169dico","doutor"},
        ["heal"]={"sembuh","obati","curar"},
        ["teleport"]={"teleportasi","teletransport"},
        ["starting soon"]={"akan segera dimulai","segera dimulai","will start soon","about to start",
            "comenzar\195\161 pronto","vai come\195\167ar"},
        ["mimics"]={"peniruan","peniru","mimik","imitadores"},
        ["holiday pix"]={"foto liburan"},
        ["frosting"]={"lapisan gula"},
        ["exit minigame"]={"keluar dari minigame","keluar minigame","keluar dari permainan mini",
            "keluar permainan mini","salir del minijuego","sair do minijogo"},
        ["species"]={"spesies","especies","esp\195\169cies"},
        ["we're back"]={"kami kembali","kita kembali"},
        ["re a hider"]={"kamu bersembunyi","anda bersembunyi","kamu penyembunyi","anda penyembunyi"},
        ["re a seeker"]={"kamu pencari","anda pencari","kamu adalah pencari","anda adalah pencari"},
        ["memorize"]={"hafalkan","ingatlah","memoriza","memorize o"},
        ["in the queue"]={"dalam antrean","dalam antrian","di antrean","di antrian"},
        ["game in progress"]={"permainan sedang berlangsung","game sedang berlangsung"},
        ["planning phase"]={"fase perencanaan","tahap perencanaan"},
    },cache={},seen={},out={},next=0,sent=0}

    -- terjemahan resmi Roblox sesuai bahasa pemain (kalau tersedia)
    function L10N.official(word)
        local hit=L10N.cache[word]
        if hit~=nil then return hit or nil end
        local ok,v=pcall(function()
            if not L10N.tr then
                L10N.tr=game:GetService("LocalizationService"):GetTranslatorForPlayerAsync(LP)
            end
            local source=word:sub(1,1):upper()..word:sub(2)
            local r=L10N.tr:Translate(game,source)
            if type(r)=="string" and r~="" and r:lower()~=word then return r:lower() end
        end)
        L10N.cache[word]=ok and v or false
        return ok and v or nil
    end

    -- exact=true untuk tombol (harus sama persis), false untuk kalimat
    function L10N.is(text,word,exact)
        text=tostring(text):lower()
        word=word:lower()
        local function hit(w)
            if exact then return text==w end
            return text:find(w,1,true)~=nil
        end
        if hit(word) then return true end
        for _,w in ipairs(L10N.words[word] or {}) do
            if hit(w) then return true end
        end
        local o=L10N.official(word)
        return o~=nil and hit(o)
    end

    -- Cari tombol berdasarkan tulisannya (tulisan di tombol atau di sebelahnya)
    local function findButton(word)
        local pg2=LP:FindFirstChild("PlayerGui")
        if not pg2 or not word then return nil end
        for _,o in ipairs(pg2:GetDescendants()) do
            if (o:IsA("TextLabel") or o:IsA("TextButton"))
                and L10N.is(o.Text,word,true) and shownOnScreen(o,pg2) then
                local node=o
                for level=1,4 do
                    if not node or node==pg2 then break end
                    if node:IsA("GuiButton") then return node end
                    local btn=node:FindFirstChildWhichIsA("GuiButton",true)
                    if btn and shownOnScreen(btn,pg2) then return btn end
                    node=node.Parent
                end
            end
        end
    end

    local function press(vim,word)
        local ok,done_=pcall(function()
            local btn=findButton(word)
            return btn~=nil and pressButton(vim,btn)
        end)
        return ok and done_
    end

    -- Cari NPC Doctor, id furniture-nya, dan UseBlock
    local function findDoctor()
        local bpos,bfid,bblock,bobj,brank
        local tops={}
        local houses=workspace:FindFirstChild("HouseInteriors")
        tops[#tops+1]=houses and houses:FindFirstChild("furniture")
        for _,name in ipairs({"Interiors","InteriorsStreamed"}) do
            local f=workspace:FindFirstChild(name)
            if f then tops[#tops+1]=f end
        end
        for _,root in pairs(tops) do
            for _,o in ipairs(root:GetDescendants()) do
                local low=o.Name:lower()
                if low:find("doctor",1,true) and (o:IsA("Model") or o:IsA("BasePart")) then
                    local node,fid,holder,inHospital=o,nil,o,false
                    while node and node~=root and not fid do
                        fid=node.Name:match("/([^/]+)$")
                        if node.Name:lower():find("hospital",1,true) then inHospital=true end
                        holder=node
                        node=node.Parent
                    end
                    local block=holder:FindFirstChild("UseBlock",true)
                    if not block then
                        local blocks=holder:FindFirstChild("UseBlocks",true)
                        block=blocks and blocks:FindFirstChildWhichIsA("BasePart",true)
                    end
                    local npc=o:FindFirstChild("NPC")
                    local body_=npc or o
                    local ok,pos=pcall(function() return body_:GetPivot().Position end)
                    if not ok or not pos then pos=block and block.Position or o.Position end
                    -- perabot "Doctor" di Hospital = Doctor Heart; pin/hiasan hanya cadangan
                    local rank=(low=="doctor" and o:IsA("Model")) and 10 or 0
                    if inHospital then rank=rank+5 end
                    if block then rank=rank+2 end
                    if npc then rank=rank+1 end
                    if pos and (not brank or rank>brank) then
                        bpos,bfid,bblock,bobj,brank=pos,fid,block,body_,rank
                    end
                end
            end
        end
        return bpos,bfid,bblock,bobj,brank
    end

    local function worldPos(o)
        local ok,p=pcall(function()
            if o:IsA("Attachment") then return o.WorldPosition end
            if o:IsA("BasePart") then return o.Position end
            return o:GetPivot().Position
        end)
        return ok and p or nil
    end

    -- benda tempat tulisan / gelembung menempel
    local function anchorOf(board)
        local ok,t=pcall(function() return board.Adornee or board.Parent end)
        return ok and t or nil
    end

    local function below(top)
        local ok,l=pcall(function() return top:GetDescendants() end)
        return ok and l or {}
    end

    local function places()
        return {workspace,LP:FindFirstChild("PlayerGui")}
    end

    -- Doctor Heart dicari dari tulisan namanya (atau nama humanoid), bukan nama objek
    local function doctorByName()
        for _,top in pairs(places()) do
            for _,o in ipairs(below(top)) do
                local found,target
                pcall(function()
                    if o:IsA("TextLabel") then
                        local t=tostring(o.Text):gsub("<[^>]*>",""):lower():match("^%s*(.-)%s*$")
                        if L10N.is(t,"doctor heart",true) then
                            local board=o:FindFirstAncestorWhichIsA("BillboardGui")
                                or o:FindFirstAncestorWhichIsA("SurfaceGui")
                            target=board and anchorOf(board)
                        end
                    elseif o:IsA("Humanoid") and L10N.is(tostring(o.DisplayName):lower(),"doctor heart",true) then
                        target=o.Parent
                    end
                    found=target and worldPos(target)
                end)
                if found then return found,target end
            end
        end
    end

    -- gelembung tangan di dekat dokter (bukan milik pet / karakter sendiri)
    local function pressBubbles(vim,pos)
        local n=0
        for _,top in pairs(places()) do
            for _,o in ipairs(below(top)) do
                pcall(function()
                    if not (o:IsA("BillboardGui") and o.Enabled) then return end
                    local target=anchorOf(o)
                    local at=target and worldPos(target)
                    if not at then return end
                    local d=Vector3.new(at.X-pos.X,0,at.Z-pos.Z).Magnitude
                    local mine=false
                    pcall(function() mine=target:IsDescendantOf(LP.Character) end)
                    pcall(function() mine=mine or target:IsDescendantOf(petModel()) end)
                    if d>5 or mine then return end
                    for _,b in ipairs(o:GetDescendants()) do
                        if n<4 and b:IsA("GuiButton") and shownOnScreen(b,o) then
                            pressButton(vim,b)
                            n=n+1
                        end
                    end
                end)
            end
        end
        return n>0
    end

    local function seenText(word)
        local pg2=LP:FindFirstChild("PlayerGui")
        for _,o in ipairs(pg2 and pg2:GetDescendants() or {}) do
            if (o:IsA("TextLabel") or o:IsA("TextButton")) and L10N.is(tostring(o.Text):lower(),word)
                and shownOnScreen(o,pg2) then
                local ours=false
                pcall(function() ours=o:IsDescendantOf(gui) end)
                if not ours then return true end
            end
        end
        return false
    end

    -- true hanya kalau dialog dokter sedang tampil (ada tombol Yes + kata dokter/sembuh)
    local function healDialogOpen()
        if seenText("teleport") then return false end
        local doctor,heal_=seenText("doctor"),seenText("heal")
        if doctor and heal_ then return true end
        return (doctor or heal_) and findButton("Yes")~=nil
    end

    local function hospitalDump(obj,pos)
        local out={}
        pcall(function()
            local _,_,hrp=body()
            local function at(v)
                return v and (math.floor(v.X)..","..math.floor(v.Y)..","..math.floor(v.Z)) or "-"
            end
            out[#out+1]="saya "..at(hrp.Position).." | doctor "..(obj and obj:GetFullName() or "?").." "..at(pos)
            for _,o in ipairs(workspace:GetDescendants()) do
                if #out<300 and (o:IsA("ProximityPrompt") or o.Name:lower():find("doctor",1,true)) then
                    out[#out+1]=o.ClassName.." "..o:GetFullName()
                end
            end
            local pg2=LP:FindFirstChild("PlayerGui")
            for _,o in ipairs(pg2 and pg2:GetDescendants() or {}) do
                if #out<600 and (o:IsA("TextLabel") or o:IsA("TextButton")) and o.Text~="" and shownOnScreen(o,pg2) then
                    out[#out+1]="TEKS "..o:GetFullName().." = "..o.Text
                end
            end
        end)
        local text_=table.concat(out,"\n")
        pcall(function() writefile("exaud_hospital.txt",text_) end)
        if Farm.sendFile then pcall(Farm.sendFile,"exaud_hospital.txt",text_) end
    end

    local function heal(id)
        enter(id,"Hospital","MainDoor")
        local pos,fid,block,obj,face
        for i=1,10 do
            -- 1) perabot dokternya sendiri  2) papan nama  3) benda apa saja bernama doctor
            local p2,f2,b2,o2,rank=findDoctor()
            if p2 and rank>=10 then
                pos,fid,block,obj=p2,f2,b2,o2
                pcall(function() face=o2:GetPivot().LookVector end)
                break
            end
            if i>=3 then
                local at,target=doctorByName()
                local near=false
                pcall(function()
                    local _,_,h=body()
                    near=(at-h.Position).Magnitude<200
                end)
                if at and near then
                    pos,obj=at,target
                    pcall(function() face=target.CFrame.LookVector end)
                    break
                end
            end
            if i>=5 and p2 then pos,fid,block,obj=p2,f2,b2,o2 break end
            pause(id,1)
        end
        local ch,hum,hrp=body()
        local function jump(to)
            hum.Sit=false
            ch:PivotTo(CFrame.new(to))
            hrp.AssemblyLinearVelocity=Vector3.new(0,0,0)
            pause(id,1)
        end
        local start=hrp.Position
        local forward=Vector3.new(0,0,-1)
        pcall(function() forward=hrp.CFrame.LookVector end)
        if pos then
            say("Menuju Doctor Heart")
            -- langsung ke depan dokter, dari arah pintu
            local away=Vector3.new(start.X-pos.X,0,start.Z-pos.Z)
            local dir=away.Magnitude>0.5 and away.Unit or Vector3.new(0,0,1)
            if face then
                local flat=Vector3.new(face.X,0,face.Z)
                if flat.Magnitude>0.5 then dir=flat.Unit end
            end
            -- di depan meja, menghadap dokter (kamera ikut supaya ketukan tepat)
            jump(Vector3.new(pos.X,start.Y,pos.Z)+dir*6)
            pcall(function()
                ch:PivotTo(CFrame.lookAt(hrp.Position,Vector3.new(pos.X,hrp.Position.Y,pos.Z)))
                workspace.CurrentCamera.CFrame=CFrame.lookAt(hrp.Position+dir*6+Vector3.new(0,5,0),pos)
            end)
        else
            say("Doctor tidak terbaca, maju dari pintu")
        end
        local okV,vim=pcall(function() return game:GetService("VirtualInputManager") end)
        if not okV then vim=nil end
        local wasVisible=root.Visible
        root.Visible=false
        local tries,steps=0,0
        -- cara langsung: aktifkan perabot dokter dan jawab "Yes"
        if fid and hasNeed("Sick")~=false then
            say("Berobat lewat perabot dokter ("..fid..")")
            pcall(invoke,"HousingAPI/ActivateInteriorFurniture",fid,block and block.Name or "UseBlock","Yes",LP.Character)
            for i=1,6 do
                if hasNeed("Sick")==false then break end
                pause(id,1)
            end
        end
        local function ask()
            local way=(tries-1)%4+1
            -- cara utama: tekan gelembung tangan di atas dokter
            if pos then
                pressBubbles(vim,pos)
                pause(id,1)
                if healDialogOpen() then return end
                if vim then
                    for _,drop in ipairs({1.5,2.5,0.5}) do
                        pcall(function()
                            local v,on=workspace.CurrentCamera:WorldToViewportPoint(pos-Vector3.new(0,drop,0))
                            if on then tap(vim,v.X,v.Y) end
                        end)
                        pause(id,0.8)
                        if healDialogOpen() then return end
                    end
                end
            end
            if way==1 then
                press(vim,"Doctor Heart")
            elseif way==2 then
                for _,p in ipairs(workspace:GetDescendants()) do
                    if p:IsA("ProximityPrompt") then
                        local ok,near=pcall(function() return (p.Parent:GetPivot().Position-hrp.Position).Magnitude<12 end)
                        if ok and near then
                            if fireproximityprompt then fireproximityprompt(p)
                            else p:InputHoldBegin() task.wait((p.HoldDuration or 0)+0.15) p:InputHoldEnd() end
                        end
                    end
                end
            elseif way==3 then
                if fid and block then
                    invoke("HousingAPI/ActivateInteriorFurniture",fid,block.Name,"Yes",LP.Character)
                end
            elseif vim and pos then
                pcall(function()
                    local v,on=workspace.CurrentCamera:WorldToViewportPoint(pos)
                    if on then tap(vim,v.X,v.Y) end
                end)
            end
        end
        local ok,cleared=pcall(waitCleared,id,"Sick",60,function()
            if hasNeed("Sick")==false then return end -- sudah sembuh, jangan bayar lagi
            tries=tries+1
            if not healDialogOpen() then
                ask()
                pause(id,1)
            end
            if healDialogOpen() then
                say(press(vim,"Yes") and "Tekan Yes" or "Tombol Yes tidak bisa ditekan")
                pause(id,2)
            elseif tries%4==0 and steps<6 then
                -- percakapan belum muncul: maju sedikit lagi
                steps=steps+1
                if pos then
                    local d=Vector3.new(pos.X-hrp.Position.X,0,pos.Z-hrp.Position.Z)
                    if d.Magnitude>3.5 then jump(hrp.Position+d.Unit*1.5) end
                else
                    jump(start+Vector3.new(forward.X,0,forward.Z).Unit*(4*steps))
                end
            end
        end)
        root.Visible=wasVisible
        if not ok then
            if tostring(cleared)~="STOP" then hospitalDump(obj,pos) end
            error(cleared,0)
        end
        if cleared==false then hospitalDump(obj,pos) end
        return cleared
    end

    local function petMe(id)
        local pet=petModel()
        local _,uid=activePet()
        local part=pet:FindFirstChild("HumanoidRootPart") or pet.PrimaryPart
        if part then goTo(id,part.Position) end
        local okV,vim=pcall(function() return game:GetService("VirtualInputManager") end)
        if not okV then vim=nil say("Executor tidak mendukung sentuhan otomatis") end
        -- jendela script disembunyikan supaya sentuhan tidak kena menu
        local wasVisible=root.Visible
        root.Visible=false
        local opened,reported,picked=false,false,false
        local name=petName()
        local rounds=0
        local ok,cleared=pcall(function()
            pcall(fire,"AdoptAPI/FocusPet",pet)
            pause(id,1)
            return waitCleared(id,"Pet Me",45,function()
                pcall(fire,"AilmentsAPI/ProgressPetMeAilment",uid)
                if not vim then return end
                local done_,err=pcall(function()
                    local x,y=screenOf(pet)
                    if not x then error("pet tidak terlihat di layar",0) end
                    rounds=rounds+1
                    -- persen tidak naik setelah 3 putaran: coba PICK UP dulu
                    if rounds==4 and not picked and (progress["Pet Me"] or 0)==0 then
                        picked=press(vim,"PICK UP")
                        if picked then
                            say("Pet diangkat, usap lagi")
                            task.wait(1.5)
                            x,y=screenOf(pet)
                            if not x then error("pet tidak terlihat di layar",0) end
                        end
                    end
                    if not opened then
                        if press(vim,name) then
                            say("Tombol "..name.." ditekan")
                        else
                            say("Tombol nama pet tidak ketemu, tap pet")
                            tap(vim,x,y)
                        end
                        opened=true
                        task.wait(1.5)
                        x,y=screenOf(pet)
                        if not x then error("pet tidak terlihat di layar",0) end
                        say("Usap layar di "..math.floor(x)..","..math.floor(y))
                    end
                    rub(vim,x,y)
                end)
                if not done_ and not reported then
                    reported=true
                    say("Usap gagal: "..tostring(err))
                end
            end)
        end)
        if picked then pcall(fire,"AdoptAPI/EjectBaby",pet) end
        if opened then press(vim,"BACK") end
        pcall(fire,"AdoptAPI/UnfocusPet",pet)
        root.Visible=wasVisible
        if not ok then error(cleared,0) end
        return cleared
    end

    local function goSpot(id,need)
        local saved=savedSpot(need)
        if saved then
            local area,origin=currentArea()
            if area~=saved.area then
                local base=saved.area:match("^[^!:]+") or saved.area
                enter(id,base,base=="MainMap" and "Neighborhood/MainDoor" or "MainDoor")
                for i=1,10 do
                    area,origin=currentArea()
                    if area==saved.area then break end
                    pause(id,1)
                end
            end
            if area~=saved.area then
                error("Area "..saved.area.." tidak terbuka (sekarang "..tostring(area)..")",0)
            end
            goTo(id,origin+Vector3.new(saved.off[1],saved.off[2],saved.off[3]))
        else
            enter(id,"MainMap","Neighborhood/MainDoor")
            local pos=findMapSpot(need)
            if not pos then error("Berdiri di "..need.." lalu tekan SAVE "..need:upper(),0) end
            goTo(id,pos)
        end
        say("Sudah di lokasi, menunggu "..need.." selesai")
    end

    local function findDrink()
        local ok,bag=pcall(readInventory)
        for raw,items in pairs(ok and bag or {}) do
            if canonCat(raw)=="food" and type(items)=="table" then
                for uid,item in pairs(items) do
                    local n=type(item)=="table" and type(item.id)=="string" and item.id:lower()
                    if n and type(uid)=="string" and (n:find("water",1,true) or n:find("tea",1,true)
                        or n:find("lemonade",1,true) or n:find("drink",1,true)) then
                        return uid,n
                    end
                end
            end
        end
    end

    -- Tiga cara berurutan: mangkuk, tombol Drink, lalu minuman dari tas
    local function thirsty(id)
        local words={"petwaterbowl","waterbowl","water_bowl","petwater"}
        local fid,seat=findFurniture(words)
        if outsideHome() then fid=nil end
        if not fid then
            enter(id,"housing","MainDoor",{house_owner=LP})
            for i=1,10 do
                fid,seat=findFurniture(words)
                if fid then break end
                pause(id,1)
            end
        end
        if fid then
            goTo(id,seat.Position)
            say("Minum: cara 1 (mangkuk, "..seat.Name..")")
            invoke("HousingAPI/ActivateFurniture",LP,fid,seat.Name,{cframe=seat.CFrame},petModel())
            if waitCleared(id,"Thirsty",12) then return true end
            say("Minum: cara 2 (tombol Drink)")
            local okV,vim=pcall(function() return game:GetService("VirtualInputManager") end)
            local wasVisible=root.Visible
            root.Visible=false
            pause(id,1)
            press(okV and vim or nil,"Drink")
            root.Visible=wasVisible
            if waitCleared(id,"Thirsty",12) then return true end
        else
            say("Mangkuk air tidak ketemu")
        end
        local uid,name=findDrink()
        if not uid then error("Mangkuk gagal dan tidak ada minuman di tas",0) end
        say("Minum: cara 3 ("..name..")")
        local _,petUid=activePet()
        petModel()
        invoke("ToolAPI/Equip",uid,{})
        pause(id,1.5)
        invoke("PetObjectAPI/CreatePetObject","__Enum_PetObjectCreatorType_2",
            {additional_consume_uniques={},pet_unique=petUid,unique_id=uid})
        local cleared=waitCleared(id,"Thirsty",30)
        pcall(function() invoke("ToolAPI/Unequip",uid,{}) end)
        return cleared
    end

    -- Tanda tanya: klik pet, klik ikon "?", pilih kartu acak
    local function guiPath(o)
        local t={}
        for i=1,6 do
            if not o or o.Name=="PlayerGui" then break end
            table.insert(t,1,tostring(o.Name))
            o=o.Parent
        end
        return table.concat(t,".")
    end

    local function visibleButtons()
        local out={}
        local pg2=LP:FindFirstChild("PlayerGui")
        if not pg2 then return out end
        for _,o in ipairs(pg2:GetDescendants()) do
            if o:IsA("GuiButton") and shownOnScreen(o,pg2) then out[#out+1]=o end
        end
        return out
    end

    local function dumpButtons(title,list,out)
        out[#out+1]="== "..title
        for i=1,math.min(#list,80) do out[#out+1]=guiPath(list[i]) end
    end

    local function mysteryIcon()
        for _,o in ipairs(visibleButtons()) do
            if guiPath(o):lower():find("mystery",1,true) then return o end
        end
        return findButton("?")
    end

    local function labelsWith(word)
        local out={}
        local pg2=LP:FindFirstChild("PlayerGui")
        if not pg2 then return out end
        for _,o in ipairs(pg2:GetDescendants()) do
            if (o:IsA("TextLabel") or o:IsA("TextButton")) and o.Text:lower():find(word,1,true)
                and shownOnScreen(o,pg2) then out[#out+1]=o end
        end
        return out
    end

    -- sentuhan asli di tengah tulisan; kalau tidak bisa, tekan tombol induknya
    local function pressLabel(vim,l)
        if vim then
            local ok=pcall(function()
                local p=l.AbsolutePosition+l.AbsoluteSize/2
                local inset=game:GetService("GuiService"):GetGuiInset()
                tap(vim,p.X,p.Y+inset.Y)
            end)
            if ok then return end
        end
        local node=l
        for i=1,4 do
            if not node then return end
            local b=node:IsA("GuiButton") and node or node:FindFirstChildWhichIsA("GuiButton",true)
            if b then pressButton(vim,b) return end
            node=node.Parent
        end
    end

    local function chooser() return labelsWith("what your")[1] end

    -- HP menulis "Tap to ...", tablet/keyboard menulis "Click to ..."
    local function anyLabel(list)
        for _,w in ipairs(list) do
            local found=labelsWith(w)
            if #found>0 then return found end
        end
        return {}
    end
    local function selectCards()
        return anyLabel({"click to select","tap to select","klik untuk memilih","ketuk untuk memilih",
            "klik untuk pilih","ketuk untuk pilih"})
    end

    -- ketuk gelembung "?" (lewat nama, lalu cek semua posisi gelembung di layar)
    local function openChooser(id,vim)
        local function opened() return chooser()~=nil or #selectCards()>0 end
        local function closeOk()
            if findButton("okay") and press(vim,"okay") then pause(id,1) end
        end
        closeOk()
        local icon=mysteryIcon()
        if icon then
            pcall(pressButton,vim,icon)
            pause(id,1.5)
            if opened() then return true end
            closeOk()
        end
        if not vim then return false end
        for _,spot in ipairs({{0.69,0.675},{0.31,0.675},{0.69,0.325},{0.31,0.325},{0.5,0.175}}) do
            if hasNeed("Mystery")==false then return false end
            local size=workspace.CurrentCamera.ViewportSize
            tap(vim,size.X*spot[1],size.Y*spot[2])
            pause(id,1.5)
            if opened() then return true end
            closeOk()
        end
        return false
    end

    local function mysteryTouch(id,vim,out)
        local pet=petModel()
        local part=pet:FindFirstChild("HumanoidRootPart") or pet.PrimaryPart
        if part then goTo(id,part.Position) end
        for attempt=1,4 do
            if #selectCards()==0 and not chooser() then
                if not findButton("BACK") then
                    pcall(fire,"AdoptAPI/FocusPet",pet)
                    if not press(vim,petName()) and vim then
                        local x,y=screenOf(pet)
                        if x then tap(vim,x,y) end
                    end
                    say("Klik pet ("..attempt.."/4)")
                    pause(id,2)
                end
                if openChooser(id,vim) then say("Klik tanda tanya")
                else say("Gelembung ? belum ketemu") end
            end
            if chooser() and #selectCards()==0 then
                pressLabel(vim,anyLabel({"click to start","tap to start","klik untuk mulai","ketuk untuk mulai"})[1]
                    or chooser())
                pause(id,2)
            end
            local cards=selectCards()
            if #cards>0 then
                local card=cards[math.random(1,#cards)]
                pressLabel(vim,card)
                say("Pilih kartu acak dari "..#cards)
                pause(id,3)
                if vim and #selectCards()>0 then
                    -- ketukan tidak mempan: tekan tombol kartunya
                    pressLabel(nil,card)
                    pause(id,3)
                end
                if hasNeed("Mystery")==false then break end
            else
                dumpButtons("percobaan "..attempt,visibleButtons(),out)
            end
        end
        press(vim,"BACK")
        return hasNeed("Mystery")==false
    end

    local function mystery(id)
        local _,uid=activePet()
        if not uid then error("Equip pet dulu",0) end
        local options={table.unpack(mysteryOptions)}
        local okV,vim=pcall(function() return game:GetService("VirtualInputManager") end)
        if not okV then vim=nil end
        local out={}
        local wasVisible=root.Visible
        root.Visible=false
        local ok,cleared=pcall(mysteryTouch,id,vim,out)
        root.Visible=wasVisible
        pcall(fire,"AdoptAPI/UnfocusPet",petModel())
        pcall(function() writefile("exaud_mystery_scan.txt",table.concat(out,"\n")) end)
        if not ok then
            if tostring(cleared)=="STOP" then error("STOP",0) end
            say("Klik tanda tanya gagal: "..tostring(cleared))
        elseif cleared then return true end
        local kinds=#options>0 and options or {"hungry","thirsty","sleepy","dirty","school",
            "salon","pizza_party","camping","bored","walk","ride","play","pet_me","toilet",
            "sick","beach_party"}
        say("Cara cadangan: pilih acak lewat remote")
        for attempt=1,15 do
            fire("AilmentsAPI/ChooseMysteryAilment",uid,"mystery",math.random(1,3),
                kinds[math.random(1,#kinds)])
            pause(id,1)
            if hasNeed("Mystery")==false then return true end
        end
        return false
    end

    -- jalan / ride / stroller dikerjakan di luar rumah (di dalam terlalu sempit)
    local function goOutside(id)
        if place=="MainMap" and not findButton("Exit Home") then return end
        say("Keluar dulu supaya tempatnya luas")
        enter(id,"MainMap","Neighborhood/MainDoor")
        if findButton("Exit Home") then
            local okV,vim=pcall(function() return game:GetService("VirtualInputManager") end)
            local wasVisible=root.Visible
            root.Visible=false
            press(okV and vim or nil,"Exit Home")
            root.Visible=wasVisible
            pause(id,5)
        end
    end

    -- Go to the Party: klik pet, klik gelembung pesta, tekan tombol "Go to the Party"
    local function party(id)
        local okV,vim=pcall(function() return game:GetService("VirtualInputManager") end)
        if not okV then vim=nil end
        local function goLabel()
            for _,w in ipairs({"go to the party","go to party","pergi ke pesta","ke pesta"}) do
                local found=labelsWith(w)
                if found[1] then return found[1] end
            end
        end
        local function bubbles()
            local out={}
            for _,o in ipairs(visibleButtons()) do
                if guiPath(o):lower():find("party",1,true) then out[#out+1]=o end
            end
            return out
        end
        local wasVisible=root.Visible
        local went=false
        local ok,e=pcall(function()
            root.Visible=false
            for attempt=1,4 do
                local label=goLabel()
                if not label then
                    local pet=petModel()
                    if not findButton("BACK") then
                        local part=pet:FindFirstChild("HumanoidRootPart") or pet.PrimaryPart
                        if part then goTo(id,part.Position) end
                        pcall(fire,"AdoptAPI/FocusPet",pet)
                        if not press(vim,petName()) and vim then
                            local x,y=screenOf(pet)
                            if x then tap(vim,x,y) end
                        end
                        say("Pesta: klik pet ("..attempt.."/4)")
                        pause(id,2)
                    end
                    for _,b in ipairs(bubbles()) do
                        if goLabel() then break end
                        pcall(pressButton,vim,b)
                        pause(id,1.5)
                    end
                    if vim and not goLabel() then
                        for _,spot in ipairs({{0.5,0.175},{0.31,0.325},{0.31,0.675},{0.69,0.325},{0.69,0.675}}) do
                            local size=workspace.CurrentCamera.ViewportSize
                            tap(vim,size.X*spot[1],size.Y*spot[2])
                            pause(id,1.5)
                            if goLabel() then break end
                            if findButton("okay") then press(vim,"okay") pause(id,1) end
                        end
                    end
                    label=goLabel()
                end
                if label then
                    pressLabel(vim,label)
                    say("Pesta: tekan Go to the Party")
                    pause(id,3)
                    if goLabel() then pressLabel(nil,label) pause(id,3) end
                    went=true
                    break
                end
            end
            if findButton("BACK") then press(vim,"BACK") end
        end)
        root.Visible=wasVisible
        pcall(fire,"AdoptAPI/UnfocusPet",petModel())
        if not ok then
            if tostring(e)=="STOP" then error("STOP",0) end
            say("Pesta: gagal, "..tostring(e))
        end
        if not went then
            say("Pesta: tombol Go to the Party belum ketemu, ke map utama")
            goOutside(id)
        end
        pause(id,4)
        place=nil
        say("Di pesta, menunggu selesai")
        return wander(id,"Party",120)
    end

    local function perform(id,need)
        if need=="Party" then return party(id) end
        if need=="Thirsty" then return thirsty(id) end
        if need=="Mystery" then return mystery(id) end
        if need=="Pet Me" then return petMe(id) end
        if need=="Sick" then return heal(id) end
        if need=="Ride" then
            goOutside(id)
            return ride(id)
        end
        if need=="Bored" then
            local ok,result=pcall(useFurniture,id,need)
            if ok then return result end
            if tostring(result)=="STOP" then error("STOP",0) end
            say("Piano tidak bisa dipakai, ke playground")
            goSpot(id,"Playground")
            return wander(id,"Bored",90)
        end
        if FURNITURE[need] then return useFurniture(id,need) end
        if need=="Play" then return play(id) end
        if need=="Walk" then
            goOutside(id)
            say("Jalan bersama pet")
            return wander(id,need,90,14)
        end
        if need=="Cat Cafe" then
            -- nama area kafe tidak muncul di Interiors, jadi cukup percaya
            -- teleportnya; titik tersimpan hanya kalau teleport gagal
            if enter(id,"CatCafe","MainDoor") then
                say("Sudah di Cat Cafe, menunggu selesai")
                return wander(id,need,90)
            end
            goSpot(id,need)
            return wander(id,need,90)
        end
        if INTERIOR[need] then
            enter(id,INTERIOR[need],"MainDoor")
            say("Sudah di lokasi, menunggu "..need.." selesai")
            return wander(id,need,90)
        end
        if MAPSPOT[need] then
            goSpot(id,need)
            return wander(id,need,90)
        end
        return false
    end

    -- UI
    local function text(txt,y,h,size,col,font)
        local l=Instance.new("TextLabel")
        l.Position=UDim2.fromOffset(14,y)
        l.Size=UDim2.new(1,-28,0,h)
        l.BackgroundTransparency=1
        l.Font=font or FN
        l.Text=txt
        l.TextSize=size
        l.TextColor3=col or C.text
        l.TextWrapped=true
        l.TextXAlignment=Enum.TextXAlignment.Left
        l.TextYAlignment=Enum.TextYAlignment.Top
        l.Parent=pg
        return l
    end
    local function button(txt,x,y,w,fn)
        local b=Instance.new("TextButton")
        b.Position=UDim2.fromOffset(x,y)
        b.Size=UDim2.fromOffset(w,32)
        b.BackgroundColor3=C.cell
        b.BorderSizePixel=0
        b.Font=FB
        b.Text=txt
        b.TextSize=10
        b.TextColor3=C.text
        b.Parent=pg
        corner(b,8)
        tr(b)
        b.MouseButton1Click:Connect(fn)
        -- dicatat supaya AUTO MULAI bisa menyalakan tombol ini sendiri
        Farm.clicks=Farm.clicks or {}
        Farm.clicks[txt]={b=b,fn=fn}
        return b
    end

    text("AUTO CARE",12,22,18,C.green,FT)
    statusL=text("STOPPED",40,18,13,C.amber,FB)
    needL=text("Need: -",64,36,10,C.text)

    if type(Config.farm)~="table" then Config.farm={} end
    -- AUTO MULAI dinyalakan sekali untuk semua pengaturan lama; sesudah itu pilihanmu diingat
    if Config.farm.autover~=2 then
        Config.farm.autover=2
        Config.farm.autostart=true
        scfg()
    end
    local autoB
    autoB=button("AUTO MULAI: "..(Config.farm.autostart and "ON" or "OFF"),366,102,170,function()
        Config.farm.autostart=not Config.farm.autostart
        autoB.Text="AUTO MULAI: "..(Config.farm.autostart and "ON" or "OFF")
        scfg()
        if Config.farm.autostart and Farm.autoRun then Farm.autoRun() end
    end)

    -- AUTO EVENT: pungut gingerbread di map saat tidak ada need
    local eventOn=false
    local skip={}

    local function balance()
        local d=me()
        if not d then return nil end
        for _,g in ipairs({d,d.currencies or {},d.wallet or {}}) do
            local v=g.gingerbread_2026 or g.gingerbread
            if type(v)=="number" then return v end
        end
    end

    local function named(o,words,levels)
        for i=1,levels do
            if not o or o==workspace then return false end
            local n=o.Name:lower()
            for _,w in ipairs(words) do
                if n:find(w,1,true) then return true end
            end
            o=o.Parent
        end
        return false
    end

    -- Hanya part yang bisa disentuh DAN bernama gingerbread, terdekat dulu
    local function findPickups()
        local _,_,hrp=body()
        local out={}
        for _,o in ipairs(workspace:GetDescendants()) do
            if o:IsA("TouchTransmitter") then
                local p=o.Parent
                if p and p:IsA("BasePart") and named(p,{"gingerbread"},4)
                    and tick()>=(skip[p] or 0) then
                    local d=(p.Position-hrp.Position).Magnitude
                    if d<1500 then out[#out+1]={part=p,d=d} end
                end
            end
        end
        table.sort(out,function(a,b) return a.d<b.d end)
        return out
    end

    local function collect(id)
        local list=findPickups()
        if #list==0 then
            statusL.Text="EVENT: tidak ada gingerbread di area ini"
            return
        end
        local before=balance()
        statusL.Text="EVENT: memungut ("..#list.." terlihat)"
        for i=1,math.min(5,#list) do
            if not alive(id) then error("STOP",0) end
            local part=list[i].part
            if part.Parent then
                local ch,hum,hrp=body()
                hum.Sit=false
                ch:PivotTo(CFrame.new(part.Position+Vector3.new(0,2,0)))
                if firetouchinterest then
                    pcall(function()
                        firetouchinterest(hrp,part,0)
                        firetouchinterest(hrp,part,1)
                    end)
                end
                skip[part]=tick()+120
                pause(id,1)
            end
        end
        local after=balance()
        if before and after and after>before then
            say("Event: +"..(after-before).." gingerbread")
        else
            say("Event: disentuh, saldo belum naik")
        end
    end

    -- Catat objek event supaya bisa dikenali tepat
    local function scanEvent()
        local words={"gingerbread","present","skat","advent","calendar","mimic","frost","christmas","winter","snow"}
        local seen,out={},{}
        for _,o in ipairs(workspace:GetDescendants()) do
            if (o:IsA("TouchTransmitter") or o:IsA("ProximityPrompt") or o:IsA("Model"))
                and named(o,words,3) then
                local name=o:GetFullName():gsub("%d+","#")
                if not seen[name] then
                    seen[name]=true
                    local line=o.ClassName.."  "..name
                    if o:IsA("Model") then out[#out+1]=line
                    else table.insert(out,1,line) end
                end
            end
            if #out>=200 then break end
        end
        pcall(function() writefile("exaud_event_scan.txt",table.concat(out,"\n")) end)
        say("Scan: "..#out.." objek, disimpan ke exaud_event_scan.txt")
        for i=math.min(6,#out),1,-1 do say(out[i]) end
    end

    local eventB
    eventB=button("AUTO EVENT: OFF",14,544,170,function()
        eventOn=not eventOn
        eventB.Text="AUTO EVENT: "..(eventOn and "ON" or "OFF")
        if eventOn and not running then say("Tekan START AUTO CARE juga") end
    end)
    button("SCAN EVENT",190,544,170,function()
        local ok,e=pcall(scanEvent)
        if not ok then say("Scan gagal: "..tostring(e)) end
    end)

    outsideHome=function()
        return place~=nil and place~="housing" and findButton("Exit Home")==nil
    end

    local lastLeave=-1000
    local function leaveHome(id)
        if place=="MainMap" and not findButton("Exit Home") then return end
        if tick()<lastLeave+30 then return end
        lastLeave=tick()
        say("Tidak ada need, keluar rumah")
        enter(id,"MainMap","Neighborhood/MainDoor")
        if findButton("Exit Home") then
            local okV,vim=pcall(function() return game:GetService("VirtualInputManager") end)
            local wasVisible=root.Visible
            root.Visible=false
            press(okV and vim or nil,"Exit Home")
            root.Visible=wasVisible
            pause(id,5)
        end
    end

    local function halt()
        running=false
        session=session+1
        startB.Text="START AUTO CARE"
        statusL.Text="STOPPED | selesai "..done.." / gagal "..failed
        pcall(function()
            local _,hum,hrp=body()
            hum:MoveTo(hrp.Position)
        end)
    end

    startB=button("START AUTO CARE",14,102,346,function()
        if running then halt() say("Dihentikan") return end
        running=true
        session=session+1
        local id=session
        cooldown={}
        startB.Text="STOP"
        say("Auto Care mulai")
        place=nil
        local idle=0
        task.spawn(function()
            while running and session==id and gui.Parent do
                if not alive(id) then
                    statusL.Text=mimicsBusy and "MENUNGGU (minigame)"
                        or "MENUNGGU (trade / pet tools sedang jalan)"
                else
                    if Farm.switch then
                        local ok,e=pcall(Farm.switch,id)
                        if session~=id then return end
                        if not ok and tostring(e)~="STOP" then say("Farm: "..tostring(e)) end
                    end
                    if not activePet() then
                        statusL.Text="MENGAMBIL PET..."
                        pickPet()
                        if session~=id then return end
                    end
                    statusL.Text="MENDETEKSI NEED..."
                    local name=petName()
                    local list=readNeeds()
                    local pick
                    for _,n in ipairs(list or {}) do
                        if tick()>=(cooldown[n] or 0) then pick=n break end
                    end
                    local shown={}
                    for _,n in ipairs(list or {}) do
                        shown[#shown+1]=n..(progress[n] and progress[n]>0 and
                            " "..math.floor(progress[n]*100).."%" or "")
                    end
                    needL.Text=not name and "Equip pet dulu" or
                        (name.." butuh: "..(not list and "data tidak terbaca" or
                        #shown>0 and table.concat(shown,", ") or "tidak ada yang dikenali")
                        .."\nData game: "..table.concat(rawKinds,", "))
                    local _,uid=activePet()
                    if uid~=taskPet then cooldown={} end
                    if uid and Config.last_pet~=uid then Config.last_pet=uid scfg() end
                    taskPet=uid
                    if pick then
                        idle=0
                        statusL.Text="MENGERJAKAN: "..pick
                        local ok,result=pcall(perform,id,pick)
                        if session~=id then return end
                        if ok and result then
                            done=done+1
                            say(pick.." selesai (terverifikasi)")
                            if Farm.task then pcall(Farm.task,pick,true) end
                        elseif tostring(result)~="STOP" then
                            failed=failed+1
                            if Farm.task then pcall(Farm.task,pick,false) end
                            cooldown[pick]=tick()+120
                            say(pick.." gagal: "..(ok and "need belum hilang" or tostring(result)))
                        end
                    else
                        statusL.Text=name and "MENUNGGU NEED" or "MENUNGGU PET"
                        if name and list then
                            idle=idle+1
                            if idle>=2 then
                                local ok,e=pcall(leaveHome,id)
                                if session~=id then return end
                                if not ok and tostring(e)~="STOP" then say("Keluar rumah gagal: "..tostring(e)) end
                            end
                        end
                        if Farm.idle then
                            local ok,e=pcall(Farm.idle,id)
                            if session~=id then return end
                            if not ok and tostring(e)~="STOP" then say("Farm: "..tostring(e)) end
                        end
                        if eventOn then
                            local ok,e=pcall(collect,id)
                            if session~=id then return end
                            if not ok and tostring(e)~="STOP" then say("Event gagal: "..tostring(e)) end
                        end
                    end
                end
                task.wait(3)
            end
        end)
    end)

    text("Berdiri di tempat camping/playground/pantai, lalu tekan SAVE yang sesuai.",
        146,30,10,C.dim)
    for i,name in ipairs({"Camping","Playground","Pool Party","Beach Party","Cat Cafe"}) do
        button("SAVE "..name:upper(),14+(i-1)*105,180,102,function()
            local ok,e=pcall(function()
                local _,_,hrp=body()
                local area,origin=currentArea()
                if not area then error("Area tidak terbaca",0) end
                local d=hrp.Position-origin
                Config.care_spots[name]={area=area,off={d.X,d.Y,d.Z}}
                scfg()
            end)
            say(ok and ("Titik "..name.." disimpan di "..tostring(currentArea())) or tostring(e))
        end)
    end

    -- PET PEN: claim semua, ganti pet full grown dengan yang belum
    local penOn=false
    local penB,penL
    local RANK={legendary=5,ultra_rare=4,rare=3,uncommon=2,common=1}

    local function penPets()
        local d=me()
        local m=d and d.idle_progression_manager
        local a=type(m)=="table" and m.active_pets
        if type(a)~="table" then return nil end
        local out,count={},0
        for k,v in pairs(a) do
            local uid=type(k)=="string" and k or type(v)=="table" and (v.pet_unique or v.unique)
            if type(uid)=="string" then out[uid]=true count=count+1 end
        end
        return out,count
    end

    local function ownedPets()
        local d=me()
        local p=d and type(d.inventory)=="table" and d.inventory.pets
        return type(p)=="table" and p or nil
    end

    local function ageOf(item)
        local p=type(item.properties)=="table" and item.properties or {}
        return tonumber(p.age),p.mega_neon
    end

    local function equippedSet()
        local set={}
        local d=me()
        for _,w in pairs(d and type(d.pet_char_wrappers)=="table" and d.pet_char_wrappers or {}) do
            if type(w)=="table" and w.pet_unique then set[w.pet_unique]=true end
        end
        return set
    end

    -- Urutan: belum pernah masuk pen dulu, lalu rarity tertinggi
    local function nextPet(pen,owned)
        local busy=equippedSet()
        local best,bestScore
        for uid,item in pairs(owned) do
            if type(item)=="table" and not pen[uid] and not busy[uid] then
                local age,mega=ageOf(item)
                local def=itemDef("pets","pets",item.id) or {}
                if age and age<6 and not mega and not def.is_egg and penAllowed(item) then
                    local score=(Config.pen_history[uid] and 0 or 100)
                        +(RANK[tostring(def.rarity):lower()] or 0)
                    if not bestScore or score>bestScore then best,bestScore=uid,score end
                end
            end
        end
        return best
    end

    local function waitPen(uid,wanted)
        for i=1,10 do
            task.wait(0.5)
            local pen=penPets()
            if pen and (pen[uid]==true)==wanted then return true end
        end
        return false
    end

    local PEN_SLOTS=4
    -- pet apa saja (bukan telur) kalau tidak ada yang belum full grown
    local function anyPet(pen,owned)
        local busy=equippedSet()
        local best,bestScore
        for uid,item in pairs(owned) do
            if type(uid)=="string" and type(item)=="table" and not pen[uid] and not busy[uid] then
                local def=itemDef("pets","pets",item.id) or {}
                if not def.is_egg and penAllowed(item) then
                    local score=(Config.pen_history[uid] and 0 or 100)
                        +(RANK[tostring(def.rarity):lower()] or 0)
                    if not bestScore or score>bestScore then best,bestScore=uid,score end
                end
            end
        end
        return best
    end

    local lockedAt,lockedUntil
    local function fillPen()
        for i=1,PEN_SLOTS do
            local pen,count=penPets()
            local owned=ownedPets()
            if not pen or not owned or count>=PEN_SLOTS then return end
            if count==lockedAt and tick()<lockedUntil then return end
            local new=Farm.penEgg and Farm.penEgg(pen,owned) or nextPet(pen,owned) or anyPet(pen,owned)
            if not new then return end
            fire("IdleProgressionAPI/AddPet",new)
            if not waitPen(new,true) then
                lockedAt,lockedUntil=count,tick()+1800
                say("Pet Pen: "..count.." slot terpakai, slot lain terkunci")
                return
            end
            Config.pen_history[new]=true
            say("Pet Pen: slot kosong diisi")
            scfg()
        end
    end
    -- cek pertama saat script dijalankan
    task.spawn(function()
        task.wait(8)
        if gui.Parent and not petWork and not atRunning and gts()==nil then
            local ok,e=pcall(fillPen)
            if not ok then say("Pet Pen error: "..tostring(e)) end
        end
    end)

    local function penCycle()
        fire("IdleProgressionAPI/CommitAllProgression")
        task.wait(2)
        if Farm.penClean then Farm.penClean() end
        -- 4 pet full grown sejenis (termasuk yang di pen) di-fuse dulu
        if Farm.fuseFirst then
            local ok,e=pcall(Farm.fuseFirst)
            if not ok then say("Auto fuse: "..tostring(e)) end
        end
        local pen=penPets()
        local owned=ownedPets()
        if not pen or not owned then
            penL.Text="Pet Pen: data tidak terbaca"
            return
        end
        for uid in pairs(pen) do Config.pen_history[uid]=true end
        local swapped,full=0,0
        for uid in pairs(pen) do
            if not penOn then break end
            local item=owned[uid]
            local age=item and ageOf(item)
            if age and age>=6 then
                local new=nextPet(penPets() or pen,owned)
                if not new then
                    full=full+1
                else
                    fire("IdleProgressionAPI/RemovePet",uid)
                    if not waitPen(uid,false) then say("Pet Pen: gagal keluarkan pet") break end
                    fire("IdleProgressionAPI/AddPet",new)
                    if not waitPen(new,true) then say("Pet Pen: gagal masukkan pet baru") break end
                    Config.pen_history[new]=true
                    swapped=swapped+1
                    say("Pet Pen: pet full grown diganti")
                end
            end
        end
        if penOn then fillPen() end
        scfg()
        local _,count=penPets()
        penL.Text="Pet Pen: "..tostring(count or 0).." pet | diganti "..swapped
            ..(full>0 and (" | "..full.." full grown tetap (tidak ada pengganti)") or "")
    end

    penB=button("PET PEN AUTO: OFF",14,466,522,function()
        penOn=not penOn
        penB.Text="PET PEN AUTO: "..(penOn and "ON" or "OFF")
        if not penOn then return end
        task.spawn(function()
            local me_=penB
            while penOn and gui.Parent do
                if not petWork and not atRunning and gts()==nil then
                    local ok,e=pcall(penCycle)
                    if not ok then say("Pet Pen error: "..tostring(e)) end
                end
                for i=1,60 do
                    if not penOn or not gui.Parent then return end
                    task.wait(1)
                end
            end
        end)
    end)
    penL=text("Pet Pen: mati",504,32,10,C.dim)

    -- AUTO PICK PET: pet terakhir dipakai, lalu yang belum full grown
    local lastEquip=-1000
    pickPet=function()
        if activePet() then return true end
        if tick()<lastEquip+10 then return false end
        lastEquip=tick()
        local owned=ownedPets()
        if not owned then return false end
        local pen=penPets() or {}
        local best,bestScore
        for uid,item in pairs(owned) do
            if type(uid)=="string" and type(item)=="table" and not pen[uid] then
                local age=ageOf(item)
                local def=itemDef("pets","pets",item.id) or {}
                local score=(uid==Config.last_pet and 1000 or 0)
                    +(not def.is_egg and 100 or 0)
                    +(age and age<6 and 50 or 0)
                    +(RANK[tostring(def.rarity):lower()] or 0)
                if not bestScore or score>bestScore then best,bestScore=uid,score end
            end
        end
        if not best then return false end
        say("Tidak pegang pet, ambil dari tas")
        invoke("ToolAPI/Equip",best,{use_sound_delay=true,equip_as_last=false})
        for i=1,10 do
            task.wait(0.5)
            if activePet() then say("Pet diambil: "..tostring(petName())) return true end
        end
        say("Pet belum keluar, dicoba lagi")
        return false
    end
    task.spawn(function()
        task.wait(5) -- tunggu data game siap
        if gui.Parent and not petWork and not atRunning and gts()==nil then pcall(pickPet) end
    end)

    -- MISTLETOE MIMICS: terima ajakan, cari hider, tutup layar hasil
    local mimicsOn=false
    local mimicsB
    local queueUntil=0
    local noQueueUntil=0 -- setelah ronde, antrean berikutnya diabaikan
    local round -- data ronde yang sedang jalan

    local function findText(word)
        local pg2=LP:FindFirstChild("PlayerGui")
        if not pg2 then return nil end
        for _,o in ipairs(pg2:GetDescendants()) do
            if (o:IsA("TextLabel") or o:IsA("TextButton")) and L10N.is(o.Text,word)
                and shownOnScreen(o,pg2) then
                local ours=false
                pcall(function() ours=o:IsDescendantOf(gui) end)
                if not ours then return o end
            end
        end
    end

    -- rekam semua tulisan yang tampil, supaya kata bahasa lain bisa ditambahkan
    function L10N.record()
        if tick()<L10N.next then return end
        L10N.next=tick()+3
        local pg2=LP:FindFirstChild("PlayerGui")
        if not pg2 then return end
        local added=false
        for _,o in ipairs(pg2:GetDescendants()) do
            pcall(function()
                if #L10N.out>=600 then return end
                if not (o:IsA("TextLabel") or o:IsA("TextButton")) then return end
                local t=tostring(o.Text)
                if t=="" or #t>160 or not t:find("%D") or L10N.seen[t] or not shownOnScreen(o,pg2) then return end
                if o:IsDescendantOf(gui) then return end
                local names,node={},o
                while node and node~=pg2 do
                    if tostring(node.Name):lower():find("chat",1,true) then return end
                    table.insert(names,1,tostring(node.Name))
                    node=node.Parent
                end
                L10N.seen[t]=true
                local line=table.concat(names,".").." | "..t:gsub("\n"," ")
                local okC,c=pcall(function() return o.ContentText end)
                if okC and type(c)=="string" and c~="" and c~=t then line=line.." | tampil: "..c:gsub("\n"," ") end
                L10N.out[#L10N.out+1]=line
                added=true
            end)
        end
        if added then pcall(function() writefile("exaud_teks.txt",table.concat(L10N.out,"\n")) end) end
    end

    function L10N.send()
        if Farm.sendFile and #L10N.out>L10N.sent then
            L10N.sent=#L10N.out
            pcall(Farm.sendFile,"exaud_teks.txt",table.concat(L10N.out,"\n"))
        end
    end

    local function getVim()
        local ok,v=pcall(function() return game:GetService("VirtualInputManager") end)
        return ok and v or nil
    end

    local function posOf(o)
        local ok,p=pcall(function()
            if o:IsA("BasePart") then return o.Position end
            return o:GetPivot().Position
        end)
        return ok and p or nil
    end

    local function propName(n)
        n=n:lower()
        return n:find("mimic",1,true) or n:find("prop",1,true) or n:find("disguise",1,true)
    end

    local function otherPlayers()
        local out={}
        pcall(function()
            for _,p in ipairs(game:GetService("Players"):GetPlayers()) do
                if p.Name~=LP.Name and p.Character then out[#out+1]=p.Character end
            end
        end)
        return out
    end

    -- Hider = pemain yang badannya disembunyikan atau memakai prop
    local function disguised(ch)
        local head=ch:FindFirstChild("Head")
        if head and (head.Transparency or 0)>=0.9 then return true end
        for _,c in ipairs(ch:GetChildren()) do
            if propName(c.Name) then return true end
        end
        return false
    end

    local function ownHidden()
        local ch=LP.Character
        if not ch then return false end
        local head=ch:FindFirstChild("Head")
        local torso=ch:FindFirstChild("UpperTorso") or ch:FindFirstChild("Torso")
        if not head and not torso then return true end
        local function gone(p) return not p or (p.Transparency or 0)>=0.9 end
        return gone(head) and gone(torso)
    end
    local function modelSet()
        local set={}
        for _,o in ipairs(workspace:GetDescendants()) do
            if o:IsA("Model") then set[o]=true end
        end
        return set
    end

    local function hiders()
        local _,_,hrp=body()
        local out,seen={},{}
        local function add(o)
            local p=posOf(o)
            if p and not seen[o] and tick()>=(round.skip[o] or 0) then
                local d=(p-hrp.Position).Magnitude
                if d<400 then seen[o]=true out[#out+1]={o=o,pos=p,d=d} end
            end
        end
        for _,ch in ipairs(otherPlayers()) do
            if disguised(ch) then add(ch) end
        end
        if round.before then
            for _,o in ipairs(workspace:GetDescendants()) do
                if o:IsA("Model") and not round.before[o] and propName(o.Name) then add(o) end
            end
        end
        table.sort(out,function(a,b) return a.d<b.d end)
        return out
    end

    -- Catatan struktur ronde, untuk perbaikan kalau tebakan di atas salah
    local function mimicsScan()
        local out={"== peran: seeker="..tostring(round.seeker).." hider="..tostring(round.hider)
            .." barang="..tostring(round.props and #round.props).." dicek="..tostring(round.checked),
            "== tombol"}
        for i,o in ipairs(visibleButtons()) do
            if i>60 then break end
            local ok,at=pcall(function()
                local c=o.AbsolutePosition+o.AbsoluteSize/2
                local v=workspace.CurrentCamera.ViewportSize
                return string.format(" @ %.3f,%.3f",c.X/v.X,c.Y/v.Y)
            end)
            out[#out+1]=guiPath(o)..(ok and at or "")
        end
        out[#out+1]="== saya"
        pcall(function()
            for _,c in ipairs(LP.Character:GetChildren()) do
                out[#out+1]=c.Name.." t="..tostring(c:IsA("BasePart") and c.Transparency)
            end
        end)
        out[#out+1]="== pemain"
        for _,ch in ipairs(otherPlayers()) do
            local names={}
            for _,c in ipairs(ch:GetChildren()) do names[#names+1]=c.Name end
            local head=ch:FindFirstChild("Head")
            out[#out+1]=ch.Name.." head="..tostring(head and head.Transparency).." : "..table.concat(names,",")
        end
        out[#out+1]="== model baru"
        local n=0
        for _,o in ipairs(workspace:GetDescendants()) do
            if o:IsA("Model") and round.before and not round.before[o] then
                out[#out+1]=o:GetFullName()
                n=n+1
                if n>=80 then break end
            end
        end
        pcall(function() writefile("exaud_mimics_scan.txt",table.concat(out,"\n")) end)
    end

    local function searchButton()
        for _,o in ipairs(visibleButtons()) do
            local p=guiPath(o):lower()
            if not p:find("exit",1,true) and (p:find("search",1,true) or p:find("seek",1,true)
                or p:find("magnif",1,true) or p:find("inspect",1,true)) then
                return o
            end
        end
    end

    local function magnifier()
        local named_=searchButton()
        if named_ then return named_ end
        local ok,size=pcall(function() return workspace.CurrentCamera.ViewportSize end)
        if not ok then return nil end
        for _,o in ipairs(visibleButtons()) do
            local found=false
            pcall(function()
                local c=o.AbsolutePosition+o.AbsoluteSize/2
                local inset=game:GetService("GuiService"):GetGuiInset()
                found=math.abs(c.X/size.X-0.948)<0.05 and (math.abs((c.Y+inset.Y)/size.Y-0.625)<0.07
                    or math.abs(c.Y/size.Y-0.625)<0.07)
            end)
            if found then return o end
        end
    end

    local function pressMagnifier(vim)
        local b=magnifier()
        if vim then
            local ok=pcall(function()
                if b then
                    local p=b.AbsolutePosition+b.AbsoluteSize/2
                    local inset=game:GetService("GuiService"):GetGuiInset()
                    tap(vim,p.X,p.Y+inset.Y)
                else
                    local size=workspace.CurrentCamera.ViewportSize
                    tap(vim,size.X*0.948,size.Y*0.625)
                end
            end)
            if ok then return end
        end
        if b then pressButton(vim,b) end
    end

    -- Semua barang seukuran perabot di sekitar
    local function propList()
        local chars=otherPlayers()
        if LP.Character then chars[#chars+1]=LP.Character end
        local own=activePet()
        if own then chars[#chars+1]=own end
        local _,_,hrp=body()
        local out,taken={},{}
        for _,o in ipairs(workspace:GetDescendants()) do
            if o:IsA("Model") and not (o.Parent and taken[o.Parent]) then
                local skipIt=false
                for _,c in ipairs(chars) do
                    if o==c then skipIt=true break end
                    local ok,inside=pcall(function() return o:IsDescendantOf(c) end)
                    if ok and inside then skipIt=true break end
                end
                local ok,size=pcall(function() return o:GetExtentsSize() end)
                if ok and size then
                    local big=math.max(size.X,size.Y,size.Z)
                    if big>14 or big<0.8 then skipIt=true end
                end
                local p=not skipIt and posOf(o)
                if p then
                    local d=(p-hrp.Position).Magnitude
                    if d<200 and math.abs(p.Y-hrp.Position.Y)<30 then
                        taken[o]=true
                        out[#out+1]={o=o,pos=p}
                    end
                elseif taken[o.Parent] then
                    taken[o]=true
                end
            elseif o:IsA("Model") then
                taken[o]=true
            end
        end
        return out
    end

    -- HIDER: pilih tempat paling aman = jauh dari pemain, di antara banyak barang, terlindung dinding
    local function safeSpot()
        local ch,_,hrp=body()
        local props=propList()
        local others={}
        for _,c in ipairs(otherPlayers()) do
            local p=posOf(c)
            if p then others[#others+1]=p end
        end
        local params
        pcall(function()
            params=RaycastParams.new()
            params.FilterType=Enum.RaycastFilterType.Exclude
            local skip={ch}
            for _,c in ipairs(otherPlayers()) do skip[#skip+1]=c end
            params.FilterDescendantsInstances=skip
        end)
        local function ray(from,dir)
            local ok,hit=pcall(function() return workspace:Raycast(from,dir,params) end)
            return ok and hit or nil, ok
        end
        local sides={Vector3.new(1,0,0),Vector3.new(-1,0,0),Vector3.new(0,0,1),Vector3.new(0,0,-1)}
        local best,bestScore
        for _,it in ipairs(props) do
            local crowd=0
            for _,o in ipairs(props) do
                if o~=it and (o.pos-it.pos).Magnitude<12 then crowd=crowd+1 end
            end
            for _,side in ipairs(sides) do
                local spot=it.pos+side*3
                spot=Vector3.new(spot.X,hrp.Position.Y,spot.Z)
                local floor,canRay=ray(spot+Vector3.new(0,3,0),Vector3.new(0,-14,0))
                if floor then spot=Vector3.new(spot.X,floor.Position.Y+3,spot.Z) end
                -- tanpa lantai di bawah = di luar peta, jangan dipakai
                if floor or not canRay then
                    local near=80
                    for _,p in ipairs(others) do near=math.min(near,(p-spot).Magnitude) end
                    local cover=0
                    for _,d in ipairs(sides) do
                        if ray(spot,d*7) then cover=cover+1 end
                    end
                    local score=near+math.min(crowd,8)*6+cover*8
                    if not bestScore or score>bestScore then best,bestScore=spot,score end
                end
            end
        end
        return best
    end

    local function hideSafe()
        if round.hid or tick()<(round.hideAt or 0) then return end
        -- saat pencari masih menghafal peta, jangan pindah dulu supaya tidak ikut terhafal
        if findText("memorize") then return end
        if not round.hideReady then
            round.hideReady=true
            round.hideAt=tick()+2 -- tunggu wujud boneka terpasang
            return
        end
        local ch,hum,hrp=body()
        round.hideSpot=round.hideSpot or safeSpot()
        local spot=round.hideSpot
        if not spot then
            round.hideAt=tick()+3
            return
        end
        hum.Sit=false
        ch:PivotTo(CFrame.new(spot))
        hrp.AssemblyLinearVelocity=Vector3.new(0,0,0)
        task.wait(1.5)
        round.hideTries=(round.hideTries or 0)+1
        local d=hrp.Position-spot
        if Vector3.new(d.X,0,d.Z).Magnitude<6 then
            round.hid=true
            say("Mimics: sembunyi di tempat aman, diam")
        elseif round.hideTries>=3 then
            round.hid=true
            say("Mimics: tidak bisa pindah, diam di tempat")
        else
            round.hideAt=tick()+4
        end
    end

    local function spotKey(p)
        return math.floor(p.X/4)..":"..math.floor(p.Y/4)..":"..math.floor(p.Z/4)
    end

    -- Tersangka (pemain tersamar / barang baru) dulu, lalu barang terdekat
    local function nextTarget()
        local _,_,hrp=body()
        for _,h in ipairs(hiders()) do
            if not round.done[spotKey(h.pos)] then return h end
        end
        if not round.props or tick()>=round.nextProps then
            round.props,round.nextProps=propList(),tick()+20
        end
        local best,bestScore
        for _,it in ipairs(round.props) do
            if it.o.Parent and not round.done[spotKey(it.pos)] then
                local score=(it.pos-hrp.Position).Magnitude
                if round.before and not round.before[it.o] then score=score-1000 end
                if not bestScore or score<bestScore then best,bestScore=it,score end
            end
        end
        if not best and #round.props>0 then round.done={} end -- ulang dari awal
        return best
    end

    local function flat(a,b)
        local x,z=a.X-b.X,a.Z-b.Z
        return math.sqrt(x*x+z*z)
    end

    -- Jalan kaki biasa, tanpa teleport
    local function walkNear(goal)
        local _,hum,hrp=body()
        hum.Sit=false
        local points={}
        pcall(function()
            local path=PFS:CreatePath({AgentRadius=2,AgentHeight=5,AgentCanJump=true})
            path:ComputeAsync(hrp.Position,goal)
            if path.Status==Enum.PathStatus.Success then points=path:GetWaypoints() end
        end)
        if #points==0 then points={{Position=goal}} end
        local started=tick()
        for _,wp in ipairs(points) do
            if flat(hrp.Position,goal)<=6 then break end
            if not findText("exit minigame") or tick()-started>12 then break end
            if wp.Action and Enum.PathWaypointAction and wp.Action==Enum.PathWaypointAction.Jump then
                hum.Jump=true
            end
            hum:MoveTo(wp.Position)
            local t=tick()
            while flat(hrp.Position,wp.Position)>4 and flat(hrp.Position,goal)>6 do
                if tick()-t>3 then hum.Jump=true break end
                task.wait(0.15)
            end
        end
        hum:MoveTo(hrp.Position)
        return flat(hrp.Position,goal)<=10
    end

    local function check(target,vim)
        round.done[spotKey(target.pos)]=true
        round.skip[target.o]=tick()+60
        if not walkNear(target.pos) then return end -- tidak terjangkau, lewati
        pcall(function()
            local _,_,hrp=body()
            hrp.CFrame=CFrame.lookAt(hrp.Position,Vector3.new(target.pos.X,hrp.Position.Y,target.pos.Z))
        end)
        task.wait(0.3)
        pressMagnifier(vim)
        round.checked=round.checked+1
        task.wait(1)
    end

    -- HOLIDAY PIX: arahkan kamera ke pet, atur zoom, tekan shutter
    local function petSubjects(camPos)
        if not round.subjects or tick()>=round.nextFind then
            local own={}
            local mine=activePet()
            if mine then own[mine]=true end
            if LP.Character then own[LP.Character]=true end
            for _,ch in ipairs(otherPlayers()) do own[ch]=true end
            local found,seen={},{}
            for _,o in ipairs(workspace:GetDescendants()) do
                if o:IsA("AnimationController") or o:IsA("Humanoid") then
                    local m=o.Parent
                    if m and not own[m] and not seen[m] and m:IsA("Model")
                        and not m.Name:lower():find("frostclaw",1,true) then
                        seen[m]=true
                        found[#found+1]=m
                    end
                end
            end
            round.subjects,round.nextFind=found,tick()+4
        end
        -- jenis yang belum difoto dulu, lalu yang terdekat
        local best,bestScore,bestPos,bestDist
        for _,m in ipairs(round.subjects) do
            local p=m.Parent and posOf(m)
            if p and tick()>=(round.skip[m] or 0) then
                local d=(p-camPos).Magnitude
                if d>4 and d<300 and (round.species[m.Name] or 0)<3 then
                    local score=(round.species[m.Name] or 0)*1000+d
                    if not bestScore or score<bestScore then
                        best,bestScore,bestPos,bestDist=m,score,p,d
                    end
                end
            end
        end
        return best,bestPos,bestDist
    end

    local function shutterButton()
        local best,bestSize
        for _,o in ipairs(visibleButtons()) do
            local p=guiPath(o):lower()
            if (p:find("shutter",1,true) or p:find("capture",1,true) or p:find("snap",1,true)
                or p:find("camera",1,true) or p:find("photo",1,true))
                and not (p:find("follow",1,true) or p:find("sleigh",1,true)
                or p:find("album",1,true) or p:find("swap",1,true)
                or p:find("flip",1,true) or p:find("exit",1,true)) then
                local ok,size=pcall(function() return o.AbsoluteSize.X end)
                size=ok and size or 0
                if not bestSize or size>bestSize then best,bestSize=o,size end
            end
        end
        return best
    end

    local function shutter(vim)
        local btn=shutterButton()
        if vim then -- sentuhan asli lebih aman untuk tombol kamera
            if btn then
                local ok=pcall(function()
                    local p=btn.AbsolutePosition+btn.AbsoluteSize/2
                    local inset=game:GetService("GuiService"):GetGuiInset()
                    tap(vim,p.X,p.Y+inset.Y)
                end)
                if ok then return end
            else
                local size=workspace.CurrentCamera.ViewportSize
                tap(vim,size.X*0.112,size.Y*0.77)
                return
            end
        end
        if btn then pressButton(vim,btn) end
    end

    local function pixScan()
        local out={"== tombol"}
        for i,o in ipairs(visibleButtons()) do
            if i>60 then break end
            out[#out+1]=guiPath(o)
        end
        out[#out+1]="== subjek"
        for i,m in ipairs(round.subjects or {}) do
            if i>80 then break end
            out[#out+1]=m:GetFullName()
        end
        pcall(function() writefile("exaud_pix_scan.txt",table.concat(out,"\n")) end)
    end

    local function pixStep(vim)
        local skip=findButton("Skip tutorial")
        if skip then pressButton(vim,skip) say("Pix: tutorial dilewati") return end
        if findText("we're back") then return end -- ronde habis, tunggu keluar
        local cam=workspace.CurrentCamera
        local m,pos,dist=petSubjects(cam.CFrame.Position)
        if not round.scanned and tick()>=round.started+8 then
            round.scanned=true
            pcall(pixScan)
            say("Pix: "..#(round.subjects or {}).." subjek terdeteksi")
        end
        if not m then return end
        -- tahan kamera ke arah pet (setelah script kamera game jalan)
        local rs=game:GetService("RunService")
        local function aim()
            local p=posOf(m) or pos
            cam.CFrame=CFrame.lookAt(cam.CFrame.Position,p)
        end
        pcall(function()
            rs:BindToRenderStep("ExaudAim",Enum.RenderPriority.Camera.Value+1,aim)
        end)
        local ok,e=pcall(function()
            aim()
            local zoom=dist<20 and "1" or dist<45 and "3" or dist<90 and "6" or "12"
            local z=findButton(zoom.."x") or findButton(zoom.."\195\151") -- tanda kali
            if z then pressButton(vim,z) end
            task.wait(0.5)
            shutter(vim)
            task.wait(0.3)
        end)
        pcall(function() rs:UnbindFromRenderStep("ExaudAim") end)
        if not ok then error(e,0) end
        round.species[m.Name]=(round.species[m.Name] or 0)+1
        round.skip[m]=tick()+15
        round.checked=round.checked+1
        if round.checked%10==1 then say("Pix: "..round.checked.." foto diambil") end
    end

    -- FROSTING FRENZY: angkat perabot dari palet, taruh di bayangan transparannya
    local function frenzyScore()
        local pg2=LP:FindFirstChild("PlayerGui")
        if not pg2 then return nil end
        for _,o in ipairs(pg2:GetDescendants()) do
            if o:IsA("TextLabel") then
                local a=tostring(o.Text):match("^%s*(%d+)%s*/%s*%d+%s*$")
                if a and shownOnScreen(o,pg2) then return tonumber(a) end
            end
        end
    end

    -- ciri bentuk (mesh/nama part) untuk mencocokkan barang dengan bayangannya
    local function shape(m)
        local keys,n,visible,ghost={},0,0,0
        for _,p in ipairs(m:GetDescendants()) do
            if p:IsA("BasePart") then
                local ok,key=pcall(function()
                    local id=p:IsA("MeshPart") and p.MeshId or ""
                    if id=="" then id=p.Name end
                    return id.."|"..math.floor(math.max(p.Size.X,p.Size.Y,p.Size.Z)*2+0.5)
                end)
                if ok then keys[key]=(keys[key] or 0)+1 n=n+1 end
                local t=p.Transparency or 0
                if t<0.98 then
                    visible=visible+1
                    if t>=0.2 then ghost=ghost+1 end
                end
                if n>=60 then break end
            end
        end
        return {keys=keys,n=n,ghost=visible>0 and ghost/visible>=0.8,solid=visible>0 and ghost/visible<0.5}
    end

    local function similar(a,b)
        if a.n==0 or b.n==0 then return 0 end
        local same=0
        for k,v in pairs(a.keys) do same=same+math.min(v,b.keys[k] or 0) end
        return same/math.max(a.n,b.n)
    end

    -- Susunan asli (dari rekaman): Interiors.FurnitureFrenzyInterior::<id>
    --   barang di gudang = model langsung di bawah interior
    --   bayangan tujuan  = RoomN.Furniture.<id> dengan LocalTransparencyModifier 0.7
    local function frenzyRoot()
        local all=workspace:FindFirstChild("Interiors")
        for _,o in ipairs(all and all:GetChildren() or {}) do
            if o.Name:find("FurnitureFrenzyInterior",1,true) then return o end
        end
    end

    -- ghost = sebagian besar bagian yang terlihat sedang dipudarkan game
    local function faded(m)
        local seen,soft=0,0
        for _,p in ipairs(m:GetDescendants()) do
            if p:IsA("BasePart") and (p.Transparency or 0)<0.98 then
                seen=seen+1
                if (p.LocalTransparencyModifier or 0)>0.5 then soft=soft+1 end
            end
        end
        return seen>0 and soft/seen>=0.6
    end

    local function looks(m)
        local n=0
        for _,p in ipairs(m:GetDescendants()) do
            if p:IsA("BasePart") then n=n+(p.Transparency or 0)+(p.LocalTransparencyModifier or 0) end
        end
        return n
    end

    local NOT_ITEM={Visual=true,Interactions=true,Depot=true,Doors=true,Plots=true,SpecialParts=true}

    local function frenzyScan()
        local root=frenzyRoot()
        local items,ghosts,prompts={},{},{}
        local function entry(o)
            if not o:IsA("Model") then return nil end
            local p,sh=posOf(o),shape(o)
            if p and sh.n>0 then return {o=o,pos=p,shape=sh} end
        end
        if root then
            for _,o in ipairs(root:GetDescendants()) do
                if o:IsA("ProximityPrompt") then prompts[#prompts+1]=o end
            end
            for _,o in ipairs(root:GetChildren()) do
                if o.Name:match("^Room%d+$") then
                    local furniture=o:FindFirstChild("Furniture")
                    for _,f in ipairs(furniture and furniture:GetChildren() or {}) do
                        local m=entry(f)
                        if m and faded(f) then ghosts[#ghosts+1]=m end
                    end
                elseif not NOT_ITEM[o.Name] then
                    local m=entry(o)
                    if m then items[#items+1]=m end
                end
            end
        end
        round.items,round.ghosts,round.prompts=items,ghosts,prompts
        local count=#items.."/"..#ghosts
        if round.count~=count and not round.dumped then
            round.dumped=#items>0 and #ghosts>0
            round.count=count
            say("Frenzy: "..#items.." barang, "..#ghosts.." tempat terdeteksi")
        end
    end

    local WORDS={take={"pick up","angkat","ambil"},put={"place","put ","taruh","letakkan","pasang"}}
    local shownPrompts={}
    pcall(function()
        local PPS=game:GetService("ProximityPromptService")
        PPS.PromptShown:Connect(function(p) shownPrompts[p]=true end)
        PPS.PromptHidden:Connect(function(p) shownPrompts[p]=nil end)
    end)

    -- tombol "Pick Up Furniture" / "Place ..." yang sedang tampil di layar
    local function actionLabel(kind)
        local pg2=LP:FindFirstChild("PlayerGui")
        for _,o in ipairs(pg2 and pg2:GetDescendants() or {}) do
            if (o:IsA("TextLabel") or o:IsA("TextButton")) and type(o.Text)=="string" then
                local t=o.Text:lower()
                for _,w in ipairs(WORDS[kind] or {}) do
                    if #t<40 and t:find(w,1,true)==1 and shownOnScreen(o,pg2) then
                        local ours=false
                        pcall(function() ours=o:IsDescendantOf(gui) end)
                        if not ours then return o end
                    end
                end
            end
        end
    end

    -- tulisan yang menempel di dunia (Billboard) diketuk di posisi layarnya
    local function tapLabel(vim,l)
        local done=pcall(function()
            local board=l:FindFirstAncestorWhichIsA("BillboardGui")
            local target=board.Adornee or board.Parent
            local v,on=workspace.CurrentCamera:WorldToViewportPoint(posOf(target))
            assert(on and vim)
            tap(vim,v.X,v.Y)
        end)
        if not done then pressLabel(vim,l) end
    end

    local function promptNear(pos)
        local best,bestD
        local list={}
        for p in pairs(shownPrompts) do list[#list+1]=p end
        for _,p in ipairs(round.prompts or {}) do list[#list+1]=p end
        for _,p in ipairs(list) do
            local at=p.Parent and posOf(p.Parent)
            if not at and p.Parent then
                local ok,w=pcall(function() return p.Parent.WorldPosition end)
                at=ok and w or nil
            end
            if at and p.Enabled~=false then
                local d=(at-pos).Magnitude
                if d<8 and (not bestD or d<bestD) then best,bestD=p,d end
            end
        end
        return best
    end

    -- tiga cara menekan "E"; cara yang berhasil diingat
    local function interact(vim,pos,done,kind)
        local ways={
            function()
                local p=promptNear(pos)
                if not p then return false end
                if fireproximityprompt then fireproximityprompt(p)
                else
                    p:InputHoldBegin()
                    task.wait((p.HoldDuration or 0)+0.15)
                    p:InputHoldEnd()
                end
                return true
            end,
            function()
                local pg2=LP:FindFirstChild("PlayerGui")
                for _,o in ipairs(pg2 and pg2:GetDescendants() or {}) do
                    if (o:IsA("TextLabel") or o:IsA("TextButton")) and o.Text=="E"
                        and shownOnScreen(o,pg2) then
                        local ours=false
                        pcall(function() ours=o:IsDescendantOf(gui) end)
                        if not ours then tapLabel(vim,o) return true end
                    end
                end
                return false
            end,
            function()
                if not vim then return false end
                vim:SendKeyEvent(true,Enum.KeyCode.E,false,game)
                local p=promptNear(pos)
                task.wait(math.max(0.3,((p and p.HoldDuration) or 0)+0.2))
                vim:SendKeyEvent(false,Enum.KeyCode.E,false,game)
                return true
            end,
            function()
                local l=actionLabel(kind)
                if not l then return false end
                tapLabel(vim,l)
                return true
            end}
        local order={round.way or 1,1,4,2,3}
        local tried={}
        for _,i in ipairs(order) do
            if not tried[i] then
                tried[i]=true
                local ok,did=pcall(ways[i])
                if ok and did then
                    task.wait(0.9)
                    if done() then round.way=i return true end
                end
            end
        end
        return false
    end

    -- REKAM FRENZY: catat nama objek asli (dipakai untuk memperbaiki deteksi)
    local function frenzyRecord(planning)
        local R=round.rec
        if not R then
            R={out={},guis={},next=0}
            round.rec=R
            pcall(function()
                R.conn=LP.Character.DescendantAdded:Connect(function(o)
                    if #R.out<3000 then
                        R.out[#R.out+1]="KARAKTER+ "..o.ClassName.." "..o.Name
                        R.dirty=true
                    end
                end)
            end)
        end
        local function add(line)
            if #R.out<3000 then R.out[#R.out+1]=line R.dirty=true end
        end
        local function at(v)
            return v and (math.floor(v.X)..","..math.floor(v.Y)..","..math.floor(v.Z)) or "-"
        end
        local function full(o)
            local ok,n=pcall(function() return o:GetFullName() end)
            return ok and n or tostring(o and o.Name)
        end
        local _,_,hrp=body()

        local function snapshot(title)
            add("===== "..title.." | saya di "..at(hrp.Position))
            local seen,count={},0
            local list=workspace:GetDescendants()
            -- yang terdekat dulu, supaya tidak habis oleh hiasan jauh
            local near={}
            for i,o in ipairs(list) do
                local ok,d=pcall(function()
                    return o:IsA("BasePart") and (o.Position-hrp.Position).Magnitude or -1
                end)
                near[i]={o=o,d=ok and d or -1}
            end
            table.sort(near,function(a,b) return a.d<b.d end)
            for _,entry in ipairs(near) do
                local o=entry.o
                pcall(function()
                    if o:IsA("ProximityPrompt") then
                        add("PROMPT "..full(o).." | "..tostring(o.ActionText).." | aktif="..tostring(o.Enabled)
                            .." | "..at(o.Parent and posOf(o.Parent)))
                    elseif o:IsA("BasePart") and count<700 then
                        local p=o.Position
                        if (p-hrp.Position).Magnitude>200 then return end
                        -- satu baris per model, supaya daftar tidak kepanjangan
                        local owner=o.Parent and o.Parent:IsA("Model") and o.Parent or o
                        local faded=o.Transparency>=0.2 and o.Transparency<0.98
                        local rec=seen[owner]
                        if not rec then
                            rec={parts=0,faded=0}
                            seen[owner]=rec
                            count=count+1
                            rec.line=owner.ClassName.." "..full(owner).." | part="..o.Name.." "..o.ClassName
                                .." | pos="..at(p).." | t="..string.format("%.2f",o.Transparency)
                                .." lt="..tostring(o.LocalTransparencyModifier)
                        end
                        rec.parts=rec.parts+1
                        if faded then rec.faded=rec.faded+1 end
                    end
                end)
            end
            for _,rec in pairs(seen) do add(rec.line.." | n="..rec.parts.." pudar="..rec.faded) end
        end

        if planning and not R.plan then
            R.plan=true
            snapshot("PLANNING")
        elseif not planning then
            R.playAt=R.playAt or tick()
            if not R.play and tick()>=R.playAt+3 then
                R.play=true
                snapshot("MAIN")
                say("Frenzy: rekaman disimpan, coba angkat dan taruh 1-2 barang manual")
            end
            local score=frenzyScore()
            if score and R.score and score~=R.score then
                add("SKOR "..R.score.." -> "..score.." | saya di "..at(hrp.Position))
            end
            R.score=score or R.score
        end

        -- tombol interaksi (E) dan objek yang ditempelinya
        local pg2=LP:FindFirstChild("PlayerGui")
        for _,o in ipairs(pg2 and pg2:GetDescendants() or {}) do
            pcall(function()
                local label=(o:IsA("TextLabel") or o:IsA("TextButton")) and o.Text=="E"
                if o:IsA("BillboardGui") and o.Enabled and o.Adornee then
                    local key="BILLBOARD "..full(o).." -> "..full(o.Adornee).." @"..at(posOf(o.Adornee))
                    if not R.guis[key] then R.guis[key]=true add(key) end
                end
                if not label then return end
                local board=label and o:FindFirstAncestorWhichIsA("BillboardGui") or o
                local target=board and board:IsA("BillboardGui") and board.Adornee
                if label and shownOnScreen(o,pg2) then
                    local key="E "..full(o).." -> "..(target and (full(target).." @"..at(posOf(target))) or "-")
                    if not R.guis[key] then
                        R.guis[key]=true
                        add(key.." | saya di "..at(hrp.Position))
                    end
                end
            end)
        end

        if R.dirty and tick()>=R.next then
            R.next,R.dirty=tick()+3,false
            pcall(function() writefile("exaud_frenzy_rekam.txt",table.concat(R.out,"\n")) end)
        end
    end

    local function frenzyStep(vim)
        local planning=findText("planning phase")~=nil
        local ok,e=pcall(frenzyRecord,planning)
        if not ok and not round.recFailed then
            round.recFailed=true
            say("Frenzy rekam gagal: "..tostring(e))
        end
        if planning then return end
        if not round.items or tick()>=(round.nextScan or 0) then
            frenzyScan()
            round.nextScan=tick()+6
        end
        local ch,hum,hrp=body()
        -- pindah langsung: ruangan dibatasi dinding dan waktunya pendek
        local function jump(pos)
            hum.Sit=false
            ch:PivotTo(CFrame.new(pos+Vector3.new(0,3,2)))
            hrp.AssemblyLinearVelocity=Vector3.new(0,0,0)
            task.wait(0.6)
        end
        local function note(text)
            local R=round.rec
            if not R or #R.out>=3000 then return end
            local seen={}
            local pg2=LP:FindFirstChild("PlayerGui")
            for _,o in ipairs(pg2 and pg2:GetDescendants() or {}) do
                if (o:IsA("TextLabel") or o:IsA("TextButton")) and o.Text=="E" and shownOnScreen(o,pg2) then
                    local ok,n=pcall(function() return o:GetFullName() end)
                    seen[#seen+1]=ok and n or o.Name
                end
            end
            R.out[#R.out+1]="COBA "..text.." | tombol E: "..(#seen>0 and table.concat(seen,"; ") or "tidak ada")
            R.dirty=true
        end
        local function carried()
            local ok,n=pcall(function() return #ch:GetDescendants() end)
            return ok and n or 0
        end
        local held=round.held
        -- masih membawa barang? nil = tidak bisa dibaca
        local function carrying()
            if held.sigChar then return carried()>held.base end
            if held.sigObj then
                local p=held.o.Parent and posOf(held.o)
                return p~=nil and (p-hrp.Position).Magnitude<10
            end
            return nil
        end
        if not held then
            -- hanya angkat barang yang punya bayangan berbentuk sama
            local best,bestD
            for _,m in ipairs(round.items) do
                if m.o.Parent and tick()>=(round.skip[m.o] or 0) then
                    local wanted=false
                    for _,g in ipairs(round.ghosts) do
                        if g.o.Parent and similar(m.shape,g.shape)>=0.6 then wanted=true break end
                    end
                    local d=(m.pos-hrp.Position).Magnitude
                    if wanted and (not bestD or d<bestD) then best,bestD=m,d end
                end
            end
            if not best then round.nextScan=math.min(round.nextScan or 0,tick()+1) return end
            jump(best.pos)
            local before=looks(best.o)
            local parts=carried()
            local got=interact(vim,best.pos,function()
                if carried()>parts then return true end
                local p=best.o.Parent and posOf(best.o)
                return not p or (p-best.pos).Magnitude>1.5 or math.abs(looks(best.o)-before)>0.5
            end,"take")
            note("AMBIL "..best.o.Name.." -> "..(got and "BERHASIL" or "GAGAL"))
            if got then
                round.held={name=best.o.Name,shape=best.shape,tried={},fails=0,o=best.o,base=parts}
                round.nextScan=0
                say("Frenzy: angkat "..best.o.Name)
            else
                -- kadang sudah terangkat tapi tidak terbaca: tetap coba antar satu kali
                round.held={name=best.o.Name,shape=best.shape,tried={},fails=2,o=best.o,base=parts}
                round.skip[best.o]=tick()+20
            end
            return
        end
        local best,bestScore
        for _,m in ipairs(round.ghosts) do
            local match=similar(held.shape,m.shape)
            if m.o.Parent and match>=0.6 and not held.tried[m.o] and faded(m.o) then
                local score=(m.pos-hrp.Position).Magnitude-match*1000
                if not bestScore or score<bestScore then best,bestScore=m,score end
            end
        end
        if not best then
            held.tried={}
            held.fails=held.fails+1
            -- selama masih terbaca dibawa, jangan pindah ke barang lain
            if held.fails>=3 and carrying()~=true then round.held=nil end
            round.nextScan=0
            return
        end
        held.tried[best.o]=true
        -- teleport SEKALI ke bayangannya, lalu diam di situ sambil menekan E
        local function aim()
            pcall(function()
                workspace.CurrentCamera.CFrame=CFrame.lookAt(best.pos+Vector3.new(0,9,7),best.pos)
            end)
        end
        jump(best.pos)
        aim()
        -- kenali sekali bagaimana barang yang dibawa terbaca (skor tidak dipakai: itu skor tim)
        if held.sigChar==nil and held.o then
            held.sigChar=carried()>held.base
            local p=held.o.Parent and posOf(held.o)
            held.sigObj=p~=nil and (p-hrp.Position).Magnitude<10
        end
        local function done()
            local c=carrying()
            if c~=nil then return not c end
            return not best.o.Parent or not faded(best.o)
        end
        local function ready()
            return actionLabel("put") or promptNear(best.pos) or promptNear(hrp.Position)
        end
        local function waitPrompt()
            for _=1,4 do
                if ready() then return true end
                task.wait(0.3)
            end
            return false
        end
        if not waitPrompt() then
            -- tombol belum muncul sama sekali: geser satu kali saja
            jump(best.pos+Vector3.new(0,-2,-4))
            aim()
            waitPrompt()
        end
        local at=ready() and promptNear(best.pos) and best.pos or hrp.Position
        local placed=done() or interact(vim,at,done,"put") or interact(vim,at,done,"put")
        if not placed and carrying()==true and not faded(best.o) then
            -- bayangan sudah penuh tapi masih terbaca dibawa: kalau berulang, tanda bacanya salah
            held.odd=(held.odd or 0)+1
            if held.odd>=2 then held.sigChar,held.sigObj=false,false end
        end
        note("TARUH "..held.name.." -> "..(placed and "BERHASIL" or "GAGAL"))
        if placed then
            round.held=nil
            round.checked=round.checked+1
            say("Frenzy: "..round.checked.." perabot ditaruh")
        end
    end

    local function endRecord()
        local R=round and round.rec
        if not R then return end
        pcall(function() R.conn:Disconnect() end)
        local text_=table.concat(R.out,"\n")
        pcall(function() writefile("exaud_frenzy_rekam.txt",text_) end)
        if not R.sent and Farm.sendFile then
            R.sent=true
            pcall(Farm.sendFile,"exaud_frenzy_rekam.txt",text_)
        end
    end

    local function reportRound(r)
        if not r or r.reported or not Farm.minigame then return end
        r.reported=true
        local seconds=math.floor(tick()-r.started)
        task.spawn(function()
            task.wait(5) -- tunggu hadiah masuk
            local lines={}
            local title="Mistletoe Mimics selesai"
            if r.pix then
                title="Holiday Pix selesai"
                lines[#lines+1]="Foto diambil: "..r.checked
            elseif r.frenzy then
                title="Frosting Frenzy selesai"
                lines[#lines+1]="Perabot ditaruh script: "..r.checked
                if r.rec and r.rec.score then lines[#lines+1]="Skor tim: "..r.rec.score end
            else
                lines[#lines+1]="Peran: "..(r.seeker and "seeker" or r.hider and "hider" or "tidak dikenali")
                if r.seeker then lines[#lines+1]="Barang diperiksa: "..r.checked end
            end
            lines[#lines+1]="Durasi: "..math.floor(seconds/60).." menit "..(seconds%60).." detik"
            local now=balance()
            if now and r.bal then
                lines[#lines+1]="Gingerbread: +"..math.max(0,now-r.bal).." (total "..now..")"
            end
            Farm.minigame({title=title,lines=lines})
        end)
    end

    local function mimicsStep()
        pcall(L10N.record)
        local vim=getVim()
        local nice=findButton("NICE!")
        if nice then
            pressButton(vim,nice)
            endRecord()
            reportRound(round)
            L10N.send()
            say("Minigame: hasil ditutup, lanjut need pet")
            queueUntil,round,place=0,nil,"minigame"
            noQueueUntil=tick()+240
            task.wait(2)
            return
        end
        if findText("teleport") and (findText("mimics") or findText("holiday pix")
            or findText("frosting") or findText("starting soon")) then
            noQueueUntil=0
            mimicsBusy=true
            queueUntil=tick()+150
            say("Minigame: terima ajakan (Yes)")
            task.wait(1)
            press(vim,"Yes")
            task.wait(3)
            return
        end
        if findText("exit minigame") then
            mimicsBusy=true
            queueUntil=0
            if not round then
                round={skip={},species={},done={},checked=0,miss=0,started=tick(),
                    pix=findText("species")~=nil,frenzy=findText("frosting")~=nil,bal=balance()}
                say(round.pix and "Pix: ronde mulai" or round.frenzy and "Frenzy: ronde mulai"
                    or "Mimics: ronde mulai")
            end
            round.miss=0
            if findText("species") then round.pix=true end
            if round.pix then pixStep(vim) return end
            if findText("frosting") then round.frenzy=true end
            if round.frenzy then frenzyStep(vim) return end
            if not round.seeker then
                local mag=magnifier()
                if findText("re a hider") then
                    round.textHider=true
                end
                if not round.textHider and mag and (searchButton() or not ownHidden()) then
                    -- kaca pembesar terlihat = pasti seeker
                    round.seeker,round.hider=true,false
                    say("Mimics: jadi seeker (kaca pembesar terlihat)")
                elseif not round.textHider and findText("re a seeker") then
                    round.seeker,round.hider=true,false
                    say("Mimics: jadi seeker")
                elseif not round.hider and (round.textHider or ownHidden()) then
                    round.hider=true
                    say("Mimics: jadi hider, cari tempat aman")
                end
            end
            if not round.dumped and tick()>=round.started+15 then
                round.dumped=true
                pcall(mimicsScan)
                say("Mimics: peran "..(round.seeker and "seeker" or round.hider and "hider" or "belum dikenali"))
            end
            if round.hider then hideSafe() return end -- hider: pindah sekali ke tempat aman, lalu diam
            if findText("memorize") then
                if not round.before then
                    round.before=modelSet()
                    say("Mimics: menghafal peta")
                end
                return
            end
            -- peran belum jelas: diam; kaca pembesar hanya milik seeker
            if not round.seeker then return end
            if not round.scanned then
                round.scanned=true
                pcall(mimicsScan)
                round.props,round.nextProps=propList(),tick()+20
                say("Mimics: jalan memeriksa "..#round.props.." barang")
            end
            local target=nextTarget()
            if target then
                check(target,vim)
                if round.checked%5==1 then say("Mimics: sudah cek "..round.checked) end
            end
            return
        end
        if round then
            -- beberapa kali tidak terlihat baru dianggap selesai (layar transisi)
            round.miss=round.miss+1
            if round.miss>=10 then
                endRecord()
                reportRound(round)
                L10N.send()
                say("Minigame selesai, lanjut need pet")
                round,queueUntil,place=nil,0,"minigame"
                noQueueUntil=tick()+240
            end
            return
        end
        if findText("in the queue") and tick()>=noQueueUntil then
            queueUntil=math.max(queueUntil,tick()+60)
        elseif findText("game in progress") then
            queueUntil=0 -- tidak ikut ronde ini, jangan menunggu
        end
    end

    mimicsB=button("AUTO MINIGAME: OFF",366,544,170,function()
        mimicsOn=not mimicsOn
        mimicsB.Text="AUTO MINIGAME: "..(mimicsOn and "ON" or "OFF")
        if not mimicsOn then mimicsBusy=false return end
        task.spawn(function()
            local hidden,wasVisible=false,true
            while mimicsOn and gui.Parent do
                if not petWork and not atRunning and gts()==nil then
                    local ok,e=pcall(mimicsStep)
                    if not ok then say("Minigame error: "..tostring(e)) end
                    mimicsBusy=round~=nil or tick()<queueUntil
                end
                -- jendela script disembunyikan selama ronde supaya tidak kena sentuhan
                if round and not hidden then
                    hidden,wasVisible=true,root.Visible
                    root.Visible=false
                elseif not round and hidden then
                    hidden=false
                    root.Visible=wasVisible
                end
                task.wait(1)
            end
            mimicsBusy=false
            if hidden then root.Visible=wasVisible end
        end)
    end)

    -- KARTU PET BARU (egg menetas / dapat pet): tekan DONE
    do
        local known,newUntil=nil,0
        local function checkCard()
            local d=me()
            local pets=d and type(d.inventory)=="table" and d.inventory.pets
            if type(pets)=="table" then
                local first=known==nil
                known=known or {}
                for uid in pairs(pets) do
                    if not known[uid] then
                        known[uid]=true
                        if not first then newUntil=tick()+90 end
                    end
                end
            end
            -- "Done" juga dipakai menu lain, jadi harus ada NEXT atau pet baru
            local btn=findButton("DONE")
            if not btn or (not findButton("NEXT") and tick()>=newUntil) then return end
            if gts()~=nil or petWork or atRunning then return end
            local ok,vim=pcall(function() return game:GetService("VirtualInputManager") end)
            pressButton(ok and vim or nil,btn)
            say("Pet baru: tekan DONE")
        end
        -- pemberitahuan satu tombol (Okay / OK): tutup otomatis.
        -- Kalau ada pilihan No / Cancel itu pertanyaan, jangan disentuh.
        local function checkNotice()
            local btn=findButton("okay")
            if not btn or findButton("no") or findButton("tidak") or findButton("cancel")
                or findButton("batal") then return end
            local ok,vim=pcall(function() return game:GetService("VirtualInputManager") end)
            pressButton(ok and vim or nil,btn)
            say("Pemberitahuan: tekan Okay")
        end
        -- ===== Popup promo (tutup X) dan tombol Claim/Klaim =====
        local claimAt,promoAt,promoMiss={},{},false
        local CLAIM={["claim"]=true,["klaim"]=true,["claim all"]=true,["klaim semua"]=true,
            ["claim reward"]=true,["klaim hadiah"]=true,
            ["cash out"]=true,["cashout"]=true,["cairkan"]=true,["uangkan"]=true,["tarik tunai"]=true}
        local function plain(t)
            return (tostring(t):lower():gsub("<[^>]->",""):gsub("[!%.]","")
                :gsub("%s+"," "):gsub("^ ",""):gsub(" $",""))
        end
        -- hanya menu di layar; papan tulisan di dunia game (billboard/surface) dilewati
        local function screenGuiOf(o)
            local node=o
            for _=1,30 do
                if not node then return nil end
                if node:IsA("BillboardGui") or node:IsA("SurfaceGui") then return nil end
                if node:IsA("ScreenGui") then return node end
                node=node.Parent
            end
        end
        local function vimService()
            local ok,v=pcall(function() return game:GetService("VirtualInputManager") end)
            return ok and v or nil
        end
        local function checkClaim()
            local pg2=LP:FindFirstChild("PlayerGui")
            if not pg2 then return end
            for _,o in ipairs(pg2:GetDescendants()) do
                if (o:IsA("TextLabel") or o:IsA("TextButton")) and CLAIM[plain(o.Text)]
                    and shownOnScreen(o,pg2) and screenGuiOf(o) then
                    local rec=claimAt[o] or {n=0,t=-1000}
                    -- maksimal 3x, lalu istirahat 2 menit (tombol yang tidak bisa diklaim)
                    if os.clock()-rec.t>(rec.n>=3 and 120 or 4) then
                        if rec.n>=3 then rec.n=0 end
                        rec.n=rec.n+1 rec.t=os.clock() claimAt[o]=rec
                        -- sembunyikan jendela script sebentar supaya ketukan tidak kena jendela sendiri
                        local shown=root.Visible
                        root.Visible=false
                        pcall(pressLabel,vimService(),o)
                        task.wait(0.3)
                        root.Visible=shown
                        say("Klaim: tekan "..o.Text)
                        return
                    end
                end
            end
        end
        local function spot(o)
            local ok,x,y,w,h=pcall(function()
                return o.AbsolutePosition.X,o.AbsolutePosition.Y,o.AbsoluteSize.X,o.AbsoluteSize.Y
            end)
            if ok then return x+w/2,y+h/2,w,h end
        end
        -- tombol yang berbau beli TIDAK PERNAH ditekan
        local function buys(o)
            local t=guiPath(o):lower()
            if o:IsA("TextButton") then t=t.." "..o.Text:lower() end
            for _,d in ipairs(o:GetDescendants()) do
                if d:IsA("TextLabel") then t=t.." "..d.Text:lower() end
            end
            return t:find("buy",1,true) or t:find("beli",1,true) or t:find("robux",1,true)
                or t:find("purchase",1,true)
        end
        local function closeScore(o)
            local n=o.Name:lower()
            if n:find("close",1,true) or n:find("exit",1,true) or n=="x" or n=="xbutton" then return 3 end
            if o:IsA("TextButton") and (plain(o.Text)=="x" or o.Text=="×") then return 3 end
            for _,d in ipairs(o:GetDescendants()) do
                if d:IsA("TextLabel") and (plain(d.Text)=="x" or d.Text=="×") then return 3 end
            end
            return 0
        end
        local function checkPromo()
            local sale
            for _,w in ipairs({"buy bucks","beli bucks","off bucks","penjualan","% off"}) do
                for _,l in ipairs(labelsWith(w)) do
                    if screenGuiOf(l) then sale=l break end
                end
                if sale then break end
            end
            if not sale then promoMiss=false return end
            local root2=screenGuiOf(sale)
            local sx,sy=spot(sale)
            local best,bestScore,bestDist
            for _,o in ipairs(root2:GetDescendants()) do
                if o:IsA("GuiButton") and shownOnScreen(o,LP.PlayerGui) and not buys(o) then
                    local score=closeScore(o)
                    local x,y,w,h=spot(o)
                    local dist=(x and sx) and ((x-sx)^2+(y-sy)^2) or 0
                    -- tombol kecil persegi di atas tulisan promo (tombol silang bergambar)
                    if score==0 and x and sy and w>15 and w<=110 and h<=110 and w/h>0.7 and w/h<1.4
                        and y<sy and x>=sx-60 then score=1 end
                    if score>0 and (not best or score>bestScore or (score==bestScore and dist<bestDist)) then
                        best,bestScore,bestDist=o,score,dist
                    end
                end
            end
            if best then
                if os.clock()-(promoAt[best] or -100)<3 then return end
                promoAt[best]=os.clock()
                pressButton(vimService(),best)
                say("Popup promo: tekan X")
            elseif not promoMiss then
                promoMiss=true
                local out={"tulisan promo: "..guiPath(sale)}
                for _,o in ipairs(root2:GetDescendants()) do
                    if o:IsA("GuiButton") and #out<60 then out[#out+1]=guiPath(o) end
                end
                pcall(function() writefile("exaud_popup.txt",table.concat(out,"\n")) end)
                say("Popup promo: tombol X belum ketemu (lihat exaud_popup.txt)")
            end
        end
        local function doneLoop()
            while gui.Parent do
                local ok,e=pcall(checkCard)
                if not ok then say("Tombol DONE error: "..tostring(e)) return end
                pcall(checkNotice)
                pcall(checkPromo)
                pcall(checkClaim)
                if Farm.notice then pcall(Farm.notice) end
                task.wait(1)
            end
        end
        task.spawn(doneLoop)
    end

    text("LOG",226,18,13,C.green,FB)
    logL=text("Belum ada aktivitas",248,210,10,C.dim,FL)

    -- =====================================================
    -- FARM SETTINGS: daftar pet/telur, filter pet pen,
    -- age potion, auto fuse, webhook, gingerbread rink.
    -- Semua kosong/OFF = perilaku lama.
    -- =====================================================
    ;(function()
        if type(Config.farm)~="table" then Config.farm={} end
        local S=Config.farm
        local fp=page("farmset","FARM SETTINGS","")
        navs.farmset.LayoutOrder=3
        local RARITY={common=true,uncommon=true,rare=true,ultra_rare=true,legendary=true}
        local info

        local function words(key)
            local out={}
            for w in tostring(S[key] or ""):lower():gmatch("[^,]+") do
                w=w:match("^%s*(.-)%s*$")
                if w~="" then out[#out+1]=w end
            end
            return out
        end

        local function describe(item)
            local def=itemDef("pets","pets",item.id) or {}
            local p=type(item.properties)=="table" and item.properties or {}
            return {name=tostring(def.name or item.id):lower(),id=tostring(item.id):lower(),
                rarity=tostring(def.rarity):lower():gsub("[%s%-]+","_"),egg=not not def.is_egg,
                age=tonumber(p.age),neon=not not p.neon,mega=not not p.mega_neon}
        end

        -- "dog", "neon dog", "mega dog", "fg dog", atau nama rarity
        local function matches(d,w)
            while true do
                local pre,rest=w:match("^(%a+) (.+)$")
                if pre=="neon" then if not d.neon or d.mega then return false end
                elseif pre=="mega" then if not d.mega then return false end
                elseif pre=="fg" then if d.age~=6 then return false end
                else break end
                w=rest
            end
            local r=w:gsub(" ","_")
            if RARITY[r] then return d.rarity==r end
            return d.name==w or d.id==w
        end

        local function inList(d,list)
            for i,w in ipairs(list) do
                if matches(d,w) then return i end
            end
        end

        -- ---------- PET PEN ----------
        penAllowed=function(item)
            local d=describe(item)
            if inList(d,words("never")) then return false end
            local only=words("pen")
            if #only>0 then return inList(d,only)~=nil end
            return #words("peneggs")==0
        end

        Farm.penEgg=function(pen,owned)
            local eggs=words("peneggs")
            if #eggs==0 then return nil end
            local busy=equippedSet()
            local best,bestRank
            for uid,item in pairs(owned) do
                if type(uid)=="string" and type(item)=="table" and not pen[uid] and not busy[uid] then
                    local d=describe(item)
                    local rank=d.egg and inList(d,eggs)
                    if rank and not inList(d,words("never")) and (not bestRank or rank<bestRank) then
                        best,bestRank=uid,rank
                    end
                end
            end
            return best
        end

        Farm.penClean=function()
            local never=words("never")
            if #never==0 then return end
            local pen,owned=penPets(),ownedPets()
            if not pen or not owned then return end
            for uid in pairs(pen) do
                if owned[uid] and inList(describe(owned[uid]),never) then
                    fire("IdleProgressionAPI/RemovePet",uid)
                    if waitPen(uid,false) then say("Pet Pen: pet terlarang dikeluarkan") end
                end
            end
        end

        -- ---------- GANTI PET ----------
        -- di game namanya "XP Potion" / "Tiny XP Potion"
        local function potionKind(item)
            if type(item)~="table" then return nil end
            local id=tostring(item.id):lower()
            local def=itemDef("food","food",item.id) or {}
            local name=tostring(def.name or ""):lower():gsub("[^%a]+","_")
            if id:find("age_potion",1,true) or id:find("xp_potion",1,true)
                or name:find("xp_potion",1,true) or name:find("age_up_potion",1,true)
                or name:find("age_potion",1,true) then
                return (id:find("tiny",1,true) or name:find("tiny",1,true)) and "tiny" or "big"
            end
        end

        local function potions()
            local d=me()
            local food=d and type(d.inventory)=="table" and d.inventory.food
            local tiny,big={},{}
            for uid,item in pairs(type(food)=="table" and food or {}) do
                local kind=potionKind(item)
                if kind=="tiny" then tiny[#tiny+1]=uid
                elseif kind=="big" then big[#big+1]=uid end
            end
            local nt,nb=#tiny,#big
            for _,u in ipairs(big) do tiny[#tiny+1]=u end
            return tiny,nt,nb
        end

        -- daftar makanan di tas, untuk pengecekan kalau potion tidak terbaca
        local function dumpFood()
            local d=me()
            local food=d and type(d.inventory)=="table" and d.inventory.food
            local seen,out={},{}
            for _,item in pairs(type(food)=="table" and food or {}) do
                if type(item)=="table" then
                    local id=tostring(item.id)
                    if not seen[id] then
                        local def=itemDef("food","food",item.id) or {}
                        seen[id]={n=0,name=tostring(def.name)}
                    end
                    seen[id].n=seen[id].n+1
                end
            end
            for id,v in pairs(seen) do out[#out+1]=id.." | "..v.name.." | x"..v.n end
            table.sort(out)
            pcall(function() writefile("exaud_food_ids.txt",table.concat(out,"\n")) end)
        end

        local ageOn=false
        local function wanted()
            if S.mode=="PET" then return words("pets"),false end
            if S.mode=="EGG" then return words("eggs"),true end
            if ageOn and #potions()>0 then return words("age"),false end
            return {},false
        end

        local lastSwitch=-1000
        Farm.switch=function(id)
            local list,egg=wanted()
            if #list==0 or tick()<lastSwitch+30 then return end
            local owned=ownedPets()
            if not owned then return end
            local pen=penPets() or {}
            local _,current=activePet()
            local function rankOf(uid)
                local item=owned[uid]
                if type(item)~="table" or pen[uid] then return nil end
                local d=describe(item)
                if d.egg~=egg or (not egg and (d.age==6)) then return nil end
                local i=inList(d,list)
                if i then return i,d end
            end
            local best,bestScore
            for uid in pairs(owned) do
                local i,d=rankOf(uid)
                -- urutan daftar dulu, lalu yang termuda
                local score=i and i*100+(d.age or 0)
                if score and (not bestScore or score<bestScore) then best,bestScore=uid,score end
            end
            if not best or best==current then return end
            local now=current and rankOf(current)
            if now and now<=math.floor(bestScore/100) then return end
            lastSwitch=tick()
            say("Farm: ganti pet")
            if current then
                invoke("ToolAPI/Unequip",current,{})
                pause(id,2)
            end
            invoke("ToolAPI/Equip",best,{use_sound_delay=true,equip_as_last=false})
            for i=1,10 do
                pause(id,0.5)
                local _,uid=activePet()
                if uid==best then say("Farm: memakai "..tostring(petName())) return end
            end
        end

        -- ---------- AGE POTION ----------
        local ageWait=0
        local function feed(id)
            if not ageOn or tick()<ageWait then return end
            local _,uid=activePet()
            local owned=ownedPets()
            if not uid or not owned or type(owned[uid])~="table" then return end
            local d=describe(owned[uid])
            if d.egg or not d.age or d.age>=6 or not inList(d,words("age")) then return end
            local potion=potions()[1]
            if not potion then return end
            say("Age potion untuk "..tostring(petName()))
            local function state()
                local inv=me()
                local food=inv and type(inv.inventory)=="table" and inv.inventory.food
                if not food then return nil end
                local it=food[potion]
                local pet=(ownedPets() or {})[uid]
                local pp=it and type(it.properties)=="table" and it.properties or {}
                local q=pet and type(pet.properties)=="table" and pet.properties or {}
                return not it,tostring(pp.uses or pp.uses_left),tostring(q.age).."/"..tostring(q.xp)
            end
            local _,uses0,age0=state()
            invoke("ToolAPI/Equip",potion,{})
            pause(id,1.5)
            invoke("PetObjectAPI/CreatePetObject","__Enum_PetObjectCreatorType_2",
                {additional_consume_uniques={},pet_unique=uid,unique_id=potion})
            local used=false
            for i=1,20 do
                pause(id,1)
                local gone,uses,age=state()
                if gone or (uses and (uses~=uses0 or age~=age0)) then used=true break end
            end
            pcall(function() invoke("ToolAPI/Unequip",potion,{}) end)
            if used then
                say("Age potion terpakai")
            else
                ageWait=tick()+1800
                say("Age potion tidak terpakai, dicoba lagi 30 menit")
            end
        end

        -- ---------- RINK RACE ----------
        local rinkOn,nextRink,racing,recording=false,0,false,false
        local Race={}

        local function flat(a,b) return Vector3.new(a.X-b.X,0,a.Z-b.Z).Magnitude end
        local function below(top)
            local ok,l=pcall(function() return top:GetDescendants() end)
            return ok and l or {}
        end
        local function at(o)
            local ok,p=pcall(function()
                if o:IsA("BillboardGui") then o=o.Adornee or o.Parent end
                if o:IsA("SurfaceGui") then o=o.Adornee or o.Parent end
                if o:IsA("Attachment") then return o.WorldPosition end
                if o:IsA("BasePart") then return o.Position end
                return o:GetPivot().Position
            end)
            return ok and p or nil
        end
        -- tulisan di dunia (papan / tulisan melayang) yang mengandung salah satu kata
        local function worldText(list)
            for _,top in pairs({workspace,LP:FindFirstChild("PlayerGui")}) do
                for _,o in ipairs(below(top)) do
                    local p
                    pcall(function()
                        if not o:IsA("TextLabel") then return end
                        local t=tostring(o.Text):lower()
                        for _,w in ipairs(list) do
                            if t:find(w,1,true) then
                                local board=o:FindFirstAncestorWhichIsA("BillboardGui")
                                    or o:FindFirstAncestorWhichIsA("SurfaceGui")
                                if board then p=at(board) end
                                return
                            end
                        end
                    end)
                    if p then return p end
                end
            end
        end
        local function screenText(list)
            local pg2=LP:FindFirstChild("PlayerGui")
            for _,o in ipairs(pg2 and below(pg2) or {}) do
                local hit=false
                pcall(function()
                    if not o:IsA("TextLabel") or o:IsDescendantOf(gui) then return end
                    local t=tostring(o.Text):lower()
                    for _,w in ipairs(list) do
                        if t:find(w,1,true) and shownOnScreen(o,pg2) then hit=true end
                    end
                end)
                if hit then return true end
            end
            return false
        end
        local function readyDialog()
            return screenText({"ready to race","siap balap","siap untuk balap","to race?","balapan?"})
                and findButton("Yes")~=nil
        end

        -- "Race again?" muncul setelah balapan selesai (atau saat bicara lagi ke NPC)
        local function againDialog()
            return screenText({"race again","balapan lagi","balap lagi"}) and findButton("Yes")~=nil
        end
        local function answer(word)
            local ok,vim=pcall(function() return game:GetService("VirtualInputManager") end)
            local shown=root.Visible
            root.Visible=false
            local done_=press(ok and vim or nil,word)
            root.Visible=shown
            return done_
        end
        Farm.notice=function()
            if rinkOn and not racing and not recording and againDialog() then
                if answer("No") then say("Race: tidak ulang, lanjut task") end
            end
        end

        local function spot()
            local v=Config.care_spots.Rink
            if type(v)=="table" and type(v.abs)=="table" then
                return Vector3.new(v.abs[1],v.abs[2],v.abs[3])
            end
        end
        local function place_(to)
            local ch,hum,hrp=body()
            hum.Sit=false
            ch:PivotTo(CFrame.new(to))
            hrp.AssemblyLinearVelocity=Vector3.new(0,0,0)
        end

        -- jalan ke satu titik; jatuh atau tergelincir diteruskan, macet lama dipindahkan
        local function moveTo(goal,going,near)
            local _,hum,hrp=body()
            local last,lastMove,best=0,tick(),flat(hrp.Position,goal)
            while going() do
                local d=flat(hrp.Position,goal)
                if d<=(near or 6) then return true end
                if d<best-2 then best,lastMove=d,tick() end
                if tick()>=last then
                    last=tick()+0.4
                    pcall(function()
                        local st=hum:GetState()
                        if st==Enum.HumanoidStateType.FallingDown or st==Enum.HumanoidStateType.Ragdoll
                            or hum.PlatformStand or hum.Sit then
                            hum.PlatformStand=false
                            hum.Sit=false
                            hum:ChangeState(Enum.HumanoidStateType.GettingUp)
                            lastMove=tick()
                        end
                    end)
                    if goal.Y>hrp.Position.Y+3 then hum.Jump=true end
                    hum:MoveTo(goal)
                end
                if tick()-lastMove>5 or hrp.Position.Y<goal.Y-25 then
                    place_(goal+Vector3.new(0,3,0))
                    task.wait(0.5)
                    return true
                end
                task.wait(0.1)
            end
            return false
        end

        -- cincin kuning = titik lewat berikutnya (beberapa potongan kuning dalam satu grup)
        local function yellowRing(used)
            local _,_,hrp=body()
            local groups={}
            for _,o in ipairs(below(workspace)) do
                pcall(function()
                    if not o:IsA("BasePart") or o.Transparency>0.8 then return end
                    local c=o.Color
                    if not (c.R>0.85 and c.G>0.7 and c.B<0.4) then return end
                    local key=o.Parent or o
                    local g=groups[key]
                    if not g then
                        g={n=0,x=0,y=0,z=0}
                        local n=(tostring(o.Name).." "..tostring(key.Name)):lower()
                        g.named=n:find("ring",1,true) or n:find("checkpoint",1,true)
                        groups[key]=g
                    end
                    local p=o.Position
                    g.n,g.x,g.y,g.z=g.n+1,g.x+p.X,g.y+p.Y,g.z+p.Z
                end)
            end
            local best,bestD
            for _,g in pairs(groups) do
                if g.named or (g.n>=4 and g.n<=16) then
                    local p=Vector3.new(g.x/g.n,g.y/g.n,g.z/g.n)
                    local mark=math.floor(p.X/6)..":"..math.floor(p.Z/6)
                    local d=flat(p,hrp.Position)
                    if not used[mark] and d<600 and (not bestD or d<bestD) then
                        best,bestD={mark=mark,pos=p},d
                    end
                end
            end
            return best
        end

        local function followRoute(route,going)
            local _,_,hrp=body()
            local i=1
            for k=1,math.min(10,#route) do
                if flat(hrp.Position,route[k])<flat(hrp.Position,route[i]) then i=k end
            end
            while i<=#route and going() do
                moveTo(route[i],going,i==#route and 4 or 7)
                -- kalau sudah meluncur melewati beberapa titik, lompati
                local nextI=i+1
                for k=i+2,math.min(#route,i+5) do
                    if flat(hrp.Position,route[k])<6 then nextI=k end
                end
                i=nextI
            end
        end

        local function followRings(going)
            local used,miss,count={},tick(),0
            local stopAt=tick()+180
            while going() and tick()<stopAt do
                local ring=yellowRing(used)
                if ring then
                    local _,_,h=body()
                    moveTo(Vector3.new(ring.pos.X,h.Position.Y,ring.pos.Z),going,4)
                    used[ring.mark]=true
                    count,miss=count+1,tick()
                else
                    if tick()-miss>5 then break end
                    task.wait(0.3)
                end
            end
            local finish=worldText({"finish","garis akhir"})
            if finish and going() then
                local _,_,hrp=body()
                moveTo(Vector3.new(finish.X,hrp.Position.Y,finish.Z),going,3)
            end
            return count
        end

        local function loadRoute()
            local out={}
            for _,v in ipairs(type(Config.care_spots.Race)=="table" and Config.care_spots.Race or {}) do
                out[#out+1]=Vector3.new(v[1],v[2],v[3])
            end
            return out
        end

        -- injak tumpukan "GINGERBREAD TO COLLECT"
        local function takePile(going)
            local pile
            for i=1,10 do
                pile=worldText({"to collect","dikumpulkan","untuk diambil"})
                if pile or not going() then break end
                task.wait(0.5)
            end
            if not pile then return end
            local _,_,hrp=body()
            moveTo(Vector3.new(pile.X,hrp.Position.Y,pile.Z),going,2)
            task.wait(1)
            for _,o in ipairs(below(workspace)) do
                pcall(function()
                    if o:IsA("TouchTransmitter") and o.Parent and flat(o.Parent.Position,pile)<12
                        and firetouchinterest then
                        local _,_,h=body()
                        firetouchinterest(h,o.Parent,0)
                        firetouchinterest(h,o.Parent,1)
                    end
                end)
            end
            task.wait(2)
        end

        function Race.run(id)
            local function going()
                return gui.Parent~=nil and (id==nil or alive(id))
            end
            local start=spot() or worldText({"start a race","mulai balapan","memulai balapan"})
            if not start then
                pcall(function() enter(id,"MainMap","Neighborhood/MainDoor") end)
                start=spot() or worldText({"start a race","mulai balapan","memulai balapan"})
            end
            if not start then say("Race: titik start belum ada, berdiri di depan NPC lalu tekan SIMPAN START") return end
            local _,_,hrp=body()
            if flat(hrp.Position,start)>250 or math.abs(hrp.Position.Y-start.Y)>60 then
                pcall(function() enter(id,"MainMap","Neighborhood/MainDoor") end)
            end
            say("Race: ke titik start")
            place_(start+Vector3.new(0,3,0))
            task.wait(2)
            local okV,vim=pcall(function() return game:GetService("VirtualInputManager") end)
            if not okV then vim=nil end
            local shown=root.Visible
            root.Visible=false
            local asked=false
            for i=1,6 do
                if not going() then break end
                if readyDialog() or againDialog() then asked=true break end
                for _,p in ipairs(below(workspace)) do
                    pcall(function()
                        if p:IsA("ProximityPrompt") and p.Enabled and (at(p.Parent)-hrp.Position).Magnitude<20 then
                            if fireproximityprompt then fireproximityprompt(p)
                            else p:InputHoldBegin() task.wait((p.HoldDuration or 0)+0.15) p:InputHoldEnd() end
                        end
                    end)
                end
                task.wait(1)
                if readyDialog() or againDialog() then asked=true break end
                if vim then
                    pcall(function()
                        vim:SendKeyEvent(true,Enum.KeyCode.E,false,game)
                        task.wait(0.4)
                        vim:SendKeyEvent(false,Enum.KeyCode.E,false,game)
                    end)
                end
                task.wait(2)
            end
            if not asked and not readyDialog() and not againDialog() then
                root.Visible=shown
                say("Race: pertanyaan balapan tidak muncul")
                return
            end
            local before=balance()
            press(vim,"Yes")
            root.Visible=shown
            task.wait(4)
            local route=loadRoute()
            -- berhenti jalan begitu "Race again?" muncul (balapan sudah selesai)
            local nextLook,over=0,false
            local function running()
                if not over and tick()>=nextLook then
                    nextLook=tick()+1
                    over=againDialog()
                end
                return not over and going()
            end
            if #route>2 then
                say("Race: mulai, ikuti rute rekaman ("..#route.." titik)")
                followRoute(route,running)
            else
                say("Race: mulai, ikuti cincin kuning")
                local n=followRings(running)
                if n==0 and not over then say("Race: cincin tidak terbaca, rekam rutenya dulu (REKAM RUTE)") return end
            end
            for i=1,8 do
                if againDialog() then
                    answer("No")
                    say("Race: tidak ulang, lanjut task")
                    break
                end
                task.wait(1)
            end
            task.wait(2)
            takePile(going)
            local after=balance()
            if before and after and after>before then
                say("Race: selesai, +"..(after-before).." gingerbread")
            else
                say("Race: selesai, saldo belum naik")
            end
        end

        local function raceSafe(id)
            if racing or recording then return end
            racing=true
            local ok,e=pcall(Race.run,id)
            racing=false
            root.Visible=true
            if not ok then
                if tostring(e)=="STOP" then error("STOP",0) end
                say("Race: gagal, "..tostring(e))
            end
        end

        Farm.idle=function(id)
            feed(id)
            if rinkOn and tick()>=nextRink then
                nextRink=tick()+600
                raceSafe(id)
            end
        end

        -- ---------- AUTO FUSE ----------
        local fuseOn=false
        local function fuseOnce(withPen)
            local petKindSnapshot,makeFusePlan=WebTools.petKindSnapshot,WebTools.makeFusePlan
            local snap=petKindSnapshot()
            local pen=penPets() or {}
            local never=words("nofuse")
            for uid,p in pairs(snap) do
                local d={name=p.name:lower(),id=p.id:lower(),rarity=p.rarity,age=p.age,neon=p.neon,mega=p.mega}
                if pen[uid] and withPen then p.locked=p.userlock end
                if (pen[uid] and not withPen) or uid==Config.last_pet or inList(d,never) then p.locked=true end
            end
            local group=makeFusePlan(snap,"both",false)[1]
            if not group then return end
            for _,uid in ipairs(group.ids) do
                if pen[uid] then
                    fire("IdleProgressionAPI/RemovePet",uid)
                    local out=false
                    for i=1,10 do
                        task.wait(0.5)
                        local now=penPets()
                        if now and not now[uid] then out=true break end
                    end
                    if not out then say("Auto fuse: pet gagal keluar dari pen") return end
                end
            end
            petWork=true
            local ok,e=pcall(function()
                remote("PetAPI/DoNeonFusion"):InvokeServer(group.ids)
            end)
            petWork=false
            if not ok then error(e,0) end
            for i=1,16 do
                task.wait(0.75)
                local after=petKindSnapshot()
                local gone=true
                for _,uid in ipairs(group.ids) do if after[uid] then gone=false end end
                if gone then say("Auto fuse: 4 "..group.name.." digabung") return true end
            end
            fuseOn=false
            error("hasil fuse tidak terverifikasi, AUTO FUSE dimatikan",0)
        end

        Farm.fuseFirst=function()
            for i=1,8 do
                if not fuseOn or not fuseOnce(true) then return end
                task.wait(1)
            end
        end

        -- ---------- WEBHOOK ----------
        local hookOn,known=false,nil
        local tasks,lastSummary={},0
        local COLOR={common=9807270,uncommon=65280,rare=3447003,ultra_rare=16711935,legendary=16766720}
        local function request_()
            return (syn and syn.request) or (http and http.request) or http_request or request
        end
        local function validUrl()
            local url=tostring(S.url or ""):match("^%s*(.-)%s*$")
            if url:match("^https://discord%.com/api/webhooks/")
                or url:match("^https://discordapp%.com/api/webhooks/") then return url end
        end
        -- kirim, dan tulis hasilnya di LOG supaya kalau gagal kelihatan
        local function post(body,kind,contentType)
            local req,url=request_(),validUrl()
            if not req then say("Webhook: executor tidak punya fungsi request") return false end
            if not url then say("Webhook: link tidak valid") return false end
            local ok,res=pcall(req,{Url=url,Method="POST",
                Headers={["Content-Type"]=contentType or "application/json"},Body=body})
            local code=ok and type(res)=="table" and tonumber(res.StatusCode or res.status_code)
            if ok and (not code or (code>=200 and code<300)) then
                say("Webhook terkirim: "..kind)
                return true
            end
            say("Webhook gagal ("..kind.."): "..tostring(code or res))
            return false
        end
        local function sendEmbeds(embeds,kind)
            return post(HS:JSONEncode({embeds=embeds,allowed_mentions={parse={}}}),kind)
        end

        local function reportList()
            local out={}
            for _,w in ipairs(words("report")) do
                if not w:match("^%d+$") then out[#out+1]=w end -- angka bukan nama pet
            end
            return out
        end

        local function hookOnce()
            local owned=ownedPets()
            if not owned or next(owned)==nil then return end -- data belum siap
            local first=known==nil
            known=known or {}
            local report=reportList()
            local embeds,hatched={},false
            for uid,was in pairs(known) do
                if was.egg and (not owned[uid] or owned[uid].id~=was.id) then hatched=true end
            end
            for uid,item in pairs(owned) do
                if type(item)=="table" and (not known[uid] or known[uid].id~=item.id) then
                    local d=describe(item)
                    known[uid]={id=item.id,egg=d.egg}
                    if not first and not d.egg and (#report==0 or inList(d,report)) and #embeds<10 then
                        local def=itemDef("pets","pets",item.id) or {}
                        local name=(d.mega and "Mega " or d.neon and "Neon " or "")..tostring(def.name or item.id)
                        local rarity=tostring(def.rarity or "?"):gsub("_"," ")
                        rarity=rarity:gsub("(%a)(%a*)",function(x,y) return x:upper()..y end)
                        embeds[#embeds+1]={author={name=LP.Name},
                            title=hatched and "Pet Hatched!" or "Pet Baru!",
                            description="**"..name.."**\n`"..tostring(item.id).."`\n**Rarity:** "..rarity,
                            color=COLOR[d.rarity] or 9807270}
                    end
                end
            end
            for uid in pairs(known) do
                if not owned[uid] then known[uid]=nil end
            end
            if #embeds>0 then sendEmbeds(embeds,#embeds.." pet baru") end
        end

        -- ringkasan tugas yang sudah dikerjakan, tiap 5 menit kalau ada
        Farm.task=function(name,ok)
            if not hookOn then return end
            if #tasks<40 then
                tasks[#tasks+1]=os.date("%H:%M").."  "..(ok and "✅ " or "❌ ")..name
                    .."  ("..tostring(petName())..")"
            end
        end
        local function summaryOnce()
            if #tasks==0 or tick()<lastSummary+300 then return end
            lastSummary=tick()
            local lines=tasks
            tasks={}
            local ok_,bad=0,0
            for _,l in ipairs(lines) do
                if l:find("✅",1,true) then ok_=ok_+1
                elseif l:find("❌",1,true) then bad=bad+1 end
            end
            sendEmbeds({{author={name=LP.Name},title="Tugas dikerjakan",
                description=table.concat(lines,"\n"),
                footer={text="Berhasil "..ok_.." | Gagal "..bad},color=3066993}},"ringkasan tugas")
        end

        local DONE_={"^Event: %+","^Pet Pen: pet full grown diganti","^Pet Pen: slot kosong diisi",
            "^Pet Pen: pet terlarang dikeluarkan","^Auto fuse: 4","^Age potion terpakai","^Farm: memakai",
            "^Pet diambil","^Beli: ","^Buka box: ","^Race: ","^Hadiah: "}
        Farm.note=function(msg)
            if not hookOn then return end
            for _,p in ipairs(DONE_) do
                if tostring(msg):match(p) then
                    if #tasks<40 then tasks[#tasks+1]=os.date("%H:%M").."  • "..msg end
                    return
                end
            end
        end

        -- laporan minigame, langsung dikirim begitu ronde selesai
        Farm.minigame=function(info_)
            if not hookOn then return end
            task.spawn(function()
                sendEmbeds({{author={name=LP.Name},title=info_.title,
                    description=table.concat(info_.lines,"\n"),color=15105570}},"hasil minigame")
            end)
        end

        -- kirim file rekaman/scan sebagai lampiran
        Farm.sendFile=function(name,content)
            if not hookOn or not content or content=="" then return end
            local B="----exaud"..math.random(100000,999999)
            local body="--"..B.."\r\nContent-Disposition: form-data; name=\"payload_json\"\r\n"
                .."Content-Type: application/json\r\n\r\n"
                ..HS:JSONEncode({content="Rekaman "..name,allowed_mentions={parse={}}})
                .."\r\n--"..B.."\r\nContent-Disposition: form-data; name=\"files[0]\"; filename=\""..name.."\"\r\n"
                .."Content-Type: text/plain\r\n\r\n"..content.."\r\n--"..B.."--\r\n"
            task.spawn(function() post(body,name,"multipart/form-data; boundary="..B) end)
        end

        local looping=false
        local function loop()
            if looping then return end
            looping=true
            task.spawn(function()
            local n=0
            while gui.Parent and (hookOn or fuseOn) do
                task.wait(5)
                n=n+1
                if hookOn then
                    local ok,e=pcall(function() hookOnce() summaryOnce() end)
                    if not ok then say("Webhook error: "..tostring(e)) end
                end
                if fuseOn and n%12==0 and not petWork and not atRunning and not autoWorkerActive
                    and not mimicsBusy and gts()==nil then
                    local ok,e=pcall(fuseOnce)
                    if not ok then say("Auto fuse: "..tostring(e)) end
                end
            end
            looping=false
            end)
        end

        -- ---------- UI ----------
        local function note(txt,y,col,font,size,h)
            local l=Instance.new("TextLabel")
            l.Position=UDim2.fromOffset(14,y)
            l.Size=UDim2.new(1,-28,0,h or 18)
            l.BackgroundTransparency=1
            l.Font=font or FN
            l.Text=txt
            l.TextSize=size or 10
            l.TextColor3=col or C.dim
            l.TextWrapped=true
            l.TextXAlignment=Enum.TextXAlignment.Left
            l.Parent=fp
            return l
        end
        local function field(key,hint,x,y,w)
            local b=Instance.new("TextBox")
            b.Position=UDim2.fromOffset(x,y)
            b.Size=UDim2.fromOffset(w,32)
            b.BackgroundColor3=C.cell
            b.BorderSizePixel=0
            b.Font=FN
            b.TextSize=11
            b.TextColor3=C.text
            b.PlaceholderColor3=C.muted
            b.PlaceholderText=hint
            b.Text=tostring(S[key] or "")
            b.ClearTextOnFocus=false
            b.ClipsDescendants=true
            b.Parent=fp
            corner(b,8)
            tr(b)
            b.FocusLost:Connect(function() S[key]=b.Text scfg() end)
            Farm.fields=Farm.fields or {}
            Farm.fields[key]=b
            return b
        end
        local function btn(txt,x,y,w,fn)
            local b=Instance.new("TextButton")
            b.Position=UDim2.fromOffset(x,y)
            b.Size=UDim2.fromOffset(w,32)
            b.BackgroundColor3=C.cell
            b.BorderSizePixel=0
            b.Font=FB
            b.Text=txt
            b.TextSize=10
            b.TextColor3=C.text
            b.Parent=fp
            corner(b,8)
            tr(b)
            b.MouseButton1Click:Connect(fn)
            Farm.clicks=Farm.clicks or {}
            Farm.clicks[txt]={b=b,fn=fn}
            return b
        end

        note("FARM SETTINGS",10,C.green,FT,18,24)
        note("Kosong = seperti biasa. Nama pet bahasa Inggris, pisahkan dengan koma.",36)
        local modes={DEFAULT="PET",PET="EGG",EGG="DEFAULT"}
        if not modes[S.mode or ""] then S.mode="DEFAULT" end
        local modeB
        modeB=btn("MODE FARM: "..S.mode,14,58,258,function()
            S.mode=modes[S.mode]
            modeB.Text="MODE FARM: "..S.mode
            lastSwitch=-1000
            scfg()
        end)
        field("pets","Mode PET: pet yang dibesarkan, urut (Snowy Bear, Dog)",14,94,522)
        field("eggs","Mode EGG: telur yang ditetaskan, urut (Cracked Egg)",14,130,522)
        note("PET PEN",170,C.green,FB,13)
        field("pen","Hanya pet ini / rarity (Snowy Bear, Legendary, Neon Dog)",14,190,522)
        field("never","Jangan pernah masuk pen (Snowy Fox, Mega Cat)",14,226,522)
        field("peneggs","Telur untuk pen, diisi duluan (Admin Abuse Egg)",14,262,522)
        note("POTION, FUSE, WEBHOOK, EVENT",306,C.green,FB,13)
        local ageB
        ageB=btn("AGE POTION: OFF",14,328,150,function()
            ageOn=not ageOn
            ageWait=0
            ageB.Text="AGE POTION: "..(ageOn and "ON" or "OFF")
            if ageOn then
                dumpFood()
                local _,nt,nb=potions()
                info.Text="Di tas: "..nb.." XP Potion, "..nt.." Tiny. Jalan saat Auto Care aktif."
            else
                info.Text=""
            end
        end)
        field("age","Pet yang diberi potion",170,328,366)
        local fuseB
        fuseB=btn("AUTO FUSE: OFF",14,364,150,function()
            fuseOn=not fuseOn
            -- diingat, supaya AUTO MULAI menyalakannya lagi sesudah rejoin
            S.fuseAuto=fuseOn scfg()
            fuseB.Text="AUTO FUSE: "..(fuseOn and "ON" or "OFF")
            info.Text=fuseOn and "Fuse PERMANEN. Fly/Ride, locked, pet aktif dan pet pen tidak ikut." or ""
            if fuseOn then loop() end
        end)
        field("nofuse","Pet yang tidak boleh di-fuse",170,364,366)
        local hookB
        local function setHook(on)
            hookOn=on
            S.hookOn=on
            known,tasks,lastSummary=nil,{},tick()
            hookB.Text="WEBHOOK: "..(on and "ON" or "OFF")
            if not on then info.Text="" return end
            info.Text="Lapor pet baru dan ringkasan tugas (tiap 5 menit)."
            local report=reportList()
            if #report>0 then
                info.Text="Hanya melaporkan pet: "..table.concat(report,", ")..". Kosongkan untuk semua."
            end
            task.spawn(function()
                sendEmbeds({{author={name=LP.Name},title="Webhook aktif",
                    description=#report>0 and ("Filter pet: "..table.concat(report,", "))
                        or "Semua pet baru akan dilaporkan.",color=3066993}},"tes")
            end)
            pcall(hookOnce)
            loop()
        end
        hookB=btn("WEBHOOK: OFF",14,400,150,function()
            if not hookOn and not validUrl() then
                info.Text="Isi dulu link webhook Discord (https://discord.com/api/webhooks/...)"
                return
            end
            setHook(not hookOn)
            scfg()
        end)
        field("url","Link webhook Discord",170,400,366)
        if tostring(S.report or ""):match("^%s*%d+%s*$") then S.report="" end
        field("report","Pet yang dilaporkan (kosong = semua pet baru)",14,436,522)
        local rinkB,recB
        rinkB=btn("BALAP 10 MENIT: OFF",14,472,258,function()
            rinkOn=not rinkOn
            nextRink=0
            rinkB.Text="BALAP 10 MENIT: "..(rinkOn and "ON" or "OFF")
            info.Text=rinkOn and "Jalan saat Auto Care aktif dan tidak ada need." or ""
        end)
        btn("SIMPAN START (di depan NPC)",278,472,258,function()
            local ok,e=pcall(function()
                local _,_,hrp=body()
                local p=hrp.Position
                Config.care_spots.Rink={abs={p.X,p.Y,p.Z}}
                scfg()
            end)
            info.Text=ok and "Titik start disimpan." or tostring(e)
        end)
        recB=btn("REKAM RUTE",14,508,258,function()
            if recording then
                recording=false
                recB.Text="REKAM RUTE"
                return
            end
            if racing then info.Text="Sedang balapan, tunggu selesai" return end
            recording=true
            recB.Text="SELESAI REKAM"
            info.Text="Balapan manual sampai FINISH, lalu tekan SELESAI REKAM"
            task.spawn(function()
                local points,asked={},false
                while recording and gui.Parent do
                    pcall(function()
                        -- rute dimulai setelah menjawab "Ready to race?"
                        if readyDialog() then
                            asked=true
                            points={}
                            return
                        end
                        local _,_,hrp=body()
                        local p=hrp.Position
                        local last=points[#points]
                        if #points<600 and (not last or (Vector3.new(last[1],last[2],last[3])-p).Magnitude>5) then
                            points[#points+1]={p.X,p.Y,p.Z}
                        end
                    end)
                    task.wait(0.2)
                end
                if #points>2 then
                    Config.care_spots.Race=points
                    scfg()
                    info.Text="Rute disimpan: "..#points.." titik"..(asked and "" or " (dialog balapan tidak terlihat)")
                else
                    info.Text="Rute terlalu pendek, tidak disimpan"
                end
            end)
        end)
        btn("BALAP SEKARANG",278,508,258,function()
            if racing or recording then return end
            task.spawn(function() pcall(raceSafe,nil) end)
        end)
        info=note("",546,C.amber,FN,10,30)
        -- ---------- TEKS GAME ----------
        -- matikan terjemahan otomatis Roblox supaya teks tampil dalam bahasa asli (Inggris)
        if S.english==nil then S.english=true end
        local changed,watching={},false
        local function plain(g)
            if not S.english or g==gui then return end
            pcall(function()
                if g:IsA("ScreenGui") and g.AutoLocalize then
                    g.AutoLocalize=false
                    changed[g]=true
                end
            end)
        end
        local function applyLanguage()
            pcall(function()
                local pg2=LP:FindFirstChild("PlayerGui")
                if not pg2 then return end
                if S.english then
                    for _,g in ipairs(pg2:GetChildren()) do plain(g) end
                    if not watching then
                        watching=true
                        pg2.ChildAdded:Connect(plain)
                    end
                else
                    for g in pairs(changed) do pcall(function() g.AutoLocalize=true end) end
                    changed={}
                end
            end)
        end
        local langB
        langB=btn("TEKS INGGRIS: "..(S.english and "ON" or "OFF"),278,58,258,function()
            S.english=not S.english
            langB.Text="TEKS INGGRIS: "..(S.english and "ON" or "OFF")
            applyLanguage()
            scfg()
        end)
        applyLanguage()

        -- ---------- AUTO BELI (pet, egg, box) ----------
        local farmPage=fp
        fp=page("shop","AUTO BELI","")
        navs.shop.LayoutOrder=3
        local shopOn,looping=false,false
        local shopB,shopInfo
        local bought,fails={},{}
        local CATS={"pets","gifts","toys","food","strollers","transport","pet_accessories"}

        local function db()
            if not InventoryDB then InventoryDB=lm("InventoryDB") end
            return type(InventoryDB)=="table" and InventoryDB or nil
        end
        -- cari item dari nama Inggris atau id
        local function find(word)
            local all=db()
            if not all then return nil end
            local key=word:gsub(" ","_")
            for _,cat in ipairs(CATS) do
                for id,def in pairs(type(all[cat])=="table" and all[cat] or {}) do
                    if type(def)=="table" and (tostring(id):lower()==key
                        or tostring(def.name or ""):lower()==word) then
                        return cat,id,def
                    end
                end
            end
        end
        local function money()
            local d=me()
            local v=d and (d.money or d.bucks)
            return type(v)=="number" and v or nil
        end
        local function have(cat,id)
            local d=me()
            local group=d and d.inventory and d.inventory[cat]
            local n=0
            for _,item in pairs(type(group)=="table" and group or {}) do
                if type(item)=="table" and (item.id==id or item.kind==id) then n=n+1 end
            end
            return n
        end
        local function stop(why)
            shopOn=false
            shopB.Text="AUTO BELI: OFF"
            shopInfo.Text=why
            say("Auto beli berhenti: "..why)
        end

        -- beli SATU barang; urut sesuai daftar
        local function buyOnce()
            local limit=tonumber(S.buyCount)
            local reserve=tonumber(S.buyKeep) or 0
            for _,word in ipairs(words("buyList")) do
                if (bought[word] or 0)<limit and (fails[word] or 0)<3 then
                    local cat,id,def=find(word)
                    if not cat then
                        fails[word]=3
                        say("Auto beli: \""..word.."\" tidak ditemukan")
                    else
                        local before,cash=have(cat,id),money()
                        local cost=tonumber(def.cost)
                        local bucksItem=def.currency_id==nil or def.currency_id=="bucks"
                        if reserve>0 and bucksItem then
                            if not cash then return stop("Uang tidak terbaca, batas sisa tidak bisa dijaga") end
                            if cash-(cost or 1)<reserve then return stop("Uang sudah di batas sisa ("..cash..")") end
                        end
                        local ok,res=pcall(function() return remote("ShopAPI/BuyItem"):InvokeServer(cat,id,{}) end)
                        task.wait(1.5)
                        local after,left=have(cat,id),money()
                        if ok and (after>before or (cash and left and left<cash)) then
                            bought[word]=(bought[word] or 0)+1
                            fails[word]=0
                            local msg="Beli: "..tostring(def.name or id).." ("..bought[word].."/"..limit..")"
                            say(msg)
                            shopInfo.Text=msg..(left and (" | sisa bucks "..left) or "")
                        else
                            fails[word]=(fails[word] or 0)+1
                            shopInfo.Text="Gagal beli "..word..(res~=nil and (": "..tostring(res)) or "")
                            say("Auto beli gagal: "..word.." "..tostring(res))
                        end
                    end
                    return
                end
            end
            stop("Selesai, atau semua sisa barang gagal dibeli")
        end

        local function shopLoop()
            if looping then return end
            looping=true
            task.spawn(function()
                while gui.Parent and shopOn do
                    if not atRunning and not mimicsBusy and gts()==nil then
                        local ok,e=pcall(buyOnce)
                        if not ok then stop(tostring(e)) end
                    end
                    task.wait(3)
                end
                looping=false
            end)
        end

        note("AUTO BELI",10,C.green,FT,18,24)
        note("Dibeli pakai uang dalam game dan tidak bisa dibatalkan. Nama bahasa Inggris, pisahkan koma.",36,nil,nil,nil,30)
        field("buyList","Nama pet / egg / box (Cracked Egg, Pet Egg)",14,72,522)
        field("buyCount","Jumlah per nama (wajib, misal 5)",14,108,258)
        field("buyKeep","Sisakan minimal bucks (kosong = 0)",278,108,258)
        shopB=btn("AUTO BELI: OFF",14,148,258,function()
            if shopOn then return stop("Dimatikan") end
            if #words("buyList")==0 then shopInfo.Text="Isi dulu nama barangnya" return end
            if (tonumber(S.buyCount) or 0)<1 then shopInfo.Text="Isi dulu jumlah per nama" return end
            shopOn,bought,fails=true,{},{}
            shopB.Text="AUTO BELI: ON"
            shopInfo.Text="Membeli..."
            shopLoop()
        end)
        btn("DAFTAR NAMA BARANG",278,148,258,function()
            local all=db()
            if not all then shopInfo.Text="Data barang tidak terbaca" return end
            local out={}
            for _,cat in ipairs({"pets","gifts"}) do
                for id,def in pairs(type(all[cat])=="table" and all[cat] or {}) do
                    if type(def)=="table" then
                        out[#out+1]=cat.." | "..tostring(def.name or id).." | "..tostring(id)
                            .." | harga "..tostring(def.cost or "?")
                    end
                end
            end
            table.sort(out)
            local ok=pcall(function() writefile("exaud_toko.txt",table.concat(out,"\n")) end)
            shopInfo.Text=ok and (#out.." nama ditulis ke exaud_toko.txt (folder workspace)") or "Gagal menulis file"
        end)
        shopInfo=note("",190,C.amber,FN,10,48)

        -- ---------- AUTO BUKA BOX ----------
        local openOn,opening=false,false
        local openB,openInfo
        local opened,openFail={},{}

        local function stillHave(cat,uid)
            local d=me()
            local group=d and d.inventory and d.inventory[cat]
            if type(group)~="table" then return true end -- tidak terbaca: jangan dianggap terbuka
            for key,item in pairs(group) do
                if key==uid or (type(item)=="table" and item.unique==uid) then return true end
            end
            return false
        end
        local function oneOf(cat,id)
            local d=me()
            local group=d and d.inventory and d.inventory[cat]
            for key,item in pairs(type(group)=="table" and group or {}) do
                if type(item)=="table" and (item.id==id or item.kind==id) then return item.unique or key end
            end
        end
        local function stopOpen(why)
            openOn=false
            openB.Text="AUTO BUKA BOX: OFF"
            openInfo.Text=why
            say("Auto buka box berhenti: "..why)
        end

        -- dialog "yakin ingin menggunakan <box>?" (bukan dialog beli atau teleport)
        local function useDialog(name)
            local pg2=LP:FindFirstChild("PlayerGui")
            for _,o in ipairs(pg2 and pg2:GetDescendants() or {}) do
                if (o:IsA("TextLabel") or o:IsA("TextButton")) and type(o.Text)=="string" then
                    local t=o.Text:lower()
                    if t:find(name,1,true) and (t:find("menggunakan",1,true) or t:find("use ",1,true)
                        or t:find("open",1,true) or t:find("buka",1,true)) and shownOnScreen(o,pg2) then
                        local ours=false
                        pcall(function() ours=o:IsDescendantOf(gui) end)
                        if not ours then return findButton("Yes")~=nil end
                    end
                end
            end
            return false
        end

        local function openOne(cat,id,def,uid)
            local name=tostring(def.name or id):lower()
            local okV,vim=pcall(function() return game:GetService("VirtualInputManager") end)
            if not okV then vim=nil end
            pcall(function() invoke("ToolAPI/Equip",uid,{}) end)
            task.wait(1.5)
            local function gone() return not stillHave(cat,uid) end
            local function confirm()
                if useDialog(name) then
                    press(vim,"Yes")
                    task.wait(3)
                end
                return gone()
            end
            local ways={
                -- pakai barang yang dipegang: ketuk layar, lalu Yes
                function()
                    pcall(function()
                        local v=workspace.CurrentCamera.ViewportSize
                        if vim then tap(vim,v.X*0.5,v.Y*0.4) end
                    end)
                    pcall(function() LP.Character:FindFirstChildOfClass("Tool"):Activate() end)
                end,
                function()
                    invoke("ToolAPI/ServerUseTool",uid,"START")
                    task.wait(0.5)
                    invoke("ToolAPI/ServerUseTool",uid,"END")
                end,
                function() remote("LootBoxAPI/ExchangeItemForReward"):InvokeServer(id,uid) end,
                function() remote("ShopAPI/OpenGift"):InvokeServer(uid) end,
            }
            local shown=root.Visible
            root.Visible=false -- supaya ketukan tidak kena jendela script
            local done=confirm()
            for _,way in ipairs(ways) do
                if done or not openOn then break end
                pcall(way)
                task.wait(1.5)
                done=confirm()
            end
            root.Visible=shown
            if done then
                -- tutup layar hadiah kalau ada
                for _,w in ipairs({"DONE","NICE!"}) do
                    if findButton(w) then press(vim,w) end
                end
            else
                pcall(function() invoke("ToolAPI/Unequip",uid,{}) end)
            end
            return done
        end

        local function openNext()
            local limit=tonumber(S.openCount)
            for _,word in ipairs(words("openList")) do
                if (opened[word] or 0)<limit and (openFail[word] or 0)<3 then
                    local cat,id,def=find(word)
                    local uid=cat and oneOf(cat,id)
                    if not uid then
                        openFail[word]=3
                        say("Auto buka box: \""..word.."\" "..(cat and "tidak ada di tas" or "tidak ditemukan"))
                    elseif openOne(cat,id,def,uid) then
                        opened[word]=(opened[word] or 0)+1
                        openFail[word]=0
                        local msg="Buka box: "..tostring(def.name or id).." ("..opened[word].."/"..limit..")"
                        say(msg)
                        openInfo.Text=msg
                    elseif openOn then
                        openFail[word]=(openFail[word] or 0)+1
                        openInfo.Text="Gagal membuka "..word
                        say("Auto buka box gagal: "..word)
                    end
                    return
                end
            end
            stopOpen("Selesai, box habis, atau gagal dibuka")
        end

        local function openLoop()
            if opening then return end
            opening=true
            task.spawn(function()
                while gui.Parent and openOn do
                    if not atRunning and not mimicsBusy and gts()==nil then
                        local ok,e=pcall(openNext)
                        if not ok then root.Visible=true stopOpen(tostring(e)) end
                    end
                    task.wait(3)
                end
                opening=false
            end)
        end

        note("AUTO BUKA BOX",248,C.green,FT,18,24)
        note("Box yang dibuka tidak bisa dikembalikan. Sisakan jumlahnya kalau mau disimpan untuk trade.",274,nil,nil,nil,30)
        field("openList","Nama box (Snow Globe Box)",14,310,522)
        field("openCount","Jumlah dibuka per nama (wajib)",14,346,258)
        openB=btn("AUTO BUKA BOX: OFF",278,346,258,function()
            if openOn then return stopOpen("Dimatikan") end
            if #words("openList")==0 then openInfo.Text="Isi dulu nama box-nya" return end
            if (tonumber(S.openCount) or 0)<1 then openInfo.Text="Isi dulu jumlah yang dibuka" return end
            openOn,opened,openFail=true,{},{}
            openB.Text="AUTO BUKA BOX: ON"
            openInfo.Text="Membuka..."
            openLoop()
        end)
        openInfo=note("",386,C.amber,FN,10,48)
        -- ---------- HADIAH DI BAWAH POHON NATAL (Pet Pen) ----------
        ;(function()
            if S.presents==nil then S.presents=true end
            local busy,nextTry,pinfo=false,0,nil
            local OPEN={"open","unwrap","buka"}
            local PLACE={"present","hadiah","tree","pohon","uplift","pet pen","petpen"}
            -- jangan pernah: menaruh hadiah ke pohon orang, membeli, atau Robux
            local NEVER={"place","give","put","taruh","beri","kirim","buy","beli","robux","unlock","send"}
            local function has(t,list)
                for _,w in ipairs(list) do if t:find(w,1,true) then return true end end
                return false
            end
            local function describe(pr)
                local t=""
                pcall(function() t=tostring(pr.ActionText).." "..tostring(pr.ObjectText) end)
                local full=""
                pcall(function() full=pr:GetFullName() end)
                return t:lower(),full:lower()
            end
            local function findPrompt()
                local _,_,hrp=body()
                local best,bestD,bestPos
                for _,o in ipairs(below(workspace)) do
                    pcall(function()
                        if not o:IsA("ProximityPrompt") or not o.Enabled then return end
                        local text_,full=describe(o)
                        if has(text_,NEVER) then return end
                        local about=has(text_,PLACE) or has(full,PLACE)
                        if not (about and (has(text_,OPEN) or has(full,{"present"}))) then return end
                        local p=at(o.Parent)
                        if p then
                            local d=(p-hrp.Position).Magnitude
                            if not bestD or d<bestD then best,bestD,bestPos=o,d,p end
                        end
                    end)
                end
                return best,bestPos
            end
            local function saved()
                local v=Config.care_spots.Tree
                if type(v)=="table" and type(v.abs)=="table" then
                    return Vector3.new(v.abs[1],v.abs[2],v.abs[3])
                end
            end
            local function teleport(to)
                local ch,hum,hrp=body()
                hum.Sit=false
                ch:PivotTo(CFrame.new(to))
                hrp.AssemblyLinearVelocity=Vector3.new(0,0,0)
                task.wait(2)
            end
            local function dump()
                local out={}
                pcall(function()
                    local _,_,hrp=body()
                    out[#out+1]="saya "..tostring(hrp.Position)
                    for _,o in ipairs(below(workspace)) do
                        pcall(function()
                            if #out<200 and o:IsA("ProximityPrompt") then
                                local text_,full=describe(o)
                                out[#out+1]="PROMPT "..full.." = "..text_
                            end
                        end)
                    end
                    for _,o in ipairs(below(LP:FindFirstChild("PlayerGui"))) do
                        pcall(function()
                            if #out<400 and o:IsA("TextLabel") and o.Text~="" and shownOnScreen(o,LP.PlayerGui) then
                                out[#out+1]="TEKS "..o:GetFullName().." = "..o.Text
                            end
                        end)
                    end
                end)
                local text_=table.concat(out,"\n")
                pcall(function() writefile("exaud_hadiah.txt",text_) end)
                if Farm.sendFile then pcall(Farm.sendFile,"exaud_hadiah.txt",text_) end
            end

            -- Di pohon ada 2 tombol tangan bertumpuk: yang BAWAH untuk hadiah.
            -- Kalau cuma satu (yang atas), jangan ditekan.
            local function lowerHand(list,w,h)
                local best,bestScore
                for _,a in ipairs(list) do
                    for _,b in ipairs(list) do
                        local dx,dy=math.abs(a.x-b.x),b.y-a.y
                        if dx<=w*0.06 and dy>=h*0.05 and dy<=h*0.35 then
                            local score=math.abs(b.x-w/2)+dx
                            if not bestScore or score<bestScore then best,bestScore=b,score end
                        end
                    end
                end
                return best
            end
            local function handButtons()
                local out={}
                local pg=LP:FindFirstChild("PlayerGui")
                local app=pg and pg:FindFirstChild("InteractionsApp")
                if not app then return out end
                local cam=workspace.CurrentCamera
                local inset=game:GetService("GuiService"):GetGuiInset()
                for _,o in ipairs(below(app)) do
                    pcall(function()
                        if o.Name~="TapButton" or not shownOnScreen(o,pg) then return end
                        local x,y
                        local board=o:FindFirstAncestorWhichIsA("BillboardGui")
                        if board then
                            local p=at(board.Adornee or board.Parent)
                            local v,on=cam:WorldToViewportPoint(p+board.StudsOffsetWorldSpace)
                            if not on then return end
                            x,y=v.X,v.Y
                        else
                            local c=o.AbsolutePosition+o.AbsoluteSize/2
                            x,y=c.X,c.Y+inset.Y
                        end
                        if o.AbsoluteSize.X<=0 or x<0 or y<0
                            or x>cam.ViewportSize.X or y>cam.ViewportSize.Y then return end
                        out[#out+1]={btn=o,x=x,y=y}
                    end)
                end
                return out
            end
            local function findHand()
                local size=workspace.CurrentCamera.ViewportSize
                return lowerHand(handButtons(),size.X,size.Y)
            end
            -- putar kamera sampai pohon dan kedua tombolnya kelihatan
            local function lookForHand()
                local hand=findHand()
                for k=0,3 do
                    if hand then break end
                    pcall(function()
                        local _,_,hrp=body()
                        local a=k*math.pi/2
                        local dir=Vector3.new(math.sin(a),0,math.cos(a))
                        workspace.CurrentCamera.CFrame=CFrame.lookAt(
                            hrp.Position-dir*16+Vector3.new(0,9,0),hrp.Position+Vector3.new(0,3,0))
                    end)
                    task.wait(1.2)
                    hand=findHand()
                end
                return hand
            end

            local function run(id,manual)
                local function going() return gui.Parent~=nil and (id==nil or alive(id)) end
                local spot_=saved()
                if spot_ then
                    if id then pcall(enter,id,"MainMap","Neighborhood/MainDoor") end
                    teleport(spot_+Vector3.new(0,3,0))
                end
                local okV,vim=pcall(function() return game:GetService("VirtualInputManager") end)
                if not okV then vim=nil end
                local opened_=0
                local shown=root.Visible
                for i=1,20 do
                    if not spot_ or not going() then break end
                    local hand=lookForHand()
                    if not hand then break end
                    root.Visible=false
                    pcall(function()
                        pressButton(vim,hand.btn)
                        task.wait(2)
                        -- sinyal tombol tidak mempan: sentuh layarnya
                        local again=findHand()
                        if vim and again then tap(vim,again.x,again.y) task.wait(2) end
                    end)
                    -- tutup layar hadiah
                    for _,word in ipairs({"Open","Thanks","DONE","NICE!","okay"}) do
                        if findButton(word) then press(vim,word) task.wait(1) end
                    end
                    root.Visible=shown
                    local left=findHand()
                    if left and left.btn==hand.btn then break end -- tidak bereaksi
                    opened_=opened_+1
                end
                root.Visible=shown
                if opened_>0 then
                    say("Hadiah: dibuka "..opened_.."x di bawah pohon")
                elseif manual or not spot_ then
                    say("Hadiah: tombol tidak ketemu. Berdiri di pohon Pet Pen, tekan SIMPAN POHON")
                    dump()
                else
                    say("Hadiah: tidak ada yang bisa dibuka")
                end
                return opened_
            end

            local function safe(id,manual)
                if busy or racing or recording then return end
                busy=true
                local ok,e=pcall(run,id,manual)
                busy=false
                root.Visible=true
                if not ok then
                    if tostring(e)=="STOP" then error("STOP",0) end
                    say("Hadiah: gagal, "..tostring(e))
                end
            end

            local idle=Farm.idle
            Farm.idle=function(id)
                if S.presents and tick()>=nextTry then
                    nextTry=tick()+1800
                    safe(id,false)
                end
                if idle then idle(id) end
            end

            note("HADIAH POHON NATAL",440,C.green,FT,18,24)
            local pb
            pb=btn("BUKA HADIAH: "..(S.presents and "ON" or "OFF"),14,468,170,function()
                S.presents=not S.presents
                nextTry=0
                pb.Text="BUKA HADIAH: "..(S.presents and "ON" or "OFF")
                scfg()
            end)
            btn("BUKA SEKARANG",190,468,170,function()
                task.spawn(function() pcall(safe,nil,true) end)
            end)
            btn("SIMPAN POHON",366,468,170,function()
                local ok,e=pcall(function()
                    local _,_,hrp=body()
                    local p=hrp.Position
                    Config.care_spots.Tree={abs={p.X,p.Y,p.Z}}
                    scfg()
                end)
                pinfo.Text=ok and "Titik pohon disimpan." or tostring(e)
            end)
            pinfo=note("",504,C.amber,FN,10,30)
        end)()

        -- ===== AUTO PETIR (Lightning Dimension): ambil Lightning in a Bottle, tukar di Bore =====
        ;(function()
            if S.petir==nil then S.petir=false end
            local skip,list,nextScan,got,nextTrade,pinfo={},{},0,0,0,nil
            local function at(o)
                local ok,p=pcall(function()
                    if o:IsA("BillboardGui") then o=o.Adornee or o.Parent end
                    if o:IsA("Attachment") then return o.WorldPosition end
                    if o:IsA("BasePart") then return o.Position end
                    return o:GetPivot().Position
                end)
                return ok and p or nil
            end
            -- tulisan game yang sedang tampil (tulisan script sendiri tidak dihitung)
            local function shown(word)
                local pg=LP:FindFirstChild("PlayerGui")
                if not pg then return nil end
                for _,o in ipairs(pg:GetDescendants()) do
                    if (o:IsA("TextLabel") or o:IsA("TextButton")) and shownOnScreen(o,pg)
                        and tostring(o.Text):lower():find(word,1,true) then
                        local ours=false
                        pcall(function() ours=o:IsDescendantOf(gui) end)
                        if not ours then return o end
                    end
                end
            end
            local function hands()
                local out={}
                local pg=LP:FindFirstChild("PlayerGui")
                local app=pg and pg:FindFirstChild("InteractionsApp")
                if not app then return out end
                for _,o in ipairs(app:GetDescendants()) do
                    if o.Name=="TapButton" and shownOnScreen(o,pg) then out[#out+1]=o end
                end
                return out
            end
            -- tombol tangan yang satu kelompok dengan tulisannya
            local function handOf(label)
                local node=label.Parent
                for _=1,5 do
                    if not node then return nil end
                    local found,n=nil,0
                    for _,o in ipairs(node:GetDescendants()) do
                        if o.Name=="TapButton" then found=o n=n+1 end
                    end
                    if n==1 then return found end
                    if n>1 then return nil end
                    node=node.Parent
                end
            end
            local function teleport(to)
                local ch,hum,hrp=body()
                hum.Sit=false
                ch:PivotTo(CFrame.new(to))
                hrp.AssemblyLinearVelocity=Vector3.new(0,0,0)
            end
            local function vimanager()
                local ok,v=pcall(function() return game:GetService("VirtualInputManager") end)
                return ok and v or nil
            end
            local function scan()
                if tick()<nextScan then return end
                nextScan=tick()+10
                list={}
                for _,o in ipairs(workspace:GetDescendants()) do
                    if (o:IsA("Model") or o:IsA("BasePart")) and o.Name:lower():find("bottle",1,true)
                        and not (o.Parent and o.Parent.Name:lower():find("bottle",1,true)) then
                        local p=at(o)
                        if p and #list<200 then list[#list+1]={obj=o,pos=p} end
                    end
                end
            end
            local function pickUp(vim)
                -- "Lightning in a Bottle: 3" adalah layar tukar, bukan botol di tanah
                local label=shown("lightning in a bottle")
                if not label or label.Text:find(":",1,true) then return false end
                local hand=handOf(label)
                if not hand then return false end
                local visible=root.Visible
                root.Visible=false
                pressButton(vim,hand)
                task.wait(1.2)
                root.Visible=visible
                got=got+1
                say("Petir: ambil botol petir ("..got..")")
                return true
            end
            local function trade(id,vim)
                local spot=Config.care_spots.Petir
                if type(spot)~="table" or type(spot.abs)~="table" then return end
                if got<3 and tick()<nextTrade then return end
                nextTrade=tick()+120
                teleport(Vector3.new(spot.abs[1],spot.abs[2],spot.abs[3]))
                pause(id,2)
                local _,_,hrp=body()
                local best,bestD
                for _,o in ipairs(hands()) do
                    local board=o:FindFirstAncestorWhichIsA("BillboardGui")
                    local p=board and at(board)
                    local d=p and (p-hrp.Position).Magnitude
                    if d and d<25 and (not bestD or d<bestD) then best,bestD=o,d end
                end
                if not best then say("Petir: tombol penukaran tidak ada di titik simpan") return end
                local visible=root.Visible
                root.Visible=false
                pressButton(vim,best)
                task.wait(2)
                local label=shown("lightning in a bottle:")
                if label then
                    local n=tonumber(label.Text:match(":%s*(%d+)")) or 0
                    if n>=3 and findButton("Trade") then
                        press(vim,"Trade")
                        got=0
                        say("Petir: tukar 3 botol petir")
                    else
                        press(vim,"Cancel")
                        say("Petir: botol petir baru "..n..", belum cukup")
                    end
                    task.wait(1.5)
                else
                    say("Petir: layar tukar tidak muncul")
                end
                root.Visible=visible
            end
            local function spotOf(key)
                local v=Config.care_spots[key]
                if type(v)=="table" and type(v.abs)=="table" then
                    return Vector3.new(v.abs[1],v.abs[2],v.abs[3])
                end
            end
            -- daftar botol di tas: "fork in a bottle" atau "lightning in a bottle"
            local function carried(word)
                local out={}
                local ok,bag=pcall(readInventory)
                if not ok then return out end
                for raw,items in pairs(bag) do
                    if canonCat(raw)=="toys" and type(items)=="table" then
                        for uid,item in pairs(items) do
                            if type(uid)=="string" and type(item)=="table" and type(item.id)=="string" then
                                local def=itemDef(raw,"toys",item.id) or {}
                                local name=(tostring(def.name or "").." "..item.id):lower():gsub("_"," ")
                                if name:find(word,1,true) then out[#out+1]=uid end
                            end
                        end
                    end
                end
                table.sort(out)
                return out
            end
            local placeWay,placeWait,takeWait,portalWait,placed=nil,0,0,0,0
            -- cara menaruh botol belum diketahui pasti: dicoba satu per satu, yang berhasil diingat
            local function place(id,vim)
                local field=spotOf("PetirTaruh")
                if not field or tick()<placeWait then return end
                local forks=carried("fork in a bottle")
                if #forks==0 then return end
                local ways={
                    {"pakai tool",function() LP.Character:FindFirstChildOfClass("Tool"):Activate() end},
                    {"ServerUseTool",function(uid)
                        invoke("ToolAPI/ServerUseTool",uid,"START")
                        task.wait(0.5)
                        invoke("ToolAPI/ServerUseTool",uid,"END")
                    end},
                    {"ketuk layar",function()
                        local v=workspace.CurrentCamera.ViewportSize
                        if vim then tap(vim,v.X*0.5,v.Y*0.65) end
                    end},
                }
                for i=1,math.min(#forks,5) do
                    if not alive(id) then break end
                    local uid=forks[i]
                    teleport(field+Vector3.new(((i-1)%3-1)*6,3,math.floor((i-1)/3)*6))
                    pause(id,1)
                    invoke("ToolAPI/Equip",uid,{})
                    pause(id,1.5)
                    local function gone()
                        for _,u in ipairs(carried("fork in a bottle")) do if u==uid then return false end end
                        return true
                    end
                    local order=placeWay and {placeWay} or {1,2,3}
                    local done=false
                    for _,n in ipairs(order) do
                        local visible=root.Visible
                        root.Visible=false
                        pcall(ways[n][2],uid)
                        task.wait(1.5)
                        root.Visible=visible
                        if gone() then
                            done=true
                            placed=placed+1
                            if placeWay~=n then placeWay=n say("Petir: cara menaruh yang berhasil: "..ways[n][1]) end
                            say("Petir: botol garpu ditaruh")
                            break
                        end
                    end
                    pcall(function() invoke("ToolAPI/Unequip",uid,{}) end)
                    if not done then
                        placeWay=nil
                        placeWait=tick()+120
                        say("Petir: botol garpu belum bisa ditaruh otomatis (kirim video cara menaruhnya)")
                        break
                    end
                end
            end
            local function takeForks(id,vim)
                local pile=spotOf("PetirGarpu")
                if not pile or not spotOf("PetirTaruh") or tick()<takeWait then return end
                if #carried("fork in a bottle")>0 then return end
                takeWait=tick()+90
                teleport(pile)
                pause(id,2)
                for i=1,5 do
                    local label=shown("pick up fork")
                    local hand=label and handOf(label)
                    if not hand then break end
                    pressButton(vim,hand)
                    pause(id,1.2)
                    if #carried("fork in a bottle")>=5 then break end
                end
                say("Petir: botol garpu di tas "..#carried("fork in a bottle"))
            end

            local function run(id)
                local vim=vimanager()
                if shown("lightning dimension") and shown("teleport") and findButton("Yes") then
                    press(vim,"Yes")
                    say("Petir: masuk Lightning Dimension")
                    nextScan=0
                    pause(id,6)
                    return
                end
                scan()
                if #list==0 then
                    -- di luar dimensi: datangi portal supaya pertanyaan teleport muncul
                    local portal=spotOf("PetirPortal")
                    if portal and tick()>=portalWait then
                        portalWait=tick()+60
                        teleport(portal)
                        nextScan=0
                        say("Petir: menuju portal")
                        pause(id,3)
                    end
                    return
                end
                pickUp(vim)
                local tried=0
                for _,b in ipairs(list) do
                    if tried>=6 or not alive(id) then break end
                    local key=b.obj
                    if b.obj.Parent and (skip[key] or 0)<tick() then
                        tried=tried+1
                        teleport((at(b.obj) or b.pos)+Vector3.new(0,3,3))
                        pause(id,1)
                        -- bukan botol petir (garpu / botol kosong): jangan disentuh dulu
                        if not pickUp(vim) then skip[key]=tick()+45 end
                    end
                end
                got=math.max(got,#carried("lightning in a bottle"))
                trade(id,vim)
                takeForks(id,vim)
                place(id,vim)
            end

            local idle=Farm.idle
            Farm.idle=function(id)
                if S.petir then
                    local shownBefore=root.Visible
                    local ok,e=pcall(run,id)
                    root.Visible=shownBefore
                    if not ok then
                        if tostring(e)=="STOP" then error("STOP",0) end
                        say("Petir: gagal, "..tostring(e))
                    end
                end
                if idle then idle(id) end
            end

            local before=fp
            fp=page("petir","PETIR","")
            navs.petir.LayoutOrder=3
            note("AUTO PETIR",12,C.green,FT,18,24)
            local b
            b=btn("AUTO PETIR: "..(S.petir and "ON" or "OFF"),14,44,250,function()
                S.petir=not S.petir
                nextScan=0
                b.Text="AUTO PETIR: "..(S.petir and "ON" or "OFF")
                scfg()
            end)
            btn("SIMPAN PENUKARAN PETIR",278,44,258,function()
                local ok,e=pcall(function()
                    local _,_,hrp=body()
                    local p=hrp.Position
                    Config.care_spots.Petir={abs={p.X,p.Y,p.Z}}
                    scfg()
                end)
                pinfo.Text=ok and "Titik penukaran disimpan. Botol petir akan ditukar di sini." or tostring(e)
            end)
            pinfo=note("Jalan saat Auto Care aktif dan tidak ada need. Berdiri di depan umpan yang diinginkan, lalu simpan titik penukaran. Tanpa titik, botol hanya dikumpulkan.",86,C.amber,FN,11,60)
            for i,v in ipairs({{"PetirPortal","SIMPAN PORTAL PETIR"},{"PetirGarpu","SIMPAN AMBIL GARPU"},
                {"PetirTaruh","SIMPAN TARUH GARPU"}}) do
                btn(v[2],14+(i-1)*176,156,170,function()
                    local ok,e=pcall(function()
                        local _,_,hrp=body()
                        local p=hrp.Position
                        Config.care_spots[v[1]]={abs={p.X,p.Y,p.Z}}
                        scfg()
                    end)
                    pinfo.Text=ok and (v[2]:sub(8)..": titik disimpan.") or tostring(e)
                end)
            end
            fp=before
        end)()

        -- ===== PINDAI EVENT: hanya membaca isi game, tidak menekan apa pun =====
        ;(function()
            local sinfo
            local function clean(t)
                return (tostring(t):gsub("<[^>]->",""):gsub("%s+"," "))
            end
            local function scan()
                local out,seen={},{}
                local function head(t) out[#out+1]="" out[#out+1]="== "..t end
                local function add(t)
                    if #out<6000 and not seen[t] then seen[t]=true out[#out+1]=t end
                end
                local function path(o)
                    local t,node={},o
                    for _=1,7 do
                        if not node or node==game then break end
                        table.insert(t,1,node.Name)
                        node=node.Parent
                    end
                    return table.concat(t,"/")
                end
                local function part(title,fn)
                    head(title)
                    local ok,e=pcall(fn)
                    if not ok then add("(gagal dibaca: "..tostring(e)..")") end
                    task.wait()
                end
                out[1]="EXAUD PINDAI EVENT "..os.date("%Y-%m-%d %H:%M")
                part("PET / TELUR / HADIAH EVENT (InventoryDB)",function()
                    if not InventoryDB then InventoryDB=lm("InventoryDB") end
                    local list={}
                    for cat,group in pairs(InventoryDB) do
                        if type(group)=="table" then
                            for id,def in pairs(group) do
                                if type(def)=="table" then
                                    local cur=tostring(def.currency_id or def.currency or "")
                                    local low=tostring(id):lower()
                                    if low:find("2026",1,true) or (cur~="" and cur~="bucks") then
                                        list[#list+1]=tostring(cat).." | "..tostring(def.name or id).." | "..tostring(id)
                                            .." | "..tostring(def.rarity or "-").." | "..tostring(def.cost or "-").." "..cur
                                    end
                                end
                            end
                        end
                    end
                    table.sort(list)
                    for _,l in ipairs(list) do add(l) end
                end)
                part("NEED PET (data game)",function()
                    local d=me()
                    local seenT={}
                    local function walk(t,key,depth)
                        if depth>5 or seenT[t] then return end
                        seenT[t]=true
                        for k,v in pairs(t) do
                            if type(v)=="table" then walk(v,key.."."..tostring(k),depth+1)
                            elseif k=="kind" or k=="ailment" or k=="ailment_type" or k=="progress" then
                                add(key.."."..tostring(k).." = "..tostring(v))
                            end
                        end
                    end
                    if d and type(d.ailments_manager)=="table" then walk(d.ailments_manager,"ailments_manager",0) end
                    if d then
                        local keys={}
                        for k in pairs(d) do keys[#keys+1]=tostring(k) end
                        table.sort(keys)
                        add("kelompok data: "..table.concat(keys,", "))
                    end
                end)
                part("TULISAN & TOMBOL DI LAYAR",function()
                    for _,o in ipairs(LP.PlayerGui:GetDescendants()) do
                        local isText=o:IsA("TextLabel") or o:IsA("TextButton")
                        if (isText or o:IsA("GuiButton")) and shownOnScreen(o,LP.PlayerGui)
                            and not path(o):lower():find("exaud",1,true) then
                            local txt=isText and clean(o.Text) or ""
                            add(path(o)..(txt~="" and (" : "..txt) or ""))
                        end
                    end
                end)
                part("DAFTAR MENU (ScreenGui)",function()
                    local names={}
                    for _,o in ipairs(LP.PlayerGui:GetChildren()) do names[#names+1]=o.Name end
                    table.sort(names)
                    for _,n in ipairs(names) do add(n) end
                end)
                part("PAPAN TULISAN DI DUNIA",function()
                    for _,o in ipairs(workspace:GetDescendants()) do
                        if o:IsA("TextLabel") then
                            local t=clean(o.Text)
                            if #t>2 and #t<90 then add(t.."  ["..path(o).."]") end
                        end
                    end
                end)
                part("PROMPT INTERAKSI",function()
                    for _,o in ipairs(workspace:GetDescendants()) do
                        if o:IsA("ProximityPrompt") then
                            add(clean(o.ActionText).." | "..clean(o.ObjectText).."  ["..path(o).."]")
                        end
                    end
                end)
                part("ISI MAP",function()
                    for _,n in ipairs({"Interiors","StaticMap","HouseInteriors"}) do
                        local f=workspace:FindFirstChild(n)
                        if f then for _,c in ipairs(f:GetChildren()) do add(n.."/"..c.Name) end end
                    end
                    for _,c in ipairs(workspace:GetChildren()) do add("workspace/"..c.Name) end
                end)
                part("PERINTAH GAME (nama remote)",function()
                    local api=game:GetService("ReplicatedStorage"):FindFirstChild("API")
                    if not api then add("folder API tidak ada") return end
                    local names={}
                    for _,c in ipairs(api:GetChildren()) do names[#names+1]=c.Name end
                    table.sort(names)
                    for _,n in ipairs(names) do add(n) end
                end)
                writefile("exaud_scan.txt",table.concat(out,"\n"))
                return #out
            end
            local busy=false
            local function run()
                if busy then return end
                busy=true
                sinfo.Text="Memindai..."
                local ok,r=pcall(scan)
                sinfo.Text=ok and (r.." baris ditulis ke exaud_scan.txt (folder workspace)")
                    or ("Gagal memindai: "..tostring(r))
                say("Pindai event: "..(ok and "selesai, exaud_scan.txt" or tostring(r)))
                busy=false
            end
            btn("PINDAI EVENT",14,540,258,function() task.spawn(run) end)
            sinfo=note("Catat event, pet & menu game ke exaud_scan.txt",576,C.amber,FN,10,28)
        end)()

        fp=farmPage

        if tostring(S.report or ""):match("^%s*%d+%s*$") then S.report="" scfg() end
        if S.hookOn and validUrl() then
            task.spawn(function()
                task.wait(10)
                if gui.Parent and not hookOn then setHook(true) end
            end)
        end
    end)()


    -- ---------- AUTO MULAI: rejoin, masuk game, nyalakan semua ----------
    ;(function()
        local S=Config.farm
        -- script sendiri yang menunggu tombol Play, jadi loader cukup memuatnya
        local LOADER=[[
repeat task.wait(1) until game:IsLoaded()
local g=(getgenv and getgenv()) or _G
if g.EXAUD_JOB==game.JobId then return end
g.EXAUD_JOB=game.JobId
loadstring(game:HttpGet("https://raw.githubusercontent.com/javierghali/exauddd/main/exaud-web.lua"))()
]]
        Farm.LOADER=LOADER
        -- jalankan lagi otomatis setelah pindah server / rejoin
        pcall(function()
            local queue=queue_on_teleport or queueonteleport or (syn and syn.queue_on_teleport)
            if queue and S.autostart then queue(LOADER) end
        end)
        -- terputus: coba masuk lagi (273 = login di perangkat lain, dibiarkan)
        pcall(function()
            local gs=game:GetService("GuiService")
            local busy=false
            gs.ErrorMessageChanged:Connect(function()
                if busy or not S.autostart or not gui.Parent then return end
                local code,msg
                pcall(function() code=gs:GetErrorCode().Value end)
                pcall(function() msg=gs:GetErrorMessage() end)
                if code==273 or not msg or msg=="" then return end
                busy=true
                task.spawn(function()
                    for i=1,5 do
                        task.wait(15)
                        if not S.autostart then break end
                        say("Terputus, rejoin ("..i.."/5)")
                        pcall(function() game:GetService("TeleportService"):Teleport(game.PlaceId,LP) end)
                    end
                    busy=false
                end)
            end)
        end)

        -- lewati layar awal: Play, pilih peran, tempat mulai, hadiah harian
        -- tombol layar awal: kalau satu cara tidak mempan, giliran cara berikutnya
        local function pushStart(vim,word,try)
            local btn=findButton(word)
            if not btn then return false end
            local way=(try-1)%3+1
            if way>1 and vim then
                local ok=pcall(function()
                    if way==2 then
                        -- sentuhan asli di tengah tombol
                        local p=btn.AbsolutePosition+btn.AbsoluteSize/2
                        local inset=game:GetService("GuiService"):GetGuiInset()
                        tap(vim,p.X,p.Y+inset.Y)
                    else
                        -- pilih tombolnya lalu tekan Enter
                        local gs=game:GetService("GuiService")
                        gs.SelectedObject=btn
                        task.wait(0.1)
                        vim:SendKeyEvent(true,Enum.KeyCode.Return,false,game)
                        task.wait(0.1)
                        vim:SendKeyEvent(false,Enum.KeyCode.Return,false,game)
                        gs.SelectedObject=nil
                    end
                end)
                if ok then return true end
            end
            return press(vim,word)
        end

        local function enterGame()
            local okV,vim=pcall(function() return game:GetService("VirtualInputManager") end)
            if not okV then vim=nil end
            local deadline,calm,tries=tick()+600,0,{}
            while gui.Parent and S.autostart and tick()<deadline do
                local pressed=false
                for _,word in ipairs({"Play","Play!","Enter","Masuk","Claim!","Adoption Island"}) do
                    if findButton(word) then
                        -- jendela script disembunyikan supaya tidak menutupi tombol
                        local visible=root.Visible
                        root.Visible=false
                        tries[word]=(tries[word] or 0)+1
                        local done_=pushStart(vim,word,tries[word])
                        root.Visible=visible
                        if done_ then
                            say("Auto mulai: tekan "..word.." (cara "..((tries[word]-1)%3+1)..")")
                            pcall(function() writefile("exaud_masuk.txt",word.." ditekan "..tries[word].."x") end)
                            pressed=true
                            break
                        end
                    end
                end
                if not pressed and findButton("Parent") and findButton("Baby") then
                    pressed=press(vim,"Parent")
                end
                local ready=false
                pcall(function() ready=me()~=nil and body()~=nil end)
                calm=(ready and not pressed) and calm+1 or 0
                if calm>=5 then return true end
                task.wait(2)
            end
            return false
        end

        -- nyalakan yang masih mati
        local function turnOn()
            for _,label in ipairs({"START AUTO CARE","PET PEN AUTO: OFF","AUTO EVENT: OFF","AUTO MINIGAME: OFF",
                "BALAP 10 MENIT: OFF",S.fuseAuto and "AUTO FUSE: OFF" or nil}) do
                local c=Farm.clicks and Farm.clicks[label]
                if c and c.b.Text==label then
                    local ok,e=pcall(c.fn)
                    if not ok then say("Auto mulai gagal ("..label.."): "..tostring(e)) end
                    task.wait(1.5)
                end
            end
            say("Auto mulai: semua fitur menyala (termasuk balap)")
        end

        local starting=false
        Farm.autoRun=function()
            if starting then return end
            starting=true
            task.spawn(function()
                say("Auto mulai: aktif, mencari tombol Play")
                task.wait(3)
                local passed=false
                -- layar awal diurus terpisah supaya fitur tidak ikut tertahan
                task.spawn(function()
                    local ok,r=pcall(enterGame)
                    if not ok then say("Auto mulai error: "..tostring(r)) end
                    passed=true
                end)
                for i=1,30 do
                    if passed or not S.autostart then break end
                    task.wait(1)
                end
                if S.autostart and gui.Parent then
                    local ok,e=pcall(turnOn)
                    if not ok then say("Auto mulai error: "..tostring(e)) end
                end
                starting=false
            end)
        end
        if S.autostart then Farm.autoRun() else say("Auto mulai: OFF") end
    end)()

    -- ---------- KONTROL WEB: pengaturan dari control.html ----------
    ;(function()
        local URL="https://nzcnrainwijanjehiuqp.supabase.co/rest/v1/rpc/farm_sync"
        local APIKEY="sb_publishable_EhX6VaGJYoPzZVkHfUXl2w_TnZo8HS4" -- kunci publik web
        local S=Config.farm
        -- kunci perangkat disimpan di HP ini saja, tidak ada di script
        local function deviceKey()
            local ok,v=pcall(function() return readfile("exaud_web.txt") end)
            v=ok and type(v)=="string" and v:match("%x+%-%x+%-%x+%-%x+%-%x+")
            return v or nil
        end
        local function save() pcall(scfg) end
        -- ON/OFF: nama di web -> awal tulisan tombol
        local TOGGLES={
            {"care","START AUTO CARE"},{"petpen","PET PEN AUTO: "},{"event","AUTO EVENT: "},
            {"minigame","AUTO MINIGAME: "},{"rink","BALAP 10 MENIT: "},{"presents","BUKA HADIAH: "},
            {"petir","AUTO PETIR: "},{"agepot","AGE POTION: "},{"fuse","AUTO FUSE: "},{"automulai","AUTO MULAI: "}
        }
        local TEXTS={"pets","eggs","pen","never","peneggs","age","nofuse","report",
            "buyList","buyCount","buyKeep","openList","openCount"}
        local function click(prefix)
            for label,c in pairs(Farm.clicks or {}) do
                if label:sub(1,#prefix)==prefix then return c end
            end
        end
        local function isOn(c,id)
            if id=="care" then return c.b.Text=="STOP" end
            return c.b.Text:sub(-2)=="ON"
        end
        local function press_(c,name)
            task.spawn(function()
                local ok,e=pcall(c.fn)
                if not ok then say("Web: "..name.." gagal, "..tostring(e)) end
            end)
        end
        local function apply(cfg)
            for _,key in ipairs(TEXTS) do
                local v=cfg[key]
                if type(v)=="string" and v~="" and #v<500 then
                    if v=="-" then v="" end
                    if tostring(S[key] or "")~=v then
                        S[key]=v
                        if Farm.fields and Farm.fields[key] then Farm.fields[key].Text=v end
                        save()
                        say("Web: "..key.." = "..v)
                    end
                end
            end
            if (cfg.mode=="PET" or cfg.mode=="EGG") and S.mode~=cfg.mode then
                local c=click("MODE FARM: ")
                if c then press_(c,"mode") end
            end
            for _,t in ipairs(TOGGLES) do
                local want=cfg[t[1]]
                if want=="on" or want=="off" then
                    local c=click(t[2])
                    if c and isOn(c,t[1])~=(want=="on") then
                        say("Web: "..t[1].." "..want)
                        press_(c,t[1])
                        task.wait(1)
                    end
                end
            end
            -- beli & buka box TIDAK bisa dibatalkan: hanya sekali per tekan tombol di web
            for _,act in ipairs({{"buyRun","webBuy","AUTO BELI: "},{"openRun","webOpen","AUTO BUKA BOX: "}}) do
                local id=tonumber(cfg[act[1]])
                if id and id~=S[act[2]] then
                    S[act[2]]=id
                    save()
                    local c=click(act[3])
                    if c and id>0 and not isOn(c) then say("Web: jalankan "..act[3]:sub(1,-3)) press_(c,act[1])
                    elseif c and id<0 and isOn(c) then say("Web: hentikan "..act[3]:sub(1,-3)) press_(c,act[1]) end
                end
            end
        end
        local farmActions={
            event_scan="SCAN EVENT",shop_catalog="DAFTAR NAMA BARANG",event_inspect="PINDAI EVENT",
            webhook_toggle="WEBHOOK: ",language_toggle="TEKS INGGRIS: ",
            save_race="SIMPAN START (di depan NPC)",record_route="REKAM RUTE",
            save_tree="SIMPAN POHON",save_petir="SIMPAN PENUKARAN PETIR",save_petir_portal="SIMPAN PORTAL PETIR",
            save_petir_garpu="SIMPAN AMBIL GARPU",save_petir_taruh="SIMPAN TARUH GARPU",race_now="BALAP SEKARANG",present_now="BUKA SEKARANG",save_camping="SAVE CAMPING",save_playground="SAVE PLAYGROUND",
            save_pool="SAVE POOL PARTY",save_beach="SAVE BEACH PARTY",save_cafe="SAVE CAT CAFE"
        }
        -- penerima mendatangi server pengirim (kedua HP terdaftar di akun web yang sama)
        WebTools.actions.join_server=function(p)
            local place,job=tonumber(p.place),tostring(p.job or "")
            if place~=game.PlaceId then error("Game pengirim berbeda",0) end
            if #job<30 or #job>40 or not job:match("^[%x%-]+$") then error("ID server tidak valid",0) end
            if job==game.JobId then return end
            local queue=queue_on_teleport or queueonteleport or (syn and syn.queue_on_teleport)
            if queue and Farm.LOADER then pcall(queue,Farm.LOADER) end
            say("Web: pindah ke server pengirim")
            task.delay(3,function()
                local ok,e=pcall(function()
                    game:GetService("TeleportService"):TeleportToPlaceInstance(place,job,LP)
                end)
                if not ok then say("Pindah server gagal: "..tostring(e)) end
            end)
        end
        local function applyTool(cmd)
            if type(cmd)~="table" or type(cmd.id)~="string" or #cmd.id>65 or #cmd.id<8 or cmd.id==S.webToolLastId then return end
            local issued=tonumber(cmd.issued)
            if not issued or math.abs(os.time()-issued)>180 then return end
            local action=cmd.action
            if type(action)~="string" then return end
            local fn=WebTools.actions[action]
            if not fn and farmActions[action] then
                local c=click(farmActions[action])
                if c then fn=c.fn end
            end
            if not fn then return end
            S.webToolLastId=cmd.id save()
            WebTools.result={id=cmd.id,action=action,state="running"}
            task.spawn(function()
                local ok,e=pcall(fn,type(cmd.payload)=="table" and cmd.payload or {})
                WebTools.result={id=cmd.id,action=action,state=ok and "done" or "error",message=ok and "Perintah diterima GUI" or tostring(e):sub(1,200)}
                say("Web Tools: "..action.." "..(ok and "diterima" or "gagal"))
            end)
        end
        local function status()
            local out={versi=VERSION,akun=LP.Name,jam=os.date("%H:%M:%S"),tombol={},log={}}
            local d=me()
            if d then out.bucks=d.money out.gingerbread=d.gingerbread_2026 end
            for _,t in ipairs(TOGGLES) do
                local c=click(t[2])
                if c then out.tombol[t[1]]=isOn(c,t[1]) end
            end
            for i=1,math.min(#logs,8) do out.log[i]=tostring(logs[i]):sub(1,160) end
            out.server={place=game.PlaceId,job=tostring(game.JobId)}
            -- sesudah pindah server, perintah terakhir dianggap selesai
            local last=WebTools.result or (S.webToolLastId and {id=S.webToolLastId,state="done"})
            out.tools={api=1,actions={},result=last,views={}}
            for k in pairs(WebTools.actions) do out.tools.actions[k]=true end
            for k,prefix in pairs(farmActions) do if click(prefix) then out.tools.actions[k]=true end end
            for k,fn in pairs(WebTools.views) do local ok,v=pcall(fn) if ok then out.tools.views[k]=v end end
            local HS=game:GetService("HttpService")
            -- batas server 8000 (dihitung dalam bentuk database); lewat batas = seluruh laporan dibuang
            local function size()
                local ok,text=pcall(function() return HS:JSONEncode(out) end)
                if not ok then return math.huge end
                return #text+select(2,text:gsub("[,:]",""))
            end
            local views=out.tools.views
            if size()>7600 and views.pets then views.pets.rows={} end
            while size()>7600 and #out.log>2 do table.remove(out.log) end
            if size()>7600 then
                for name in pairs(views) do if name~="trade" and name~="monitor" and name~="hub" then views[name]=nil end end
            end
            if WebTools.chunk then
                local good,inv=pcall(WebTools.chunk,7600-size())
                if good and inv then
                    views.inventory=inv
                    if size()>7900 then views.inventory=nil end
                end
            end
            return out
        end
        local function sync(key)
            local HS=game:GetService("HttpService")
            local send=(syn and syn.request) or (http and http.request) or http_request or request
            if not send then error("executor tidak punya request()",0) end
            local res=send({Url=URL,Method="POST",
                Headers={["apikey"]=APIKEY,["Content-Type"]="application/json"},
                Body=HS:JSONEncode({p_key=key,p_status=status()})})
            local code=res and (res.StatusCode or res.status_code)
            if code~=200 then error("server menjawab "..tostring(code),0) end
            local cfg=HS:JSONDecode(res.Body or res.body)
            if type(cfg)~="table" then error("kunci perangkat tidak dikenal",0) end
            apply(cfg)
            applyTool(cfg.webToolCommand)
        end
        task.spawn(function()
            task.wait(60) -- biarkan auto mulai selesai dulu
            local last
            while gui.Parent do
                local key=deviceKey()
                if key then
                    local ok,e=pcall(sync,key)
                    local now=ok and "tersambung" or tostring(e)
                    if now~=last then last=now say("Web: "..now) end
                end
                task.wait(10)
            end
        end)
    end)()

end)
if not okCare then logcrash("Auto Care: "..tostring(errCare)) end
end

WebTools.actions.ui_opacity=function(p)
    local n=tonumber(p.value)
    if not n or n<20 or n>100 then error("Opacity harus 20–100",0) end
    setOp(n/100) fil.Size=UDim2.fromScale(n/100,1) knb.Position=UDim2.new(n/100,-12,0.5,-6) scfg()
end
WebTools.actions.ui_sound=function(p)
    if p.value~="on" and p.value~="off" then error("Nilai tidak valid",0) end
    Config.notify_sound=p.value=="on"
    snB.Text=Config.notify_sound and "ON" or "OFF"
    snB.BackgroundColor3=Config.notify_sound and C.green or C.muted scfg()
end
WebTools.actions.ui_grid=function(p)
    if p.value~="normal" and p.value~="compact" then error("Ukuran tidak valid",0) end
    local compact=p.value=="compact"
    gdB.Text=compact and "COMPACT" or "NORMAL"
    for _,pg in pairs(pages) do
        for _,ch in ipairs(pg:GetDescendants()) do
            if ch:IsA("UIGridLayout") and ch.Parent:IsA("ScrollingFrame") then
                ch.CellSize=compact and UDim2.fromOffset(62,72) or UDim2.fromOffset(76,86)
            end
        end
    end
    Config.grid_density=p.value scfg()
end
WebTools.actions.ui_rejoin=function()
    if atRunning or autoWorkerActive or petWork or trBusy or instAdding then error("Selesaikan aktivitas dahulu",0) end
    TPS:Teleport(game.PlaceId,LP)
end
WebTools.actions.trade_scan=function()
    if atRunning or autoWorkerActive or petWork or trBusy or instAdding then error("Trade / Pet Tools sedang berjalan",0) end
    trGrid.refresh() atGrid.refresh()
end
WebTools.actions.trade_clear=function()
    if atRunning or autoWorkerActive or petWork or trBusy or instAdding then error("Trade / Pet Tools sedang berjalan",0) end
    trGrid.clear() atGrid.clear()
end
WebTools.actions.trade_stop=function() atRunning=false end
local function webTarget(p)
    local target=atPl.get()
    if #Allow.names()>0 then
        target=nil
        for _,plr in ipairs(Allow.online()) do if plr.Name==p.target then target=plr end end
        if not target then error("Username itu tidak ada di daftar atau tidak di server",0) end
    else
        if not target or not target.Parent then error("Pilih target dulu di HP (halaman AUTO TRADE)",0) end
        if p.target~=target.Name then error("Target di HP berubah. Cek lagi.",0) end
    end
    return target
end
-- ===== TRADE HUB: aturan item dihitung di HP =====
local function hubMatch(rules)
    if type(rules)~="table" or #rules<1 or #rules>30 then error("Isi 1 sampai 30 aturan item",0) end
    local props={}
    for _,group in pairs((readInventory())) do
        if type(group)=="table" then
            for u,item in pairs(group) do
                if type(item)=="table" then
                    local id=type(u)=="string" and u or item.unique or item.unique_id
                    if id then props[id]=type(item.properties)=="table" and item.properties or {} end
                end
            end
        end
    end
    local function has(list,value)
        if type(list)~="table" or #list==0 then return true end
        for _,x in ipairs(list) do if x==value then return true end end
        return false
    end
    local function flag(want,value)
        return want=="only" and value or want=="never" and not value or (want~="only" and want~="never")
    end
    local function fits(rule,st,p)
        if tostring(rule.group or "")~="" and rule.group~=st.category then return false end
        local name=tostring(rule.name or ""):lower()
        if name~="" and name~=tostring(st.name):lower() then return false end
        if st.category~="pets" then
            -- varian / umur / fly / ride hanya berlaku untuk pet
            return (type(rule.variants)~="table" or #rule.variants==0) and (type(rule.ages)~="table" or #rule.ages==0)
                and rule.fly~="only" and rule.ride~="only"
        end
        local variant=p.mega_neon and "mega" or p.neon and "neon" or "normal"
        return has(rule.variants,variant) and has(rule.ages,tonumber(p.age) or 1)
            and flag(rule.fly,not not p.flyable) and flag(rule.ride,not not p.rideable)
    end
    local stacks=build_stacks({})
    local keys={}
    for key in pairs(stacks) do keys[#keys+1]=key end
    table.sort(keys)
    local out,count,kept={},{},{}
    for _,key in ipairs(keys) do
        local st=stacks[key]
        local uniques={}
        for _,u in ipairs(st.uniques) do uniques[#uniques+1]=u end
        table.sort(uniques)
        for _,u in ipairs(uniques) do
            -- aturan pertama yang cocok yang dipakai, supaya "sisakan" tidak dilangkahi aturan lain
            for i,rule in ipairs(rules) do
                if type(rule)=="table" and fits(rule,st,props[u] or {}) then
                    local group=i.."|"..key
                    local keep=math.max(0,math.floor(tonumber(rule.keep) or 0))
                    if (kept[group] or 0)<keep then kept[group]=(kept[group] or 0)+1
                    elseif u~=Config.last_pet and #out<400 then
                        out[#out+1]=u count[st.name]=(count[st.name] or 0)+1
                    end
                    break
                end
            end
        end
    end
    return out,count
end
local hubInfo={matching=0,rows={}}
local function hubStore(list,count)
    hubInfo={matching=#list,rows={}}
    for name,n in pairs(count) do
        if #hubInfo.rows<6 then hubInfo.rows[#hubInfo.rows+1]=tostring(name):sub(1,30).." x"..n end
    end
end
WebTools.views.hub=function() return hubInfo end
WebTools.actions.hub_check=function(p)
    hubStore(hubMatch(p.rules))
end
WebTools.actions.hub_send=function(p)
    if atRunning or autoWorkerActive or petWork or trBusy or instAdding then error("Trade / Pet Tools sedang berjalan",0) end
    local target=webTarget(p)
    local list,count=hubMatch(p.rules)
    hubStore(list,count)
    if #list==0 then error("Tidak ada item yang cocok",0) end
    atGrid.refresh()
    atGrid.pickUniques(list)
    atPl.set(target)
    doAuto()
    if not atRunning then error("Auto Trade tidak mulai",0) end
end

WebTools.actions.trade_send=function(p)
    if atRunning or autoWorkerActive or petWork or trBusy or instAdding then error("Trade / Pet Tools sedang berjalan",0) end
    local target=webTarget(p)
    atPl.set(target)
    Rem["TradeAPI/SendTradeRequest"].ref:FireServer(target)
end

-- Web hanya bisa memilih target dari daftar username yang diisi di HP.
-- Tanpa daftar, target tetap yang dipilih di HP.
WebTools.actions.trade_start=function(p)
    if atRunning or autoWorkerActive or petWork or trBusy or instAdding then error("Trade / Pet Tools sedang berjalan",0) end
    local target=webTarget(p)
    if type(p.items)~="table" or #p.items<1 or #p.items>200 then error("Isi daftar item",0) end
    atGrid.refresh()
    local ok,why=atGrid.pickNames(p.items,p.partial==true)
    if not ok then error(why,0) end
    atPl.set(target)
    doAuto()
    if not atRunning then error("Auto Trade tidak mulai",0) end
end
local function webSwitch(p,now,button)
    if p.value~="on" and p.value~="off" then error("Nilai tidak valid",0) end
    local on=p.value=="on"
    button.Text=(button==atAcc and "ACCEPT: " or "RETRY: ")..(on and "ON" or "OFF")
    button.TextColor3=on and C.green or C.red
    return on
end
WebTools.actions.trade_accept=function(p) autoAccept=webSwitch(p,autoAccept,atAcc) Config.auto_accept=autoAccept scfg() end
WebTools.actions.trade_retry=function(p) autoRetry=webSwitch(p,autoRetry,atRet) Config.auto_retry=autoRetry scfg() end
-- ===== INVENTORY UNTUK GRID DI WEB =====
-- Status dibatasi 8000 karakter, jadi daftar item (lalu gambarnya) dikirim bergantian per potongan.
do
    local INV={expires=0,list={},ids={},urls={},rev=0,at=1,imgAt=1,turn=0}
    local function label(st)
        local name=tostring(st.name)
        if st.category=="pets" and st.tag~="NP" then
            local k,f=tostring(st.tag):match("^([NM]?)(F?R?)$")
            name=(({N="Neon ",M="Mega "})[k or ""] or "")..(({FR="FR ",F="Fly ",R="Ride "})[f or ""] or "")..name
        end
        return name:sub(1,60)
    end
    local function resolve(rev,ids)
        local send=(syn and syn.request) or (http and http.request) or http_request or request
        if not send then return end
        local HS=game:GetService("HttpService")
        for i=1,#ids,50 do
            if INV.rev~=rev then return end
            local part={}
            for j=i,math.min(i+49,#ids) do part[#part+1]=ids[j] end
            pcall(function()
                local res=send({Url="https://thumbnails.roblox.com/v1/assets?size=150x150&format=Png&assetIds="..table.concat(part,","),Method="GET"})
                for _,d in ipairs(HS:JSONDecode(res.Body or res.body).data or {}) do
                    local path=tostring(d.imageUrl or ""):match("^https://tr%.rbxcdn%.com/(.+)$")
                    if path then INV.urls[tostring(d.targetId)]=path end
                end
            end)
            task.wait(1)
        end
    end
    WebTools.actions.trade_inventory=function()
        if atRunning or autoWorkerActive or petWork then error("Trade / Pet Tools sedang berjalan",0) end
        atGrid.refresh()
        local list,ids,seen={},{},{}
        for _,st in pairs(atGrid.stacks()) do
            if type(st)=="table" and type(st.uniques)=="table" then
                local id=tostring(st.image or ""):match("(%d+)$") or ""
                list[#list+1]={label(st),#st.uniques,tostring(st.category),tostring(st.rarity or ""):sub(1,12),id}
                if id~="" and not seen[id] then
                    seen[id]=true
                    if not INV.urls[id] then ids[#ids+1]=id end
                end
            end
        end
        table.sort(list,function(a,b) if a[3]~=b[3] then return a[3]>b[3] end return a[1]<b[1] end)
        local all={}
        for id in pairs(seen) do all[#all+1]=id end
        table.sort(all)
        INV.list,INV.ids,INV.rev,INV.at,INV.imgAt,INV.turn=list,all,INV.rev+1,1,1,0
        INV.expires=os.time()+600
        local rev=INV.rev
        task.spawn(function() resolve(rev,ids) end)
    end
    local function dbSize(HS,value)
        local text=HS:JSONEncode(value)
        return #text+select(2,text:gsub("[,:]",""))
    end
    WebTools.chunk=function(budget)
        if os.time()>INV.expires or #INV.list==0 then return nil end
        local HS=game:GetService("HttpService")
        local out={rev=tostring(INV.rev).."-"..tostring(INV.expires),total=#INV.list}
        local used=120
        INV.turn=INV.turn+1
        local haveImg=next(INV.urls)~=nil
        -- dua potongan pertama berisi daftar, sesudahnya bergantian daftar / gambar
        if INV.turn<=2 or INV.turn%2==1 or not haveImg then
            if INV.at>#INV.list then INV.at=1 end
            out.from,out.items=INV.at,{}
            while INV.at<=#INV.list do
                local size=dbSize(HS,INV.list[INV.at])+2
                if used+size>budget then break end
                out.items[#out.items+1]=INV.list[INV.at]
                used=used+size INV.at=INV.at+1
            end
        else
            out.img={}
            for _=1,#INV.ids do
                if INV.imgAt>#INV.ids then INV.imgAt=1 end
                local id=INV.ids[INV.imgAt]
                local path=INV.urls[id]
                if path then
                    local size=#id+#path+10
                    if used+size>budget then break end
                    out.img[id]=path used=used+size
                end
                INV.imgAt=INV.imgAt+1
            end
        end
        return out
    end
end

WebTools.views.trade=function()
    local r={running=atRunning,busy=trBusy or instAdding or autoWorkerActive,completed=tradesDone,stage=prevTxt.Text,selected=atGrid.total()}
    local t=atPl.get()
    r.target=t and t.Parent and t.Name or nil
    r.allow=#Allow.names()
    local list={}
    if r.allow>0 then
        for i,plr in ipairs(Allow.online()) do if i<=10 then list[#list+1]=plr.Name end end
    elseif r.target then list[1]=r.target end
    r.targets=list
    local names=Allow.names()
    r.allowNames={}
    for i=1,math.min(#names,10) do r.allowNames[i]=names[i] end
    r.accept=autoAccept r.retry=autoRetry
    return r
end
WebTools.views.settings=function() return {opacity=math.floor(Config.opacity*100),sound=Config.notify_sound,grid=gdB.Text} end
setOp(Config.opacity)
show(pages.dashboard and "dashboard" or "trade")

-- Complete GUI first, then try a small bounded number of inventory reads.
-- This accommodates a client snapshot that becomes available after joining.
local function loadInitialInventory(grid)
    for attempt=1,5 do
        if not gui.Parent then return end
        local ok,total=grid.refresh()
        if ok and total>0 then return end
        if attempt<5 then task.wait(2) end
    end
end
task.defer(function() loadInitialInventory(trGrid) end)
task.defer(function() loadInitialInventory(atGrid) end)
-- Optional name/image database can finish loading independently; the bag
-- remains usable with IDs if metadata modules are not available.
task.defer(function()
    if not gui.Parent then return end
    if not InventoryDB then InventoryDB=lm("InventoryDB") end
    ekdb()
    if gui.Parent then
        trGrid.refresh()
        atGrid.refresh()
    end
end)

trLog("EXAUDDD v"..VERSION.." ready",C.green)

atLog(
    "EXAUDDD ready. Select target & items, then start.",
    C.info
)

end)


-- =========================================================
-- ERROR WINDOW
-- =========================================================

if not __ok then
    pcall(function() warn("[EXAUDDD] Startup: "..tostring(__err)) end)
    pcall(function()
        writefile("exaud_kaitun_error.txt",tostring(__err))
    end)

    pcall(function()
        local eg=Instance.new("ScreenGui")
        eg.Name="EXAUDDD_Error"
        eg.ResetOnSpawn=false
        eg.Parent=(gethui and gethui())
            or game.Players.LocalPlayer:WaitForChild("PlayerGui")

        local f=Instance.new("Frame")
        f.Size=UDim2.fromOffset(380,160)
        f.AnchorPoint=Vector2.new(0.5,0.5)
        f.Position=UDim2.fromScale(0.5,0.5)
        f.BackgroundColor3=Color3.fromRGB(4,15,7)
        f.BorderSizePixel=0
        f.Active=true
        f.Parent=eg

        local errorScale=Instance.new("UIScale")
        errorScale.Parent=f

        local function updateErrorScale()
            local cam=workspace.CurrentCamera

            if not cam then
                return
            end

            local vp=cam.ViewportSize

            errorScale.Scale=math.min(
                1,
                (vp.X-20)/380,
                (vp.Y-20)/160
            )
        end

        updateErrorScale()

        local c=Instance.new("UICorner")
        c.CornerRadius=UDim.new(0,12)
        c.Parent=f

        local stroke=Instance.new("UIStroke")
        stroke.Color=Color3.fromRGB(57,255,20)
        stroke.Thickness=1.5
        stroke.Transparency=0.3
        stroke.Parent=f

        local t=Instance.new("TextLabel")
        t.Size=UDim2.new(1,-20,0,20)
        t.Position=UDim2.fromOffset(10,8)
        t.BackgroundTransparency=1
        t.Font=Enum.Font.GothamBlack
        t.Text="EXAUDDD failed"
        t.TextColor3=Color3.fromRGB(255,82,104)
        t.TextSize=14
        t.TextXAlignment=Enum.TextXAlignment.Left
        t.Parent=f

        local m=Instance.new("TextLabel")
        m.Size=UDim2.new(1,-20,1,-56)
        m.Position=UDim2.fromOffset(10,32)
        m.BackgroundTransparency=1
        m.Font=Enum.Font.Code
        m.Text=tostring(__err)
        m.TextColor3=Color3.fromRGB(235,255,239)
        m.TextSize=10
        m.TextWrapped=true
        m.TextXAlignment=Enum.TextXAlignment.Left
        m.TextYAlignment=Enum.TextYAlignment.Top
        m.Parent=f

        local x=Instance.new("TextButton")
        x.Size=UDim2.fromOffset(60,24)
        x.Position=UDim2.new(1,-70,1,-30)
        x.BackgroundColor3=Color3.fromRGB(57,255,20)
        x.BorderSizePixel=0
        x.Font=Enum.Font.GothamBold
        x.Text="CLOSE"
        x.TextColor3=Color3.fromRGB(2,7,3)
        x.TextSize=10
        x.Parent=f

        local xc=Instance.new("UICorner")
        xc.CornerRadius=UDim.new(0,8)
        xc.Parent=x

        x.MouseButton1Click:Connect(function()
            eg:Destroy()
        end)
    end)
end