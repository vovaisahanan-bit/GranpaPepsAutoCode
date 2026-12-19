--[[
    QVARIKS CODE SNIPER
    Мгновенная вставка новых слов · отправка без ожидания ответа · квадратный GUI
    Code source: Announcement + explicit Top only. GUI reads redemption feedback only.
]]

local Players        = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService   = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local HttpService    = game:GetService("HttpService")
local SoundService   = game:GetService("SoundService")
local Debris         = game:GetService("Debris")
local RunService     = game:GetService("RunService")

local LP         = Players.LocalPlayer
local PlayerGui  = LP:WaitForChild("PlayerGui")
local PLACE_ID   = game.PlaceId
local JOB_ID     = game.JobId
local LOGO_ID    = "rbxassetid://116269130167342"
local GUI_NAME   = "QvariksCodeSniper"
local CONFIG_PATH = "QvariksCodeSniperV2_Configs.json"
local SCRIPT_VERSION = "10.3.0-fast-x20"

-- Token / cleanup
local ENV = (typeof(getgenv) == "function" and getgenv()) or _G
if type(ENV.__QVARIKS_CLIENT)=="table" and type(ENV.__QVARIKS_CLIENT.Stop)=="function" then
    pcall(ENV.__QVARIKS_CLIENT.Stop)
end
if type(ENV.__QVARIKS_V11)=="table" and type(ENV.__QVARIKS_V11.stop)=="function" then
    pcall(ENV.__QVARIKS_V11.stop)
end
ENV.__QCS2_TOKEN = (ENV.__QCS2_TOKEN or 0) + 1
local TOKEN = ENV.__QCS2_TOKEN
local function alive() return ENV.__QCS2_TOKEN == TOKEN end
if ENV.__QCS2_CONNS then
    for _, c in ipairs(ENV.__QCS2_CONNS) do pcall(function() c:Disconnect() end) end
end
local Connections = {}
ENV.__QCS2_CONNS = Connections
local function track(c) if c then Connections[#Connections+1] = c end; return c end

local function getHui()
    local ok, r = pcall(gethui); if ok and typeof(r)=="Instance" then return r end
    local ok2, c = pcall(function() return game:GetService("CoreGui") end)
    if ok2 and typeof(c)=="Instance" then return c end
end
local function mount(gui)
    local h = getHui()
    if h and pcall(function() gui.Parent = h end) then return true end
    return pcall(function() gui.Parent = PlayerGui end)
end
for _, root in ipairs({PlayerGui, getHui()}) do
    if root then pcall(function()
        for _, legacy in ipairs({GUI_NAME,"QVARIKS_ORIGINAL","QVARIKS_V10","QvariksCodeSniper","QvariksCodeSniperV2"}) do
            local old=root:FindFirstChild(legacy)
            if old then old:Destroy() end
        end
    end) end
end

-- ==================== THEME ====================
local ANTI_LAG = true
local C = {
    bg        = Color3.fromRGB(17, 17, 19),
    panel     = Color3.fromRGB(27, 27, 30),
    card      = Color3.fromRGB(36, 36, 40),
    cardHover = Color3.fromRGB(49, 49, 54),
    stroke    = Color3.fromRGB(76, 76, 81),
    text      = Color3.fromRGB(232, 232, 235),
    white     = Color3.fromRGB(255,255,255),
    dim       = Color3.fromRGB(173, 173, 180),
    off       = Color3.fromRGB(59, 59, 65),
    green     = Color3.fromRGB(80, 220,150),
    amber     = Color3.fromRGB(245,185, 70),
    red       = Color3.fromRGB(235, 75, 85),
    blue      = Color3.fromRGB(155, 172, 198),
    purple    = Color3.fromRGB(140, 80,255),
    logBg     = Color3.fromRGB(21, 21, 23),
    accent    = Color3.fromRGB(168, 181, 202),
}

local TF   = TweenInfo.new(0.16, Enum.EasingStyle.Quint,  Enum.EasingDirection.Out)
local TFI  = TweenInfo.new(0.22, Enum.EasingStyle.Quad,   Enum.EasingDirection.Out)
local TFO  = TweenInfo.new(0.13, Enum.EasingStyle.Quad,   Enum.EasingDirection.In)
local TB   = TweenInfo.new(0.28, Enum.EasingStyle.Back,   Enum.EasingDirection.Out)
local TS   = TweenInfo.new(0.45, Enum.EasingStyle.Sine,   Enum.EasingDirection.Out)
local TSLOW= TweenInfo.new(1.2,  Enum.EasingStyle.Sine,   Enum.EasingDirection.InOut)

-- ==================== HELPERS ====================
local styleInstance
local function new(cls, props, parent)
    local o = Instance.new(cls)
    for k,v in pairs(props or {}) do o[k]=v end
    if styleInstance then styleInstance(o,props or {}) end
    if parent then o.Parent=parent end
    return o
end
local function corner(o, r)   return new("UICorner",{CornerRadius=UDim.new(0,r or 0)},o) end
local function mkStroke(o, col, thick, trans)
    return new("UIStroke",{Color=col or C.stroke,Thickness=thick or 1,Transparency=trans or 0,ApplyStrokeMode=Enum.ApplyStrokeMode.Border},o)
end
local function tw(o, info, props)
    local ok, t = pcall(function() return TweenService:Create(o,info,props) end)
    if ok and t then t:Play(); return t end
end

-- ==================== SOUNDS ====================
local SOUNDS = {
    click   = {6895079905, 1.10, 0.22},
    on      = {9120386446, 1.15, 0.22},
    off     = {9120386446, 0.85, 0.20},
    detect  = {6895079905, 1.30, 0.30},
    submit  = {6895079905, 0.92, 0.30},
    retry   = {9120386446, 0.72, 0.28},
    success = {6895079905, 1.45, 0.28},
    notify  = {6895079905, 1.60, 0.20},
    whoosh  = {9120386446, 0.60, 0.18},
    pop     = {6895079905, 1.80, 0.15},
    error   = {9120386446, 0.50, 0.22},
    type_   = {6895079905, 2.00, 0.08},
}
local soundsOn = true
local function playSound(kind)
    if not soundsOn or ANTI_LAG then return end
    local d = SOUNDS[kind] or SOUNDS.click
    pcall(function()
        local s = Instance.new("Sound")
        s.SoundId   = "rbxassetid://"..tostring(d[1])
        s.PlaybackSpeed = d[2]; s.Volume = d[3]
        s.Parent = SoundService; s:Play()
        Debris:AddItem(s, 3)
    end)
end

-- Удалена неиспользуемая база вопросов; рабочий решатель загадок сохранён ниже.

-- ==================== CLIENT STATE / AUTOSAVE ====================
-- Settings are loaded before controls/listeners are mounted.
local App = {
    Settings={autoRedeem=true,detectCode=true,retryInvalid=true,autoRiddle=true,
        antiLag=true,sounds=true,maxWords=1,ignoreSystem=true},
    UI={}, Controls={}, Recent={}, GUIEntries=setmetatable({},{__mode="k"}),
    Ancestors=setmetatable({},{__mode="k"}), Remotes=setmetatable({},{__mode="k"}),
    State={generation=0,words={},collecting=false,attempt=nil,stage=0,
        retryTarget=0,codeAt=0,riddleAt=0,riddleGeneration=0,cooldownUntil=0},
    Layout={x=0.5,y=0.5,scale=1,page="Redeem",transparency=0.12,font="Default"},
    Binds={toggleGUI="RightControl"},
    SurfaceTargets=setmetatable({},{__mode="k"}),TextTargets=setmetatable({},{__mode="k"}),
    SavePath="QvariksCodeSniper_Autosave.json", SaveRevision=0, Ready=false,
    Width=780, Height=548, MaxWords=4, MaxWordLength=80,
    CodeWindow=55, RiddleWindow=40, ResultWait=0, MirrorWindow=1.0,
    -- СПАМ: сколько раз слать код и сколько отправок за один кадр (остальные идут в следующих кадрах)
    SpamCount=20, SpamPerFrame=5, FastTTL=1.5, Fast={at=0},
    MarkerForms={"code use is","is use code","use is code","use code is",
        "use code","code use","code is","is code"},
    PhantomWords={SOUNDSSFXBLOP=true},
}

function App.Number(value,default,minimum,maximum)
    local n=tonumber(value)
    if not n or n~=n or n==math.huge or n==-math.huge then return default end
    return math.clamp(n,minimum,maximum)
end

-- Every client-provided built-in font is offered; Unknown is not assignable.
function App.BuildFontCatalog()
    local preferred={"Arcade","SciFi","Fantasy","Cartoon","Code","Bangers","Creepster",
        "FredokaOne","LuckiestGuy","PermanentMarker","SpecialElite","AmaticSC",
        "Antique","GrenzeGotisch","Fondamento","IndieFlower","PatrickHand","Kalam",
        "Michroma","Jura","Sarpanch","RobotoMono","Ubuntu","Oswald","Nunito",
        "Gotham","GothamMedium","GothamBold","GothamBlack","BuilderSans","BuilderSansMedium",
        "BuilderSansBold","BuilderSansExtraBold","Roboto","RobotoCondensed","JosefinSans",
        "DenkOne","Merriweather","TitilliumWeb","Bodoni","Garamond","Highway","Arimo",
        "ArimoBold","Arial","ArialBold","SourceSans","SourceSansBold","SourceSansLight",
        "SourceSansItalic","SourceSansSemibold","Legacy"}
    local byName={}
    local ok,items=pcall(function() return Enum.Font:GetEnumItems() end)
    if ok and type(items)=="table" then
        for _,item in ipairs(items) do
            if item.Name~="Unknown" then byName[item.Name]=item end
        end
    else
        for _,name in ipairs(preferred) do
            local found,item=pcall(function() return Enum.Font[name] end)
            if found and item then byName[name]=item end
        end
    end
    App.FontChoices={{Name="Default",Label="Default",Factor=1}}
    App.FontByName={Default=App.FontChoices[1]}
    local factors={Arcade=0.82,AmaticSC=1.18,Creepster=1.05,SpecialElite=0.95,Code=0.95}
    local function add(name)
        if not byName[name] or App.FontByName[name] then return end
        local item={Name=name,Label=name,Font=byName[name],Factor=factors[name] or 1}
        App.FontChoices[#App.FontChoices+1]=item;App.FontByName[name]=item
    end
    for _,name in ipairs(preferred) do add(name) end
    local rest={}
    for name in pairs(byName) do if not App.FontByName[name] then rest[#rest+1]=name end end
    table.sort(rest)
    for _,name in ipairs(rest) do add(name) end
end

function App.ApplyTextStyle(obj,metadata)
    if metadata.keep then return end
    local choice=App.FontByName[App.Layout.font] or App.FontByName.Default
    obj.Font=choice.Font or metadata.font
    obj.TextSize=math.max(8,math.floor(metadata.size*choice.Factor+0.5))
end

function App.RegisterStyle(obj,props)
    if obj:IsA("TextLabel") or obj:IsA("TextButton") or obj:IsA("TextBox") then
        -- Keep single-character navigation glyphs readable with any font.
        local glyph=props.Text=="−" or props.Text=="+" or props.Text=="Q"
        local metadata={font=props.Font or obj.Font,size=props.TextSize or obj.TextSize or 14,keep=glyph}
        App.TextTargets[obj]=metadata
        App.ApplyTextStyle(obj,metadata)
    end
    local col=props.BackgroundColor3
    local surface=col and (col==C.bg or col==C.panel or col==C.card or col==C.cardHover or col==C.logBg)
    if obj:IsA("GuiObject") and surface then
        local base=props.BackgroundTransparency or 0
        if base<1 then
            App.SurfaceTargets[obj]=base
            obj.BackgroundTransparency=base+(1-base)*App.Layout.transparency
        end
    end
end

function App.KeepFont(obj,font,size)
    local metadata=App.TextTargets[obj]
    if metadata then metadata.keep=true end
    if font then obj.Font=font end
    if size then obj.TextSize=size end
    return obj
end

function App.SetFont(name,save)
    App.Layout.font=App.FontByName[name] and name or "Default"
    for obj,metadata in pairs(App.TextTargets) do
        if obj.Parent then App.ApplyTextStyle(obj,metadata) end
    end
    if App.UI.fontSelected then App.UI.fontSelected.Text="FONT · "..App.Layout.font end
    for key,tile in pairs(App.UI.fontTiles or {}) do
        local active=key==App.Layout.font
        tile.stroke.Color=active and C.blue or C.stroke
        tile.stroke.Transparency=active and 0.05 or 0.45
        tile.marker.Visible=active
    end
    if save~=false then App.SaveSoon() end
end

function App.SetGlass(value,save)
    App.Layout.transparency=math.floor(App.Number(value,0.12,0,0.8)*100+0.5)/100
    for obj,base in pairs(App.SurfaceTargets) do
        if obj.Parent then obj.BackgroundTransparency=base+(1-base)*App.Layout.transparency end
    end
    if App.UI.windowStroke then
        App.UI.windowStroke.Color=Color3.fromRGB(112,134,173)
        App.UI.windowStroke.Transparency=0.64-App.Layout.transparency*0.2
    end
    if App.UI.glassHighlight then
        App.UI.glassHighlight.BackgroundTransparency=0.92-App.Layout.transparency*0.22
    end
    if App.UI.glassSlider then App.UI.glassSlider.Paint(App.Layout.transparency) end
    if save~=false then App.SaveSoon() end
end

function App.Load()
    local payload
    if type(readfile)=="function" then
        local ok,raw=pcall(readfile,App.SavePath)
        if ok and type(raw)=="string" then
            local decoded,value=pcall(function() return HttpService:JSONDecode(raw) end)
            if decoded and type(value)=="table" then payload=value end
        end
    end
    payload=payload or ENV.__QVARIKS_AUTOSAVE
    -- Migrate the first populated legacy slot once; no Configs page is needed.
    if type(payload)~="table" and type(readfile)=="function" then
        local ok,raw=pcall(readfile,CONFIG_PATH)
        if ok and type(raw)=="string" then
            local decoded,slots=pcall(function() return HttpService:JSONDecode(raw) end)
            if decoded and type(slots)=="table" then
                for _,slot in ipairs(slots) do
                    if type(slot)=="table" and type(slot.data)=="table" then
                        payload={settings=slot.data};break
                    end
                end
            end
        end
    end
    if type(payload)~="table" then return end
    local options=type(payload.settings)=="table" and payload.settings or {}
    for key,default in pairs(App.Settings) do
        if type(default)=="boolean" and type(options[key])=="boolean" then
            App.Settings[key]=options[key]
        end
    end
    App.Settings.maxWords=math.floor(App.Number(options.maxWords,1,1,App.MaxWords))
    local layout=type(payload.layout)=="table" and payload.layout or {}
    App.Layout.x=App.Number(layout.x,0.5,0,1)
    App.Layout.y=App.Number(layout.y,0.5,0,1)
    App.Layout.scale=math.floor(App.Number(layout.scale,1,0.5,1.5)*20+0.5)/20
    App.Layout.page=(layout.page=="Server Info" or layout.page=="Bind") and layout.page or "Redeem"
    App.Layout.transparency=math.floor(App.Number(layout.transparency,0.12,0,0.8)*100+0.5)/100
    App.Layout.font=type(layout.font)=="string" and App.FontByName[layout.font] and layout.font or "Default"
    if type(payload.binds)=="table" then
        for action,keyName in pairs(payload.binds) do
            if type(action)=="string" and type(keyName)=="string" and App.Binds[action]~=nil then
                App.Binds[action]=keyName
            end
        end
    end
end

function App.SaveNow()
    if not App.Ready then return end
    local payload={schema=1,settings={},layout={},binds={}}
    for k,v in pairs(App.Settings) do payload.settings[k]=v end
    for k,v in pairs(App.Layout) do payload.layout[k]=v end
    for k,v in pairs(App.Binds) do payload.binds[k]=v end
    ENV.__QVARIKS_AUTOSAVE=payload
    local ok,encoded=pcall(function() return HttpService:JSONEncode(payload) end)
    if not ok or encoded==App.LastSaved then return end
    if type(writefile)=="function" then
        local saved=pcall(writefile,App.SavePath,encoded)
        if saved then App.LastSaved=encoded end
        if App.UI.saveState then App.UI.saveState.Text=saved and "AUTO SAVE" or "SESSION SAVE" end
    elseif App.UI.saveState then
        App.UI.saveState.Text="SESSION SAVE"
    end
end

function App.SaveSoon()
    if not App.Ready then return end
    App.SaveRevision=App.SaveRevision+1
    local revision=App.SaveRevision
    task.delay(0.18,function()
        if alive() and revision==App.SaveRevision then App.SaveNow() end
    end)
end

App.BuildFontCatalog()
App.Load()
styleInstance=App.RegisterStyle
ANTI_LAG=App.Settings.antiLag
soundsOn=App.Settings.sounds

-- ==================== CLEAN INTERFACE ====================
local gui=new("ScreenGui",{Name=GUI_NAME,ResetOnSpawn=false,IgnoreGuiInset=true,
    DisplayOrder=9999,ZIndexBehavior=Enum.ZIndexBehavior.Sibling},nil)
if not mount(gui) then gui:Destroy();return end
App.UI.gui=gui
App.UI.window=new("Frame",{Name="MainWindow",AnchorPoint=Vector2.new(0.5,0.5),
    Position=UDim2.fromScale(App.Layout.x,App.Layout.y),
    Size=UDim2.fromOffset(App.Width,App.Height),BackgroundColor3=C.bg,
    BorderSizePixel=0,ClipsDescendants=true,Active=true},gui)
corner(App.UI.window,18)
App.UI.windowStroke=mkStroke(App.UI.window,Color3.fromRGB(116,116,123),1,0.6)
new("UIGradient",{Rotation=115,Color=ColorSequence.new(
    Color3.fromRGB(20,23,32),Color3.fromRGB(9,10,15))},App.UI.window)
-- UIScale belongs to the window, so its screen anchor and drag coordinates stay stable.
App.UI.scale=new("UIScale",{Scale=1},App.UI.window)
App.UI.sidebar=new("Frame",{Size=UDim2.new(0,154,1,0),BackgroundColor3=Color3.fromRGB(29,29,31),BorderSizePixel=0},App.UI.window)
App.UI.content=new("Frame",{Position=UDim2.fromOffset(154,0),Size=UDim2.new(1,-154,1,0),BackgroundTransparency=1,BorderSizePixel=0},App.UI.window)
App.UI.top=new("Frame",{Name="DragArea",Size=UDim2.fromOffset(154,83),BackgroundTransparency=1,Active=true,ZIndex=3},App.UI.sidebar)
new("TextLabel",{Text="Granpa_peps",Font=Enum.Font.GothamBold,TextSize=15,TextXAlignment=Enum.TextXAlignment.Left,
    TextColor3=C.white,BackgroundTransparency=1,Position=UDim2.fromOffset(21,36),Size=UDim2.fromOffset(120,36)},App.UI.top)
App.UI.glassHighlight=new("Frame",{Size=UDim2.new(0,1,1,0),Position=UDim2.new(1,-1,0,0),BackgroundColor3=C.stroke,BorderSizePixel=0},App.UI.sidebar)
do
    for i,spec in ipairs({
        {"Close",Color3.fromRGB(255,95,87)},{"Smaller",Color3.fromRGB(255,189,46)},{"Larger",Color3.fromRGB(40,201,64)}
    }) do
        local hit=new("TextButton",{Name=spec[1],Text="",AutoButtonColor=false,BackgroundTransparency=1,
            Position=UDim2.fromOffset(8+(i-1)*26,4),Size=UDim2.fromOffset(26,27)},App.UI.top)
        local dot=new("Frame",{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),
            Size=UDim2.fromOffset(12,12),BackgroundColor3=spec[2],BorderSizePixel=0},hit)
        corner(dot,6)
        App.UI[spec[1]]=hit
    end
    local function intro()
        -- Полноэкранная заставка автора. Остальная логика автокодера не затрагивается.
        local introGui=Instance.new("ScreenGui")
        introGui.Name="GranpaPepsIntro"
        introGui.ResetOnSpawn=false
        introGui.IgnoreGuiInset=true
        introGui.DisplayOrder=10000
        introGui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
        if not mount(introGui) then introGui:Destroy();return end

        local function makeIntro(class,props,parent)
            local object=Instance.new(class)
            for key,value in pairs(props or {}) do object[key]=value end
            object.Parent=parent
            return object
        end

        local canvas=makeIntro("CanvasGroup",{
            Name="IntroOverlay",Size=UDim2.fromScale(1,1),Position=UDim2.fromScale(0,0),
            BackgroundColor3=Color3.fromRGB(0,0,0),BackgroundTransparency=0,
            BorderSizePixel=0,GroupTransparency=0,Active=true,ZIndex=1
        },introGui)

        local starLayer=makeIntro("Frame",{
            Name="Starfield",Size=UDim2.fromScale(1,1),BackgroundTransparency=1,
            BorderSizePixel=0,ClipsDescendants=true,ZIndex=2
        },canvas)

        -- Небольшие мерцающие звёзды медленно опускаются по чёрному фону.
        local stars={}
        for index=1,34 do
            local diameter=math.random(1,2)
            local dot=makeIntro("Frame",{
                Name="Star"..index,AnchorPoint=Vector2.new(0.5,0.5),
                Position=UDim2.fromScale(math.random(),math.random()),
                Size=UDim2.fromOffset(diameter,diameter),
                BackgroundColor3=Color3.fromRGB(225,232,245),
                BackgroundTransparency=math.random(25,65)/100,
                BorderSizePixel=0,ZIndex=2
            },starLayer)
            makeIntro("UICorner",{CornerRadius=UDim.new(1,0)},dot)
            stars[#stars+1]={
                object=dot,x=dot.Position.X.Scale,y=dot.Position.Y.Scale,
                speed=0.035+math.random()*0.075,
                phase=math.random()*6.28,pulse=1.1+math.random()*2.4
            }
        end

        local starClock=0
        local starConnection
        starConnection=RunService.RenderStepped:Connect(function(dt)
            if not canvas.Parent then
                if starConnection then starConnection:Disconnect() end
                return
            end
            starClock=starClock+dt
            for _,star in ipairs(stars) do
                star.y=star.y+star.speed*dt
                if star.y>1.04 then
                    star.y=-0.035
                    star.x=math.random()
                end
                star.object.Position=UDim2.fromScale(star.x,star.y)
                star.object.BackgroundTransparency=0.28+0.48*((math.sin(starClock*star.pulse+star.phase)+1)*0.5)
            end
        end)
        introGui.Destroying:Connect(function()
            if starConnection then starConnection:Disconnect();starConnection=nil end
        end)

        -- Центральная карточка и две колонки повторяют композицию с примера.
        local card=makeIntro("Frame",{
            Name="WelcomeCard",AnchorPoint=Vector2.new(0.5,0.5),
            Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(502,266),
            BackgroundColor3=Color3.fromRGB(10,11,15),BackgroundTransparency=0.035,
            BorderSizePixel=0,ZIndex=5
        },canvas)
        makeIntro("UICorner",{CornerRadius=UDim.new(0,12)},card)
        makeIntro("UIStroke",{
            Color=Color3.fromRGB(49,53,62),Thickness=1,Transparency=0.42,
            ApplyStrokeMode=Enum.ApplyStrokeMode.Border
        },card)
        local camera=workspace.CurrentCamera
        local viewport=camera and camera.ViewportSize or Vector2.new(1280,720)
        local fitScale=math.min(1.5,(viewport.X-32)/502,(viewport.Y-32)/266)
        makeIntro("UIScale",{Scale=math.max(0.65,fitScale)},card)

        local left=makeIntro("Frame",{
            Name="WelcomeText",Position=UDim2.fromOffset(0,0),
            Size=UDim2.fromOffset(300,266),BackgroundTransparency=1,
            BorderSizePixel=0,ZIndex=6
        },card)
        local divider=makeIntro("Frame",{
            Name="ColumnDivider",Position=UDim2.fromOffset(300,12),
            Size=UDim2.fromOffset(1,242),BackgroundColor3=Color3.fromRGB(39,42,49),
            BackgroundTransparency=0.38,BorderSizePixel=0,ZIndex=6
        },card)
        local right=makeIntro("Frame",{
            Name="Socials",Position=UDim2.fromOffset(301,0),
            Size=UDim2.fromOffset(201,266),BackgroundTransparency=1,
            BorderSizePixel=0,ZIndex=6
        },card)

        makeIntro("TextLabel",{
            Name="GreetingLine1",BackgroundTransparency=1,
            Position=UDim2.fromOffset(10,39),Size=UDim2.fromOffset(280,22),
            Font=Enum.Font.GothamBold,Text="Привет! Этот скрипт на автокодер",
            TextColor3=Color3.fromRGB(238,239,243),TextSize=13,
            TextXAlignment=Enum.TextXAlignment.Center,TextYAlignment=Enum.TextYAlignment.Center,
            TextWrapped=true,ZIndex=7
        },left)
        makeIntro("TextLabel",{
            Name="GreetingLine2",BackgroundTransparency=1,
            Position=UDim2.fromOffset(10,59),Size=UDim2.fromOffset(280,22),
            Font=Enum.Font.GothamBold,
            Text='был сделан от <font color="#38C9E8">Granpa_peps</font>.',
            RichText=true,TextColor3=Color3.fromRGB(238,239,243),TextSize=13,
            TextXAlignment=Enum.TextXAlignment.Center,TextYAlignment=Enum.TextYAlignment.Center,
            TextWrapped=true,ZIndex=7
        },left)
        makeIntro("TextLabel",{
            Name="LicenseWarning",BackgroundTransparency=1,
            Position=UDim2.fromOffset(8,96),Size=UDim2.fromOffset(284,20),
            Font=Enum.Font.GothamBold,
            Text="• СКРИПТ ЛИЦЕНЗИРОВАН, ПРОДАЖА ЗАПРЕЩЕНА! •",
            TextColor3=Color3.fromRGB(236,63,72),TextSize=9,
            TextXAlignment=Enum.TextXAlignment.Center,TextYAlignment=Enum.TextYAlignment.Center,
            TextWrapped=true,ZIndex=7
        },left)
        makeIntro("TextLabel",{
            Name="HelperCaption",BackgroundTransparency=1,
            Position=UDim2.fromOffset(10,121),Size=UDim2.fromOffset(280,22),
            Font=Enum.Font.Gotham,Text="Помощник автокодера",
            TextColor3=Color3.fromRGB(205,207,214),TextSize=10,
            TextXAlignment=Enum.TextXAlignment.Center,TextYAlignment=Enum.TextYAlignment.Center,
            ZIndex=7
        },left)

        makeIntro("TextLabel",{
            Name="SocialsHeading",BackgroundTransparency=1,
            Position=UDim2.fromOffset(8,15),Size=UDim2.fromOffset(185,18),
            Font=Enum.Font.GothamMedium,Text="НАШИ СОЦСЕТИ",
            TextColor3=Color3.fromRGB(145,149,160),TextSize=8,
            TextXAlignment=Enum.TextXAlignment.Center,TextYAlignment=Enum.TextYAlignment.Center,
            ZIndex=7
        },right)

        local function socialRow(y,label,handle,initials,iconColor)
            local icon=makeIntro("Frame",{
                Name=label.."Icon",Position=UDim2.fromOffset(12,y+3),
                Size=UDim2.fromOffset(18,18),BackgroundColor3=iconColor,
                BorderSizePixel=0,ZIndex=7
            },right)
            makeIntro("UICorner",{CornerRadius=UDim.new(0,5)},icon)
            makeIntro("TextLabel",{
                BackgroundTransparency=1,Size=UDim2.fromScale(1,1),
                Font=Enum.Font.GothamBold,Text=initials,
                TextColor3=Color3.fromRGB(255,255,255),TextSize=7,
                TextXAlignment=Enum.TextXAlignment.Center,TextYAlignment=Enum.TextYAlignment.Center,
                ZIndex=8
            },icon)
            makeIntro("TextLabel",{
                Name=label.."Name",BackgroundTransparency=1,
                Position=UDim2.fromOffset(37,y),Size=UDim2.fromOffset(77,15),
                Font=Enum.Font.GothamMedium,Text=label,
                TextColor3=Color3.fromRGB(218,220,226),TextSize=9,
                TextXAlignment=Enum.TextXAlignment.Left,TextYAlignment=Enum.TextYAlignment.Center,
                ZIndex=7
            },right)
            makeIntro("TextLabel",{
                Name=label.."Handle",BackgroundTransparency=1,
                Position=UDim2.fromOffset(37,y+13),Size=UDim2.fromOffset(78,13),
                Font=Enum.Font.Gotham,Text=handle,
                TextColor3=Color3.fromRGB(129,134,145),TextSize=8,
                TextXAlignment=Enum.TextXAlignment.Left,TextYAlignment=Enum.TextYAlignment.Center,
                ZIndex=7
            },right)
            local copy=makeIntro("TextButton",{
                Name=label.."Copy",Position=UDim2.fromOffset(119,y+2),
                Size=UDim2.fromOffset(72,24),BackgroundColor3=Color3.fromRGB(23,25,31),
                BorderSizePixel=0,AutoButtonColor=false,Text="Копировать",
                Font=Enum.Font.GothamMedium,TextColor3=Color3.fromRGB(149,153,163),
                TextSize=7,ZIndex=7
            },right)
            makeIntro("UICorner",{CornerRadius=UDim.new(0,5)},copy)
            makeIntro("UIStroke",{
                Color=Color3.fromRGB(45,49,58),Thickness=1,Transparency=0.68
            },copy)
            copy.Activated:Connect(function()
                local copied=false
                pcall(function()
                    if type(setclipboard)=="function" then
                        setclipboard(handle)
                        copied=true
                    end
                end)
                copy.Text=copied and "Скопировано" or "Копировать"
                if copied then
                    task.delay(1.2,function()
                        if copy.Parent then copy.Text="Копировать" end
                    end)
                end
            end)
        end
        socialRow(49,"Telegram","@bef1000","TG",Color3.fromRGB(36,165,235))
        socialRow(88,"Discord","dihhhn_58668","DS",Color3.fromRGB(88,91,225))

        local continueButton=makeIntro("TextButton",{
            Name="UnderstandButton",Position=UDim2.fromOffset(16,219),
            Size=UDim2.fromOffset(272,33),BackgroundColor3=Color3.fromRGB(24,25,30),
            BorderSizePixel=0,AutoButtonColor=false,Active=false,
            Text="Подождите (5с)...",Font=Enum.Font.GothamBold,
            TextColor3=Color3.fromRGB(122,125,135),TextSize=9,ZIndex=7
        },left)
        makeIntro("UICorner",{CornerRadius=UDim.new(0,7)},continueButton)
        makeIntro("UIStroke",{
            Color=Color3.fromRGB(42,45,53),Thickness=1,Transparency=0.7
        },continueButton)

        local canClose=false
        local closing=false
        continueButton.Activated:Connect(function()
            if not canClose or closing then return end
            closing=true
            continueButton.Active=false
            local fade=TweenService:Create(canvas,TweenInfo.new(0.28,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{
                GroupTransparency=1
            })
            fade:Play()
            fade.Completed:Once(function()
                if introGui.Parent then introGui:Destroy() end
            end)
        end)

        task.spawn(function()
            for seconds=5,1,-1 do
                if not introGui.Parent or closing then return end
                continueButton.Text="Подождите ("..seconds.."с)..."
                task.wait(1)
            end
            if introGui.Parent and not closing then
                canClose=true
                continueButton.Active=true
                continueButton.BackgroundColor3=Color3.fromRGB(31,33,40)
                continueButton.TextColor3=Color3.fromRGB(232,233,238)
                continueButton.Text="Понял"
            end
        end)
    end

    task.defer(function() pcall(intro) end)
end
App.UI.pages={};App.UI.nav={}

function App.Page(key)
    local page=new("ScrollingFrame",{Name=key:gsub("%s+","").."Page",
        Position=UDim2.fromOffset(14,12),Size=UDim2.new(1,-28,1,-24),
        BackgroundTransparency=1,BorderSizePixel=0,ScrollBarThickness=3,
        ScrollBarImageColor3=C.stroke,CanvasSize=UDim2.new(),
        AutomaticCanvasSize=Enum.AutomaticSize.Y,ScrollingDirection=Enum.ScrollingDirection.Y,
        Visible=false},App.UI.content)
    new("UIListLayout",{Padding=UDim.new(0,8),SortOrder=Enum.SortOrder.LayoutOrder},page)
    new("UIPadding",{PaddingTop=UDim.new(0,2),PaddingBottom=UDim.new(0,6),
        PaddingLeft=UDim.new(0,2),PaddingRight=UDim.new(0,7)},page)
    App.UI.pages[key]=page
    return page
end

function App.ShowPage(key)
    if not App.UI.pages[key] then return end
    App.Layout.page=key
    if key=="Server Info" and App.BuildFontGallery then App.BuildFontGallery() end
    for name,page in pairs(App.UI.pages) do
        page.Visible=name==key
        local nav=App.UI.nav[name]
        nav.button.BackgroundColor3=name==key and C.cardHover or C.bg
        nav.label.TextColor3=name==key and C.white or C.dim
        nav.line.Visible=false
        nav.button.BackgroundTransparency=name==key and 0.1 or 1
    end
    App.SaveSoon()
end

for i,key in ipairs({"Redeem","Server Info","Bind"}) do
    local button=new("TextButton",{Name=key,Position=UDim2.fromOffset(9,87+(i-1)*41),
        Size=UDim2.new(1,-18,0,34),BackgroundColor3=C.bg,BorderSizePixel=0,
        AutoButtonColor=false,Text=""},App.UI.sidebar)
    corner(button,10)
    local line=new("Frame",{Position=UDim2.fromOffset(0,12),Size=UDim2.fromOffset(3,16),
        BackgroundColor3=C.blue,BorderSizePixel=0,Visible=false},button)
    corner(line,2)
    local label=new("TextLabel",{Position=UDim2.fromOffset(34,0),Size=UDim2.new(1,-41,1,0),
        BackgroundTransparency=1,Font=Enum.Font.GothamMedium,Text=key,TextSize=12,
        TextColor3=C.dim,TextXAlignment=Enum.TextXAlignment.Left},button)
    App.UI.nav[key]={button=button,label=label,line=line}
    new("TextLabel",{Text=({"▱","≡","⌨"})[i],Font=Enum.Font.Gotham,TextSize=17,TextColor3=C.text,
        BackgroundTransparency=1,Size=UDim2.fromOffset(32,34)},button)
    App.Page(key)
    button.Activated:Connect(function() App.ShowPage(key);playSound("click") end)
end
App.UI.saveState=new("TextLabel",{Visible=false,Position=UDim2.new(0,20,1,-34),Size=UDim2.new(1,-30,0,18),
    BackgroundTransparency=1,Font=Enum.Font.GothamMedium,Text="AUTO SAVE",TextSize=9,
    TextColor3=C.dim,TextXAlignment=Enum.TextXAlignment.Left},App.UI.sidebar)



-- Один рисунок Obsidian для всех переключателей. Можно подставить собственный Roblox image ID.
local OBSIDIAN_IMAGE_ID = "120062495150289"
local obsidianPixels = [[020202020202020202020202020202020202020202020202030202020202030203030202020202020202030303030303030303030303020303030303040304040404040404040404040404040404040403040304030404040503040707060607060303030304040506070e090609120c080706030302030503030708080d150f100a090a151e0d0e0f0a0c0e0f0d0f110e0f1013171d2024310a00000003040103030c0705030302090b07060404040604010102020102050201010101010101010101010101020101010e323b7d9358264f40162f3e523f17296c5e4b373e4d4a5971878f9ca7a2aab5bdc5c4babccbcbc4b6a887645d6264754427190d10100f0f0e0e0d0d0d0d0d0d0d0d0d0d0d0d0d0d0d0d0d0d0c0d0d0c0c0c0c0c0c0b0b0b0b0b0b0b0b0a0202020202020202020202020202020202020202020202020202020202030202020202020202020203030303030303030303030303030202030303030404030404040404040404040404050404040504030403030304040504040607070605070403030303040506060c0d07060d0d080606030303020403040609080b130e150b09070d23140d0f0c0e0e100d101312110f12171c1e27220f0100000002030107040c0905030303070c0c0503030305050302010202040505010101010101010101010101010202010303000a2f84937c606c451a2e577f5b323c604239678557555b718794aabfc1bab2afb1bdcfd7d1cfc8c6cccac1b3aec3d4d9bf50190c0d11100f0e0d0d0d0d0d0d0d0d0d0d0d0d0d0d0d0d0d0d0d0d0c0c0d0c0c0c0c0b0b0b0b0b0b0b0b0202020202020202020202020202020202020202020203020202020202020202020202020202020203030303030303030303030303030303030303030404040404040404040404040404040504040403030403030404040404050707060607050304030304040606080c04060d0f07060403020202030403050808091214231409080d16140c0f0e0d10110f111518111113181c1a232118150700000002040003020c0a0705030403070b07030202030505010102040202050301010101010101010101010101020102040405105d7b6c7c5d7a56242f354d75a8b88b644e47656c54576c83a3b2bec6cbccc6b9b3b4c3d7e2e1d7cabfb9b8b5b6b7bac29f7652200c0d100f0e0d0d0d0d0d0d0c0d0d0d0d0d0d0d0d0d0d0d0c0c0c0c0c0c0b0b0b0b0b0b0b0b0b02020202020202020202020202010202020202020202020202020203020202020202020202020203030303030303030303030303030303030303030304040404040404040404040404040404040403030403030304050403050607070608050203030304040506070a05050b0d09070404020202020503040809090f0f1f1d0a0a0d13180f0e0f0e11141014181c120e11191c1c25231b0b12050000010302000201080d0b0605040305040504020202030502020101020202030101010201010101010101010102010205040503131e5c67733d6e4224383259a7dcc297895b5399786e74757590b1cedcddd9d3cdc1b6bbccdbe3e3d9cdc6c5c5bfb7b2b0b2c2bc8849120b0d0e0d0d0d0d0d0c0c0d0d0d0d0d0c0c0c0c0c0c0c0c0c0c0c0c0b0b0b0b0b0b0a0a020202020202020202020202020202020202020202020202020202030202020202030202020303030303030303030303030303030403030303030304040404040404040404040404040404040404040403030403040503050607070507060304030303040506060704050a0b0809040403020202040404070a0a0d0f181d0b080b141d171010110f181415151c140e13191b1d27251f0f0d120500000603020001000707080a0503030405030703020202030405010201020202020101010102010101010101010202040803050611040f2d4d4c406d3f373d3840943a3d7a8d6b9787747b9187768da7c1cfeaf4eee3ddd7cfc6c6d2dfe7e5d4bfbec8d4dadddae5fbf4a9571f0d0d0d0c0c0c0c0c0d0d0d0d0c0c0c0c0c0c0c0c0c0c0c0b0c0c0b0b0b0b0a0a0a020202020202020202020202020202020202020202020202020202020202020202020203030303030303030303030303030303030303040303040404040404040403040404040405040404040303030303030405050304050706050707030403030304040706060403090a0709050303030202040504080a0a0b0d131a0f0b0f131a22121215121b1a0e121d190b131b1c1d28221f27217a2c1000000201010001000406030a060503040403030402020202020f0701020202020203020201010102020201010102040707040409150905050105103a461a120f0d070000060d101105071429270a16201e184ea4def7ede9eae1c6bcc3cfd9f0fef7e8bbb4b1c1d3ad88a9ad731e0a0d0c0c0c0c0c0c0d0d0c0c0c0c0c0c0c0c0c0b0b0c0b0b0c0c0b0b0b0a0a0a02020202020203020202020202020202020202020202020202020302020202030303020303030303030303030303030403030303030304040404030404040404030404040404050404040404030303030304050503040506060507080303030303030508070504040709080706040303030204050407090a0a0d12190e0b0f1316311b1519141519111317160d121919182828252b643e8349140000020200000100040f040608070503040403050302010103020502020101020202030201010102010202020202020b0b0605060f07070705040200040404040303040302020102040303050403010100020001176ccdfbfff7e5da7b3d4f698a8f8e38170e0d0d1903030402111c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0b0b0b0b0c0b0b0b0b0b0a0a02020202020202020202020202020202020202020202020202030302020202020303030303030303030303030304030304030303030303030404040404030404040404040404040404040403030303030404050405050606050708030303030303060907050303060a0b07060402030302030503060a090a0d0f150d10121a17331e0f13141318171c171c0f12181815252d2e29426456435d0e0000010201000201001e17090605060503050504040302020204030402010101020203030202010101010202020202070b0805050a06070605050304050a08060404030304030202050602010405050404030403000018517b4d2c48381b0001020301240b030403070e0707060a310f0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0b0b0b0b0b0b0b0b0b0b0a0b0a0b02020202020202020202020202020202020202020203020202030303030202030303030303030303030303030304030304030303030304040303040404040404040403040404040404040303030303040505040405050506060703030303030306080605040306090b09050503030302030504050809090d171210151515182a21140e16131314221c1b1012181a16232e31311f0406884c4d0e010001010200010200010f1c080506070403040409040203020303070501020202010303030303020101020202020305090a05070706060504040304050907060404030403030202020303020204040404030303020404000425161f5e45080b0d0a071415040504020d09070606040d0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0b0b0b0b0b0a0b0a0a0a0a0a0202020202020202020202020202020202020202020202020203030302020303030303030303030303030303030403030303030303030404030404040404040404040403040404040403030303030404050303050505050605030303040304060704040603060b0e0906050403040403040504070809080f120c1416141d27201a1011161613221a191011171a181f2b2f35210201024e643e0701000100020000000102030e1106050607060303030a0402020203040402020202010203030304030201020302020406070b0808070605050404030406070707040404040303020202030302020102030303020203030303001c75888f780f130e0c0a06170b050405030707070b070f100c0c0c0c0c0c0c0c0c0c0d0c0c0b0b0b0b0b0b0b0b0b0b0a0a0a0a0a0a02020202020203020202020302020302020202020202030303030202030303030303030303030404040404030303030303030303030303040404040404040404040404030404040403030303030404050403040505050604030203040303050604040603070c0e0905050503040505040505070808080d191010111016221d2015121b18141f1817111115181d212d2c2e1f03010201165016030103010001020000000106050e0d0705050605030205060202010202030204040202010203040304030101010203030506070a09070706050504040506060606050404040303030302030302010102020302030603030302030210364a261b17180f0b040b110803050408102317071b210b0c0c0c0c0c0c0c0c0c0d0d0c0c0c0b0b0b0b0b0b0b0b0b0a0a0a0909020202020202030202020203020202020202020202020202030202020303030303030303030304040404040403030303030303030303030303040404040404040404040403040403030303030404050403040405040505030303040304050503040605080c0d0906040504030405040404060809080a140f0e0e1019222226190e1d1912211b16101414181f2230332c2e0600000101000e0b0602070300010101010100080c0a0c0904030404030202040a0102010201030604040301020104030303030201010b0805070709070707070605040405050707070605040404030303020203030202020202030304040304060303000a1e565f1d2f140f08081537170505050a0f0d09040a110c0c0c0c0c0c0c0c0d0d0c0c0c0c0c0b0b0b0b0b0b0b0a0a0a0a09090202020202020202020202020202020202020202020202030302020203030303030303030304040404040403030303030303030303030404030404040404040404040404040303030303030304050403040404050404030303030303050504040606060b0b0a0703040503030606040406070808080b0f100f0f161a1f2a1e0f1c1d111e1f1510151a181f1f2c452a120100000000010100080802080500000201010101050c0b0a1008040403030202020504010101010104070504020201010202020302010105080606070705070708060404040505070807060504040303030302020203030202020202030202020405040301023977701e1a13100b06053c1a040504080c0a09070a140d0d0c0c0c0c0c0c0c0c0c0c0c0b0c0b0b0b0b0b0a0a0a0a0a09090902020202020302020202020202020202020302020302030303030302030303030303030304040404040404040303030303030303030303030404040404040404040404040403030303030404050403030404050504030302030403040504030508060a0c0907040505030405070504060809090b0c0f10111315171d3023111c1d111d1b130e121e19242a2d26201404000000000001001121080203060100010102020005170a080a0b070403020101010207020101010101090604030503020202010207050203060606090705080807050404040505050807060504030403030302020302030302030303030303030302050807050313281c1214151708031613040505060c0d0b08080e140b0d0d0d0c0d0c0c0c0c0b0b0c0b0b0b0b0b0b0b0b0a0a0a09090902020202020202020202020202020202030302020203030303030303030303030303030404040404030404040303030303030303030303040304040404040404040404040403030304040405050303030405050403020303040404040403040a070a0f090604030504030507060406080a0a0a0d0e0f0f1315141b2b20142024141f1d110e101616202f322c090e090001000000000101040b090301050200000101020000131f0c090c0a04030201010101040601020102020304040304050302020201060a06080506060808050608060505050404040404070705040303030302030303030303030303030303030302020204070c120912141a16152b1a07060b060406060a14110c0a0c40130c0d0c0d0d0c0c0b0c0b0b0b0c0b0b0b0b0b0b0a0a0a0a09090902020202020203030202030202020202020202030303030303030303030303030303040404030404030404040303030303030303030303040404040404040404040404030304040404040404040304040504040303030303040404040404080d070808060504050504050707040507090b0c110c0f101314161d261c122227171f201111121714192e34200f171100000000000001010304050a03010604010001010201001c1d1d110c080403020101010103030202020203030503030202060303030201070d120c0706070805060807060505040304030406080705030303030203030303030303030303030403030303030302020407213f371d1121310a08080705050707181813100a34440b0c0c0c0c0c0c0b0b0b0b0b0b0b0b0b0a0b0b0a0a0a0a09090902020202020203020202030202020302020202030303030303030303030303040404040404040404040403030403030303030304040404040404040404040404040403040404040404040403030404050504030303030303040404040406110a0506060504040604040608060505090c0c0e0e0d101514151b221b181f2a241a1d1110141c191c2d2d160f1b2a040000000000040402030305060402040701000201020200121816120e09050403020202010202060202030201020302030302030303040302080d1509080509060708070606050404040404060606050403030303030303030303030303030404040403030303030304050619292c23282612070809060707050b3236271d112a260b0d0d0c0c0c0b0b0b0b0b0b0a0b0a0a0a0a0b0a0a0a0909080202020202020302020302020203030303030203030303030303030303030404040404040404040404040304040303030304040404040404040404040404040404040404040404040404030303050505040303030303040404030304060809050606070404050505070705050507080c120e0e101516181c19181a2225331f17100e0d1c1d1a2a35170b173211000000010201020404030303010302020603000101020200030e0f0c0a0808050403030202020202040102050201010102050304040203050204080a09090608060706070607050504040404050605050404030303030303030304040304030303040403040404040506070705040e282423270c090c090a08050615214a3a161535190c0e0d0c0c0c0b0b0b0b0b0a0a0a0a0a0a0a0a0a0909090803020202030302020303020202030302030303020303030303030303030304040404040404040304040304040303030303040404040404040404040404040404040404040404040404040303040405040303030303040304030304060707050606060404060805050705050505060a100b0d121614131f1c1a171f262f2818120f0f161c1c27200f132129130101010101020102010202020201020203050300010401010000040d0a080a090604030302020202010703020303010302010202020403020304060d060708070909060606060805050504040404060606050303030303030303030305040404030303030404050504050607080809090f2436430e10190c0b0a08070f0f0d2256637f572b0c0d0c0b0b0b0b0a0a0a0a0a0a0a0a090a0a090909080802020203030302030303030202030302030303030303030303030303030404040404040404040404030304030404030303040404040404040404040404040404040404040404040404030304040505040303030303040404040406090906060506040304060605040304050606050f0b0a1318181219241e1b1c18322416171013191a1d23160b0f1b2226000101010202010101010101030101080d0304030201030100000000060c0a08090605040304030202010306020202020303010202020303050203030809080908090907070606050505040404050505060506040403030303030303030304040403040303040405050707080808090d101f352c49221c26110c0c0e0c0d180f042d97d2b5783a0a0a0c0c0b0b0b0a0a0a0a0a0a0a0a0a0a0a0909080802030303030303020302030302030303030303030303030303030303030403040404040404030404040404040304030303040404040404040404050404050404040404040404040403030405050504030303040403040404040708090706060504020507050303040405060608090b060f1b1c10131c1e181b152e2a151a1112191b1f1d0c08101d1f1201050901010302010201010100020303080b0603040201010100000000000a0b0707070706040403030202010202030302020305020102020204050404080a0a090e0e08070806050509040504040506070404040504040403030303030303030303030304050606060607080909090c0f1847514a3d3823161820110f0f0e1114110d1b6298aeac88220d0d0c0b0b0b0a0a0a0a090a0a090909090908080303030303020203030303030302030303030303030303030303030303030404040404040404040403030304030303040404040404040404040404040404040404040404040404030304040505040303030304040303030406070807070706040304050403030403050606090908080d1d1b15172128181c16303215161111171b1c110a0c0f1821190301020201020202010101010100010405040205050b010100020000010000040c0807070807050404030203020202020303030302020202030202030603070c0a0b080809090606060606040505050504040403030405040404030302030202030403030404050506060707080808090b0c0e05032344484a2e1f2c2e1b130f11181b1b220a363271baa53110090c0b0b0b0a0a0a0a090909090a090808080302030303030202020303030303030303030303030303030303030303030404040404040404040404040404040404040404040404040404040404040404040404040404040404030304050404030303040404040304050607070707070705020305020202030405060508090608070e161413232d221611273014131210161d260e09090d1c27180b01010101020202010101010100010205060401030b0606010102010000000004160a08070c0707040404040303020202020503030301030201020302060d080f090a0a0a08070c070506070605040405050304070404050504040303020203020303040404050606060708090807080907040303021329536e685d3c302a2a1b0d19292b210e14251215223b673a0d090a0b0b0a0a0a0a0a090a0a0909090902020303030202020203030303030303030303030303030303030303030404040404040404040404040404040404040404040304040404040504040404040403040404040304040304050404030303040303040403040607070706070606040202020203030406060508070607080a0e060e292b221d13212c1412111018201a1304090c15221e1100010101010202020102010200010203050402010104050e020101010000000005311b08070a0a0706050403030505020202020202030202020402020202050c100c0b090c0807090805060607070404040404050705060505040403030303030403040504060606070a08090909070505040403050806002451799a7f50432a30311e39351f15121f1b0908070c1c142f2b0a090908090a0909090909090909020202030303030303030303030303030303030303030303030303030303040404040404040404040404040303030404030404040404040404040404040404040404040404040404040404030303030404030303040607070706070705040202010203030405050507090606090a0c0a0a25251917131b2d171110111819141608080a121f180a01000001010202010101010101010101070401010002020107040104020100000002030e1006080b0807050403030404020201020202030303020203020202020105130d0a0b0c07070907050505070605040404050405050404060404030303030303040504050606070a0909080806040404050a080506080706275e84886c58462e1a1a18163067641a0f0c0d1519329d8429191520170b090a090a09090909020303030303030202030303030303030303030303030303030303030303040404040404040404040404040404040404040404040404040404040404040404040404040404040405040404030303040403030304050608070607070403020202020304030505050708060608090b0f09141f0e161b24282113120f141415150a090c111a171100000101010202010101010101000101040601000102070c0d06050202040201000004060408090909090605050303030303020201030303020303020203020202010412100c0a0c090606070505050507050505050404040405040405050404030404030706060505050c080a0b0704050404060b0e07080808081119144062787874584a291f419cb176252912111f35544d1f18131655af4a0d090a0a0a09090903030303030303030303030303030303030303030303030303030303030404040405040404040404040404040404040404040404040404040404040404040405050404040304040504040303030404040303050506070605060804030202020203030305050406070606080a0a0c0b0d150e0f28282e1f0f11100d1213170f090c101a1914030000000102010101010101010101010102020101020507040706060201090b04000504020201040e090707070504030303030302020202020303030301030302020201040e110d0a0a07060706070405050607060405030405050505040405040404040507060605050708070605050503040608060608080a0b1a15130a2d5568777d756656575f664b6265462d1314223b533e2d1f232b341d1a11060a0a0a0a09030203030303030302030303030303030303030303030303030303030304040404040404040404040404040404040404040404040404040404040404040404040404040403040404040303030304040303050606070605060803020202020203030304050506070608080b0a0b0b0c0e0e0a1a301e28120e060821151810070c1116171b0b000001010201010101020101010101020102020101040704000003090400010b181a040201020202060807060906050403040303030303020302020203030202030202020205151509090807060605040405050606040304040504050505040404030405050506050607060503040404040404070e0a07090d13191c1b272e21408c856b9d947b807e8f4a3d69b0a95b28101b221b233b49413a322939431707080a0b020302020303030303030303030303030303030303030303030303030404040404040404040404040404040404040404040404040404040404040404050504040404040404050404040303030404030304060606060606040302020202020203020504040607070807090b0a0a0b0d0c0c0d130e23180f05031c1c120f080b0d16191506020100010202000001010101010101010101020101030505000001040708030103091208050302010100011018100706050504040403020402020301020203030302020202040311130e0807070606050404050404040505030404040504040603030404040505060a0d0c04070805040405050609080a0e14181d283027201b1f25345a9dafbdc1ac9bb0d4a26b6db4c7a258201015232a343f4a47444a5c3f27250f070202020203030202030302030303030303030303030403030303030304040404040404040404040404040404040404040404040404040404040404040404040404040404040504040303030304040304050606060606040302020202020202020304050606060708060a090a0b0c0c0d0c0e0c0c140d03051a19100c060b0f1316140700010101020201000101010100010102010102020103030402000001111a1002050b08050809080600000000071c130a07060506040404020203030302020202020303020202030305120a0808070506060405040304040405040605050404030404040404040505060a0505050607040404040612090a11191f2737332434362d31291d123ea4cfc9babfbfd8e7cc937587a5925f473b292d334e3e48646b818db4d4c29b0202030303030303030303030303030303030303030303030303030404040404040405040404040404050404040404040404040404040404040404050404040404040404040404030303030404030505050606060705030202020203020302030505050707070807080a0a090c0d100e0d110c0e130308211e100f060c101414140900000000010200000101010101010101010101020103030402000102040805151d0b0d0b090607080903000000010e0f0b0b090605060604030203050202030202020203020204050303110f08080908060505050403040404040504060705040403040607070604030303040405050507070507080b111a21232b3d362b2a2e3346413f1e1d17114887b8c9c3c3beb9b09a8c838d8c9a97785a4c49567e9197a7b1b5b4ada50203030303030302030303030303030303030303030303030303040404040404040405040404040404040404040404040404040404040404040404040404040403040404040404030303030403040506060606060603020202030303020303040506060607090707090a0a0c0e100f10150f0d120f0728191213080c101c1a191d0000000001010000000101000101010101010101010203030101010205060500185415070c0c0505060705010000000008150d0a0a08060605050303030402020302020202030404090404040c0c09090807050404050404050404040303050506050504050605050404040404050506070c08090b11171c212c3941301a1819202f3b2a2a1e12184d4309255c8cb0aab3ae9c9ba0a5aab0baba9dcec0b2a5a0a1a4a7a79f969402030303030303030303030303030303030303030304030303030404040404040404040404040405040404040404040404040404040404040404040404040404040404040404030303030404040606060606050402020202030303020304050506060707080707090b0a0b0c0e110e15100d12181b2c1b0e140d0f101315131d110000000101000001010100000101010202010102020302010301030405080f0c1066281b0b0906030204040302010000021b150f0b0a0908070604040403030202020202020205120e08040504080a09090706060505050404040303030303040504050405050404040304040506060709140b0c131b252f2b2b2c2b130e1622201111100a10153b778e8d908c878785a6c9dde8eae4dfd9cfc9c4cbd0dbd4ccd2dae0e1e4e5e7030303030303030303030303030303030303030303030303030404040404040404040404040404040404040405050404040404040404040404050404040404040404040404040303040404040506060605050403030303030203030305050405060607080807080c0a0b0d0e100c0f140c12171512170b110b0d1113141510010000000000000001020100000001010101010101020303000303040608090709171c65291d1607050305040706030101000001060d0b13180c08060607040202030303020202020322110f0704050506080d0907060605050504040404040404040304040405040504040707050506080d131012161b252b2c2a21180d131a1a16100b0b0a0f3c7a8b81b3d9d3d0d1d0d6d8d9d5d5d8d1cfd1d4d3d4d7d8d7d3cdc8a96f5651666f0203030303030303030303030303030303040403030303030404040404040404040405040504040404040404050404040404040404040404040405040404040404040404040403030304040505060505050403030303030302030405050305060607070707080c0c0a0c0d10100c0d0a0e151906091215120e121310141a0400000000010001010100010000000101010102010202020101020407080d0d0b04010c3a291f1d1d09040706060b0401020201000504040e1b160e0c08080503030203020304030301070c100f09050605060a0908070606050505050404040504040506040304040506050a0a07060a0e1319181c21282a241f1514141c1e201c0f0d162136679b8d85a7ddf3f1edecefeee8dccbb9c0b9b2bbc9ccd2d8dad6d4c06214000000000002020303030303030303030303030303030303040304040404040404040404040404040404040404040404040404040404040404040405050504040404040404040404040404030404040405060505040303030303030302030404030405050607060808080b0c0a0c0e110f0b0c0a1116160f050d15130f100e0f141f1e01000000000000020100010100000101010101010202010003040306080c0d0c090105050119201e1f210e0403010d0b02000200000406040305080b0c100905040304040203030302020206090d0d090705030606080808060605050404040404040506040404040506060706080e1613131518181e27281f140f1618171d291f141c26365280918596c1dee5f1f5ede6e1dedbd4cbc1b4babbc8deeff4e9be49250d140f0905050303020303030303030303030303030303030303040403040304040404040404040404040504040404040404040404040404040404040404050505040404040404040404040403030404040505050505040303030303040303030405040405050507070708080a0c0a0c0d11110c0d0a0f15140f0408151611110d0c1416080208000001010001000101010000000100010101020201000208050607070c090b02010203050817211c181a100101051810030000000209060605050403120c090604040505030608020305050a080a0c0a0d0605070607070706050504050504050404040505060808090908090b0e1013171b1c1c1e1c131010121522291d19202c3a455986958ba1c4d5cdafd2ebe5e2d3d3e3dcd3d7d8ddc4bfc9aa7733230d02030f1e10080504020203030303030303040403040303030404040403030404040404050504040404050404040504040404040404040404040404040404040404040404040404040404040404030404050505050504040303030303040402030304040404050505070607090a0b090c0e11100d0d0b1017130e0c08161c150e100e12170a000001010101000100000101010000000101010102020000010205080a0506080a040001040502000117121916160800000816100201030004090705040404050507130905070906050606091c090a0c080b0e0a0605060506060606060505060505050505050506080a090a0c0b10141f11161a20221a150f0f12131c19181c2a343b414f6490999da9bdc5a884b3e0f0f8dcd4f1efe3dbdce7eff2f6a90b06130e0f09050518190b0505030303020203040303040403030303030304030303030404040404040404040404040504040404040404040404040404040404040404040404040404040404040404040404040504050505050403030303030303030303030404040405060506060708090c0a0b0e0e0f0b0a0e1513120f11091a10150e0b0b0e1307000000000100000001000101010101000101010101010000020303050807040608050001040502000000010308171f1c0b020103110e070805010a0b07040303030404070606060808080b0c0e080b08080b07090a0706060607050706070605050505050605060708090b080b0c0f1c1915171c201e15131614121022221e2c36383e42516c96a39da0bfaf838abfdbe9fbf5f6f9fbfae2c3a28e815b90741d0c0e1d160d090605181505080903030303030303030304040404030304040303030404040404040404040404040405040404040404040404040404040504040404040504040404040404040404040404040405050505050503040303030303040403030404040405060506070808090a0c0c0c0e0c0b090f1c15100c110d080b10100f0a0c1106000000000101000000000000000001000100010101000001010203040505030506080101010302010100000d17040813181b0d010001090e0d0b01050a070403030303040606060506070c0e12180d0a0e0c0a101206080806050705050707070605060506060708090a090a0d0f0f131915161e251f18202c201c1c16283d3d3a383944606f9aa69398b194779ed0dad3d5e2f6efdbb2892a0f0302230a125d480a1a1f220f0b0f0406141306080303030303030303030404040404040304040303040404040404040404040505040504050404040404040404040404040404040504040404040404040404040505050404040505050505040403030303030404030404040404040505060607070809090b0d0e0c0b080b1818120d1115090c1216170d0911060000000000000000010000000000000000010101010001000101030404030304060809010100000101000000030f0b060509101611050101080b0702000307050404040304050404080305080b1116111815140b080807080807070806050607070707070606070808090a0b0f14141314121a233b322e26231a181d2e323d3c38363a4b697793998996a58683b6c6b6ab999a9d6731130400010408090c0d0b0f3f100c2814160c0c15080a100c0603030303030303040303030404040303030403030304040404040404040405040404040404040504040404040404040404040404040404040404040404040404040505050505050505040304030303030404040404040404040504050607080809090a0b0e0f0c08091312100d10180b0911121c170a1212010000000000000001000000000000000000000001000101010103050503030304080400000000020100000001021a10080809090911130c02000912060201090b05040605040403040303040505071212373c2b140c080809090908090706060806060707070708090a0b0c0f11151415172a31323f2e1a1b1b17254b4e3f35333743536a7d92898ca2b1978cb3ac917d7c591b060000040e02020409090d11090400100a08151a1a0f1c150a090b06030303030403030404030404040404030404040404040404040404040405050404040404040405050404040404040404040404040404040404040404040405050405050505060606050403030403030304030404040405040504040607070808090a0b0c0e0e090914140f0f13190b070d171f261a110f0500000000000000000000000000000000000100000000000103030406020103030b0b00000000020200000000020036421c0f09090706071a230d05120d0903030c0e0706060504040303040304060604041117231c1a120b09090b0807090c0c09070a070809090a0b0d1013151612161f1e1b12211c111c221d35464a3d3130384251677a86819eaab0a896a19c8f81a36a08010404030b0d03050c0909090801020102111515131a130b1a130a08080303030303040403040404030404040404040404040404040405040404050504040404040404050404040404040404040404040404040404040404040405050405050505050605050403030404040304040304040504040404040506070809080a0b0d0e0e0b0a12130d0e151b13040a171f1f1b130e0304000100000000000001000000000000010101000101000102020404020102040503020000010103010000000103071b5030251f110d0a08060d180903040602030c0c0908070706040403030303040607060206080f1c1f0c090e0c0909090e0c08090e0c09080b0d0f1114181414141312121414161c2d54423e474638333b3d42576c736b719a9fa1a7a2908fb3cac16f0d000203030309020106150b060604020101010127261613191108100d090903030303030404030304030304040404040404040404040404040405050505040404040404040404040404050504040404040404040404040404040404050505050505050505050403030404030304040404040405040504050506070708080a0b0a0b0c0a0c10150e0d14171009070d1f15141d170101010001010100000100000000000000000101010101010101010304020202030200000000000102010000000001050b0c4e5f453b32150c090811170d0c09020101030208070809080605030303040404050406070506070a061d2f2d140c0a0b0d0b0b0c0e080b0c17120f1010110f0d0e1313151b2a3f4d422f3d3e3e3f39363c5b6f6f657d999b9a90838a99b1bda23a08040303030203050203080e0404040402010204042d792d1b1d120b0a130e0a03040303030303040303030404040304040404040404040404040405050504040404040404040404040404050504040405040404040404040404040404040504050404040504040403030403030404040404040404050504050507070909090b090a0a0e0e0e120d0e17170f0507080e19141021050000000002030000000000010001000000010000000101010102020302010203010000000000010201000000000103080b09091e192b473720130d1411150d0b0a04050102080906070807060504040404040405060504040505041c291617150f0c0c120f0e0e0b0b091113100f1010121313132336434b4e4c39383d43413536476972665f89978d8383808a9f8e917e1d0309070503030209050102070402020203030305070c07161713303b21110a151604040303030303030403030304030304040404040404040404040404040404040404040404040404040404050404040404040404040404040404040505040504040404050404040403040403040403040404040405050505050607090a090a080908090c100e0e0e12130f0b0a08090e10100a00000000000104000000000000010100010101000100010101010202010101010200000100000000000100000000010203060805040e0d091a3b422719130d1115100a0a0d0b02030c090706060606060504050504050404050505040505090f11292e13100d0c0f12120f0e120d111412191e1d212d404f4b46444142474336353b445b6f6f697f87868c918a868b83836714040707050404080608030102040202010503030405070a03010c14143048210c08100404040303030403030303030303030403030404040404040404040404040404040404040404040404040404040405040504040404040404040404050505050505040404040404030404040403030404040404050504050505060809090a0709080a0a0e0d0a10150e0b0a080a0a0f0f0a0c020000000000020100000101010001000000010000010101010202020201010201000000000000000000000000000101010505040403252f0e0e0e22342b18110c0e0f120f0b0c09030f070c070606060706050405050404040507050605080b131a2f2113141c211719191916171f271d1e1e1e283c555140423d41423d332e3a434f5a5e5c758d8b8a8b878c9d9f92802c0203070607040403040505020103040303030402030304050a05050e1d120c1a3a2b191004040404040304030303030303040304040404040404040404040404040404040404040404040404040404040404040405040404040404040405040404040505050504040404040404040404040304040404040405050505050607080a080709070a0e0c0b0c0f100d0f080a0a0c0e0a2e200000000000010200000000010001020101000001000101010202020201010101000001030000010000000000000001010605040304031d4213100e08122a1f1911120c0e0f0e0c0b110c02070c0906050606060909060505080507060708090b0f161c251d122a293732292d2d20201e1f222f41433e3b3d464b443d31292e393c4656615871919d9e949a9fa1abc5be57000305060706060403050505010404030403080801040303030807080949643419222e3026040304040403040303030403030403030404040404040404040404040404040404040404040404040404040504040505040304040404040404040404040405040504040404040304040404040404040404050505050504040606080908070906070c0c0c0e0d0b07100b110e0b080b0b230400000000010201000001000000010000000101010101010102020201020101000001020000000000000000000000000204040404030507000d0f0f10130e11151514100d0b0a0c0b0a0a0604110d090606070607060807070505070608090a0b0f14182a341a232c353a3429251d1c2436424b4f474439403e372d25262f374147424d5985a19d98a0acb1c2d9c0692903040605070506050403060405020203030303050505050404020608080a1772b256302221260304030404030303030304030303040404040404040404040404040404040404040404040404040404040505050504050404040404030404040404040405040404040404040304030404030404040404050505060505040605070a09060a07060a0c0c0c0b09082119130a0c08080c0a000000000001010201000101000000000000000101020101020202020202020100000001000001000100010000000001010203030403030405030617120e100e0c0f11151e0e0b0b0b09080c14161b07090807060505060c0807070608080d0f0e0f13161c1d22241d1f2223211b22303838373d353737322c26232020273037403d3a56708f9a9aa2b0b7bed1cd702c3b2402050b0a080305060504060506030203030303030a0a05060302070a0a0e152e28103444293a04040404030403030403030404040404040404040504040504050404040404040404040404040404050504050505050404040404030304040404040404040404040404040403030404040403040404050605060504040504030808050707070a0c0c0c0b0a070f2114100503040f0e02000000010001020100010100000000000101010101010101020202020101020001020000000000000101000001000001010303030302030605050314160d0c0e110e1012141412100c0b0a0c141b110b0a090705040607060707080a0a0e111412141818181610131a1c1b1d2d3a332e2f363931271d17171a1d232728282c2e304173918e8c91a2b9c9d9ecff9e1b6ba125050f0d0904030507060505060402030304040406060606060304090b0c0d130f0d2d5d8a6037040404040303030303040303040303040404040404040404040404040404040404040404050404040404050505050504050404040404040404040504040404040304040304040404040404040404050605060505040505010709030507060c0d0c0a0a0a0a0e12020a070606080e04000000010101020201010001000000000101010101010101020202020201000001010000000000000101000000000000010204030303020509080404086852191213120c11130d2a1d0b0f141511131d251918061924090806090b0d11100f101716191c17171616161b242c2e2b2d373c372e1f151212151b222626232021273a4d5d71838d99adcbddd9dccc865cb0d962000920150404040609070504060302030506050506060508060306090c0d0f170d062b53603611030404030404030303040404040304040404040404050404040404040404040404040404040405050505050505050505050404040404040405040404040404040404040304040403040304040405060606060504050501060a04050606090b0b0b0a090708160703040506080c1502000000010102020301000100000000000101010001010202020202020201010101010000000000000100000100000000020504030303030509090a0804adbf7e401c141722190f090e131c16181a1b233a5b35181514131717110e121710100e1c20221712141b20221f22343b322d2a1e13101112141a2325201a1b1d22313c4658819b94a3ccf5ffd9843909000422541714171908050505060a08040404040304070707050606060a0703060a0e121913070801010400000303040404040404040403040404040404040404040404040404040404040404040404040404050505050505050505050504050504050505050504050404030404040304040404040403040405050506060504050601030806050605080b090c0c0907071110040506050609182400000001000202040100000102000000010101010102020202020303030202010103020000000000010001000000010102020404020304060605080c081135196f933c443d4b3029211518231b18162024325e49492d100e1830291a1d29191014211c192022202122233658452515110f0f101216181c201c151418202a29283c6a838f9ebaecffd27e28030104060503070a171a1208050606060b0a040404040405090907060706070c0a080c131b1e1e070903020301010103040303040403030404040403030304040405040404050404040404040403040404040405050505050505050505050505050505050505050505040404040303040404040404040404040405050605060604050703020304050705080c0a0a0f0a07070e1a09050606050a0c1d04000000010102040300000001000001010001010201020202020203030201030001050400000000000100010000000202020305040305060807070608070200000019126d99452c3f5140222b2e272515142849575a413e2e231e22171c312e121923272c292431413d402e1e12100e1010101113161a1c181412152028353e647a838e94849e8e4911000205060806050c1306090b0f130b0606060b0c0804050506070a0808070909090b080b111a2a1313150b050601020101]]
local tileWidth,tileHeight=296,56
local sharedImage
if OBSIDIAN_IMAGE_ID=="" then
    local ready=pcall(function()
        sharedImage=game:GetService("AssetService"):CreateEditableImage({Size=Vector2.new(tileWidth,tileHeight)})
        local rgba=buffer.create(tileWidth*tileHeight*4)
        for idx=0,tileWidth*tileHeight-1 do
            local n=tonumber(obsidianPixels:sub(idx*2+1,idx*2+2),16)
            buffer.writeu32(rgba,idx*4,4278190080+n*65793)
        end
        sharedImage:WritePixelsBuffer(Vector2.zero,sharedImage.Size,rgba)
    end)
    if not ready and sharedImage then sharedImage:Destroy();sharedImage=nil end
end
gui.Destroying:Once(function() if sharedImage then sharedImage:Destroy() end end)
local function decorateToggle(row)
    local skin=new("ImageLabel",{Name="Obsidian",Size=UDim2.fromScale(1,1),BackgroundTransparency=1,
        ImageTransparency=.37,ScaleType=Enum.ScaleType.Stretch,BorderSizePixel=0},row)
    corner(skin,12)
    local id=OBSIDIAN_IMAGE_ID:match("%d+")
    if id then skin.Image="rbxassetid://"..id;return end
    if sharedImage and pcall(function() skin.ImageContent=Content.fromObject(sharedImage) end) then return end
    -- Встроенный силуэт камня для клиентов без EditableImage.
    for col=0,39 do
        local stops={}
        for k=0,15 do
            local x=math.floor((col+.5)*tileWidth/40)
            local y=math.floor(k*(tileHeight-1)/15)
            local index=(y*tileWidth+x)*2+1
            local n=math.floor(tonumber(obsidianPixels:sub(index,index+1),16)*.60)+9
            stops[k+1]=ColorSequenceKeypoint.new(k/15,Color3.fromRGB(n,n,n))
        end
        local strip=new("Frame",{Size=UDim2.new(1/40,1,1,-6),Position=UDim2.new(col/40,0,0,3),
            BorderSizePixel=0,BackgroundColor3=Color3.new(1,1,1)},skin)
        new("UIGradient",{Color=ColorSequence.new(stops),Rotation=90},strip)
    end
end

function App.Section(parent,title)
    return new("TextLabel",{Size=UDim2.new(1,0,0,24),BackgroundTransparency=1,
        Font=Enum.Font.GothamBold,Text=title:upper(),TextSize=10,TextColor3=C.dim,
        TextXAlignment=Enum.TextXAlignment.Left},parent)
end

function App.Card(parent,height)
    local frame=new("Frame",{Size=UDim2.new(1,0,0,height),BackgroundColor3=C.card,
        BorderSizePixel=0,ClipsDescendants=true},parent)
    corner(frame,12);mkStroke(frame,C.stroke,1,0.25)
    return frame
end

function App.Button(parent,caption,callback)
    local button=new("TextButton",{Size=UDim2.new(1,0,0,38),BackgroundColor3=C.card,
        BorderSizePixel=0,AutoButtonColor=false,Font=Enum.Font.GothamBold,
        Text=caption,TextSize=10,TextColor3=C.text},parent)
    corner(button,10);mkStroke(button,C.stroke,1,0.15)
    button.MouseEnter:Connect(function() button.BackgroundColor3=C.cardHover end)
    button.MouseLeave:Connect(function() button.BackgroundColor3=C.card end)
    button.Activated:Connect(function() playSound("click");callback() end)
    return button
end

function App.Toggle(parent,title,key)
    local row=App.Card(parent,52)
    decorateToggle(row)
    local hit=new("TextButton",{Size=UDim2.fromScale(1,1),BackgroundTransparency=1,
        Text="",AutoButtonColor=false,ZIndex=4},row)
    new("TextLabel",{Position=UDim2.fromOffset(14,0),Size=UDim2.new(1,-86,1,0),
        BackgroundTransparency=1,Font=Enum.Font.GothamMedium,Text=title,TextSize=14,ZIndex=2,
        TextColor3=C.text,TextXAlignment=Enum.TextXAlignment.Left,
        TextTruncate=Enum.TextTruncate.AtEnd},row)
    local pill=new("Frame",{Position=UDim2.new(1,-54,0.5,-10),Size=UDim2.fromOffset(40,20),
        BackgroundColor3=C.off,BorderSizePixel=0,ZIndex=2},row)
    corner(pill,10)
    local knob=new("Frame",{Position=UDim2.fromOffset(3,3),Size=UDim2.fromOffset(14,14),
        BackgroundColor3=C.dim,BorderSizePixel=0},pill)
    corner(knob,7)
    local function paint()
        local enabled=App.Settings[key]
        tw(pill,TF,{BackgroundColor3=enabled and Color3.fromRGB(64,150,101) or Color3.fromRGB(72,72,77)})
        knob.BackgroundColor3=enabled and C.white or C.dim
        tw(knob,TF,{Position=enabled and UDim2.fromOffset(23,3) or UDim2.fromOffset(3,3)})
    end
    App.Controls[key]={Paint=paint,Row=row}
    hit.Activated:Connect(function()
        App.Settings[key]=not App.Settings[key]
        if key=="antiLag" then ANTI_LAG=App.Settings[key] end
        if key=="sounds" then soundsOn=App.Settings[key] end
        paint();playSound(App.Settings[key] and "on" or "off")
        if key=="detectCode" and not App.Settings[key] then App.Reset("Detection paused.") end
        if App.UpdateStatus then App.UpdateStatus() end
        if key=="autoRedeem" and App.Settings[key] then App.TrySubmit() end
        App.SaveSoon()
    end)
    paint()
end

App.Section(App.UI.pages.Redeem,"Code Sniper")
App.UI.bannerCard=App.Card(App.UI.pages.Redeem,94)
new("TextLabel",{Position=UDim2.fromOffset(16,12),Size=UDim2.new(1,-32,0,16),
    BackgroundTransparency=1,Font=Enum.Font.GothamBold,Text="CURRENT CODE",TextSize=9,
    TextColor3=C.dim,TextXAlignment=Enum.TextXAlignment.Left},App.UI.bannerCard)
App.UI.banner=new("TextLabel",{Position=UDim2.fromOffset(16,33),Size=UDim2.new(1,-32,0,43),
    BackgroundTransparency=1,Font=Enum.Font.GothamBold,Text="WAITING FOR BANNER",TextSize=22,
    TextColor3=C.white,TextXAlignment=Enum.TextXAlignment.Left,TextTruncate=Enum.TextTruncate.AtEnd},App.UI.bannerCard)
App.UI.progress=new("Frame",{Position=UDim2.new(0,0,1,-3),Size=UDim2.new(0,0,0,3),
    BackgroundColor3=C.blue,BorderSizePixel=0},App.UI.bannerCard)
App.UI.statusCard=App.Card(App.UI.pages.Redeem,46)
App.UI.status=new("TextLabel",{Position=UDim2.fromOffset(14,0),Size=UDim2.new(1,-28,1,0),
    BackgroundTransparency=1,Font=Enum.Font.GothamMedium,Text="READY",TextSize=11,
    TextColor3=C.dim,TextXAlignment=Enum.TextXAlignment.Left,TextTruncate=Enum.TextTruncate.AtEnd},App.UI.statusCard)

App.UI.wordsCard=App.Card(App.UI.pages.Redeem,46)
new("TextLabel",{Position=UDim2.fromOffset(14,0),Size=UDim2.new(1,-146,1,0),
    BackgroundTransparency=1,Font=Enum.Font.GothamMedium,Text="Send after words",TextSize=12,
    TextColor3=C.text,TextXAlignment=Enum.TextXAlignment.Left},App.UI.wordsCard)
App.UI.wordCount=new("TextLabel",{Position=UDim2.new(1,-89,0,0),Size=UDim2.new(0,38,1,0),
    BackgroundTransparency=1,Font=Enum.Font.GothamBold,Text=tostring(App.Settings.maxWords),
    TextSize=14,TextColor3=C.white},App.UI.wordsCard)
for _,spec in ipairs({{delta=-1,text="−",offset=-128},{delta=1,text="+",offset=-45}}) do
    local button=new("TextButton",{Position=UDim2.new(1,spec.offset,0.5,-14),Size=UDim2.fromOffset(30,28),
        BackgroundColor3=C.bg,BorderSizePixel=0,AutoButtonColor=false,Text=spec.text,
        Font=Enum.Font.GothamMedium,TextSize=18,TextColor3=C.text},App.UI.wordsCard)
    corner(button,8)
    button.Activated:Connect(function()
        App.Settings.maxWords=math.clamp(App.Settings.maxWords+spec.delta,1,App.MaxWords)
        App.UI.wordCount.Text=tostring(App.Settings.maxWords)
        App.TrySubmit();App.SaveSoon()
    end)
end
App.UI.settingsGrid=new("Frame",{Size=UDim2.new(1,0,0,232),BackgroundTransparency=1,
    BorderSizePixel=0},App.UI.pages.Redeem)
new("UIGridLayout",{CellSize=UDim2.new(0.5,-4,0,52),CellPadding=UDim2.fromOffset(8,8),
    FillDirectionMaxCells=2,SortOrder=Enum.SortOrder.LayoutOrder},App.UI.settingsGrid)
for _,spec in ipairs({{"Auto Redeem","autoRedeem"},{"Detect Codes","detectCode"},
    {"Retry Invalid","retryInvalid"},{"Auto Riddle","autoRiddle"},
    {"Anti Lag","antiLag"},{"Interface Sounds","sounds"},{"System Filters","ignoreSystem"}}) do
    App.Toggle(App.UI.settingsGrid,spec[1],spec[2])
end

App.UI.logCard=App.Card(App.UI.pages.Redeem,142)
new("TextLabel",{Position=UDim2.fromOffset(12,6),Size=UDim2.new(1,-24,0,20),
    BackgroundTransparency=1,Font=Enum.Font.GothamBold,Text="LIVE LOG",TextSize=9,
    TextColor3=C.dim,TextXAlignment=Enum.TextXAlignment.Left},App.UI.logCard)
App.UI.log=new("ScrollingFrame",{Position=UDim2.fromOffset(10,29),Size=UDim2.new(1,-20,1,-38),
    BackgroundTransparency=1,BorderSizePixel=0,ScrollBarThickness=2,ScrollBarImageColor3=C.dim,
    CanvasSize=UDim2.new(),AutomaticCanvasSize=Enum.AutomaticSize.Y},App.UI.logCard)
App.UI.logLayout=new("UIListLayout",{Padding=UDim.new(0,3),SortOrder=Enum.SortOrder.LayoutOrder},App.UI.log)
App.LogLines={}
App.LogQueue={}
App.LogOrder=0
function App.Log(message,kind)
    if not alive() or not App.UI.log.Parent then return end
    local queue=App.LogQueue
    queue[#queue+1]={message=tostring(message),kind=kind,time=os.date("%H:%M:%S")}
    if #queue>45 then table.remove(queue,1) end
    if App.LogQueued then return end
    App.LogQueued=true
    -- Рисуем журнал после обработки события, не задерживая ввод и отправку.
    task.delay(0.12,function()
        App.LogQueued=false
        if not alive() or not App.UI.log.Parent then App.LogQueue={};return end
        local pending=App.LogQueue
        App.LogQueue={}
        local colors={warn=C.amber,error=C.red,word=C.green,success=C.green,info=C.dim}
        for _,item in ipairs(pending) do
            App.LogOrder=App.LogOrder+1
            local line=new("TextLabel",{Size=UDim2.new(1,0,0,15),BackgroundTransparency=1,
                Font=Enum.Font.Code,Text=item.time.."  "..item.message,TextSize=9,
                TextColor3=colors[item.kind] or C.text,TextXAlignment=Enum.TextXAlignment.Left,
                TextTruncate=Enum.TextTruncate.AtEnd,LayoutOrder=App.LogOrder},App.UI.log)
            App.LogLines[#App.LogLines+1]=line
            if #App.LogLines>45 then table.remove(App.LogLines,1):Destroy() end
        end
        App.UI.log.CanvasPosition=Vector2.new(0,App.UI.logLayout.AbsoluteContentSize.Y)
    end)
end

function App.UpdateStatus(message,color)
    local s=App.State
    App.UI.banner.Text=#s.words>0 and table.concat(s.words," ")
        or (s.collecting and "WAITING FOR WORD" or "WAITING FOR BANNER")
    App.UI.progress.Size=UDim2.new(#s.words/App.MaxWords,0,0,3)
    if not message then
        if not App.Settings.detectCode then message="DETECTION PAUSED"
        elseif not s.collecting then message="READY"
        elseif s.attempt then message="SUBMITTED · "..s.attempt.code;color=C.amber
        elseif s.retryTarget>0 then message="WAITING FOR WORD "..s.retryTarget;color=C.amber
        else message="COLLECTING · "..#s.words.." / "..App.MaxWords end
    end
    App.UI.status.Text=message;App.UI.status.TextColor3=color or C.dim
end
-- Статус без явного сообщения обновляется отложенно и не чаще раза за кадр,
-- чтобы ввод и отправка не ждали отрисовку интерфейса.
App.UpdateStatusNow=App.UpdateStatus
function App.UpdateStatus(message,color)
    if message then
        App.StatusPending=false
        return App.UpdateStatusNow(message,color)
    end
    if App.StatusPending then return end
    App.StatusPending=true
    task.defer(function()
        if not App.StatusPending then return end
        App.StatusPending=false
        if alive() then App.UpdateStatusNow() end
    end)
end

-- ==================== REDEMPTION ====================
function App.GetCodesUI()
    if App.Box and App.Box.Parent and App.Confirm and App.Confirm.Parent
        and App.Box:IsDescendantOf(PlayerGui) and App.Confirm:IsDescendantOf(PlayerGui) then
        return App.Box,App.Confirm
    end
    local codes=PlayerGui:FindFirstChild("Codes") or PlayerGui:FindFirstChild("Codes",true)
    if not codes then App.Box=nil;App.Confirm=nil;return end
    local redeem=codes:FindFirstChild("CodeRedeem",true)
    local box=redeem and redeem:FindFirstChildWhichIsA("TextBox",true)
        or codes:FindFirstChildWhichIsA("TextBox",true)
    local confirm=codes:FindFirstChild("Confirm",true) or codes:FindFirstChild("Submit",true)
    if confirm and not confirm:IsA("GuiButton") then confirm=confirm:FindFirstChildWhichIsA("GuiButton",true) end
    local changed=App.Confirm~=confirm
    App.Box,App.Confirm=box,confirm
    if changed then
        App.ConfirmEvent=nil;App.ConfirmEventButton=nil
        if confirm then
            -- Проводим первичный поиск обработчика вне обработки объявления.
            task.defer(function()
                if alive() and App.Confirm==confirm and App.PrepareConfirm then App.PrepareConfirm(confirm) end
            end)
        end
    end
    return box,confirm
end

local function activeConfirmHandlers(button,name)
    local ok,connections=pcall(function() return getconnections(button[name]) end)
    if not ok or type(connections)~="table" then return nil end
    local enabled={}
    for _,connection in ipairs(connections) do
        local inspected,active=pcall(function() return connection.Enabled end)
        if not inspected or active~=false then enabled[#enabled+1]=connection end
    end
    return #enabled>0 and enabled or nil
end

function App.PrepareConfirm(button)
    if not button or not button.Parent or type(getconnections)~="function" then return end
    -- Кэшируем имя сигнала, но проверяем актуальные подключения перед отправкой.
    if App.ConfirmEventButton==button and App.ConfirmEvent then
        local handlers=activeConfirmHandlers(button,App.ConfirmEvent)
        if handlers then return App.ConfirmEvent,handlers end
    end
    App.ConfirmEvent=nil;App.ConfirmEventButton=nil
    for _,name in ipairs({"Activated","MouseButton1Click","MouseButton1Down","MouseButton1Up"}) do
        local handlers=activeConfirmHandlers(button,name)
        if handlers then
            App.ConfirmEvent=name;App.ConfirmEventButton=button
            return name,handlers
        end
    end
end

function App.FireConfirmSlow(button)
    if not button or not button.Parent then return false end
    if type(getconnections)=="function" then
        local name,handlers=App.PrepareConfirm(button)
        if not name then return false end
        if type(firesignal)=="function" then
            local sent=pcall(firesignal,button[name])
            if sent then return true end
        end
        local sent=false
        for _,connection in ipairs(handlers) do
            local ok=pcall(function() connection:Fire() end)
            sent=sent or ok
        end
        return sent
    end
    if type(firesignal)=="function" then return pcall(firesignal,button.Activated) end
    return false
end

-- ==================== FAST PATH: прогрев + пакетная отправка ====================
-- Обработчики кнопки кэшируются и перепроверяются фоном раз в секунду,
-- поэтому в момент отправки getconnections не вызывается вообще.
function App.Prewarm()
    local box,confirm=App.GetCodesUI()
    if not box or not confirm then return end
    local name,handlers=App.PrepareConfirm(confirm)
    if name then
        local f=App.Fast
        f.button=confirm;f.name=name;f.handlers=handlers;f.at=os.clock()
    end
    return box,confirm
end

function App.FireOnce(button)
    if not button or not button.Parent then return false end
    if type(getconnections)~="function" then return App.FireConfirmSlow(button) end
    local f=App.Fast
    if f.button~=button or not f.name or os.clock()-f.at>App.FastTTL then
        local name,handlers=App.PrepareConfirm(button)
        if not name then return false end
        f.button=button;f.name=name;f.handlers=handlers;f.at=os.clock()
    end
    if type(firesignal)=="function" and pcall(firesignal,button[f.name]) then return true end
    local sent=false
    for _,connection in ipairs(f.handlers or {}) do
        if pcall(function() connection:Fire() end) then sent=true end
    end
    return sent
end
-- Обычная отправка (загадки и т.п.) идёт через тот же быстрый путь.
function App.FireConfirm(button) return App.FireOnce(button) end

-- Первый выстрел и первая порция уходят синхронно в том же событии,
-- остаток раскладывается по кадрам Heartbeat — без просадки FPS.
function App.FireBurst(button,burst)
    local total=math.floor(App.Number(App.SpamCount,1,1,50))
    local perFrame=math.floor(App.Number(App.SpamPerFrame,5,1,50))
    if not App.FireOnce(button) then return false end
    local sent=1
    local function pump(limit)
        local n=0
        while sent<total and n<limit do
            if burst.cancelled or not alive() or not button.Parent then burst.cancelled=true;return end
            if not App.FireOnce(button) then burst.cancelled=true;return end
            sent=sent+1;n=n+1
        end
    end
    pump(perFrame-1)
    if sent<total and not burst.cancelled then
        local connection
        connection=RunService.Heartbeat:Connect(function()
            pump(perFrame)
            if sent>=total or burst.cancelled then connection:Disconnect() end
        end)
    end
    return true
end

function App.PrepareInput()
    local s=App.State
    if not App.Settings.detectCode or not s.collecting
        or #s.words==0 then return end
    local box=App.Box
    if not (box and box.Parent) then box=App.GetCodesUI() end
    if not box then return end
    local code=table.concat(s.words,"")
    if box.Text~=code then pcall(function() box.Text=code end) end
end

function App.Reset(reason)
    if App.Burst then App.Burst.cancelled=true;App.Burst=nil end
    local old=App.State
    App.State={generation=old.generation+1,words={},collecting=false,attempt=nil,
        stage=0,retryTarget=0,codeAt=0,riddleAt=0,riddleGeneration=old.riddleGeneration+1,
        cooldownUntil=old.cooldownUntil or 0}
    App.UpdateStatus()
    if reason then App.Log(reason,"info") end
end

function App.Submit()
    local s=App.State
    if not alive() or not App.Settings.autoRedeem or not App.Settings.detectCode
        or not s.collecting or #s.words==0 then return end
    if #s.words<=s.stage then return end
    local box,confirm=App.Box,App.Confirm
    if not (box and confirm and box.Parent and confirm.Parent) then
        box,confirm=App.GetCodesUI()
    end
    if not box or not confirm then
        s.waitingForUI=true
        App.UpdateStatus("OPEN THE GAME'S CODES PANEL",C.amber)
        return
    end
    local code=table.concat(s.words,"")
    if box.Text~=code then
        local ok=pcall(function() box.Text=code end)
        if not ok or box.Text~=code then App.UpdateStatus("CODE INPUT UNAVAILABLE",C.red);return end
    end
    local attempt={generation=s.generation,count=#s.words,code=code,at=os.clock()}
    -- Install before firing: synchronous callbacks must see the current attempt.
    s.attempt=attempt;s.stage=attempt.count;s.retryTarget=0;s.waitingForUI=false
    local burst={cancelled=false}
    App.Burst=burst
    if not App.FireBurst(confirm,burst) then
        if App.Burst==burst then App.Burst=nil end
        if App.State==s and s.attempt==attempt then s.attempt=nil;s.stage=0 end
        App.UpdateStatus("CONFIRM HAS NO AVAILABLE HANDLER",C.red)
        App.Log("Code is ready; Confirm could not be dispatched.","warn")
        return
    end
    -- Всё, что не нужно для отправки, идёт уже после неё.
    App.Log("Sent: "..code.." x"..tostring(App.SpamCount),"info");playSound("submit")
    if App.State==s then App.UpdateStatus() end
end

function App.TrySubmit()
    local s=App.State
    if not s.collecting or not App.Settings.detectCode then return end
    -- Полный код: ввод и отправка одним шагом. Неполный: только предзаполнение поля.
    if App.Settings.autoRedeem and #s.words>=App.Settings.maxWords and #s.words>s.stage then
        App.Submit();return
    end
    App.PrepareInput()
end

function App.Feedback(raw,kind,obj)
    local text=(App.Clean and App.Clean(raw) or tostring(raw or "")):lower()
    local invalid=text:find("invalid code",1,true) or text:find("wrong code",1,true)
        or text:find("code is invalid",1,true) or text:find("code expired",1,true)
    local success=text:find("successfully redeemed",1,true) or text:find("code redeemed",1,true)
        or text:find("code accepted",1,true)
    local used=text:find("already redeemed",1,true) or text:find("already used",1,true)
    local seconds=text:match("wait%s+(%d+)%s+more") or text:match("try again in%s+(%d+)")
    if invalid or success or used or seconds then
        if App.IsMirror and App.IsMirror("feedback:"..text,kind or "remote",obj,true) then return true end
    end
    if not (invalid or success or used or seconds) then return false end
    -- Сервер уже ответил — оставшиеся отправки не нужны.
    if App.Burst then App.Burst.cancelled=true end
    -- Ответы GUI не содержат идентификатора запроса. Поздний ответ старого
    -- префикса не должен стирать новые слова или блокировать следующую отправку.
    if seconds then
        App.Log("Game cooldown: "..seconds.."s (server response)","warn")
    elseif success then
        App.Log("Game reports successful redemption.","success")
    elseif used then
        App.Log("Game reports already redeemed.","info")
    elseif invalid then
        App.Log("Game reports invalid code; listening for next word.","warn")
    end
    return true
end

App.Button(App.UI.pages.Redeem,"RESET SESSION",function() App.Reset("Session reset.") end)

-- Riddle reference data and solver follow unchanged.

-- V11 strict riddle reference data + compact deterministic solver.
local RIDDLE_QUESTION_FACTS = [==[
who created steal a brainrot;who made steal a brainrot;who is the creator of steal a brainrot;who owns steal a brainrot;who is the developer of steal a brainrot|Sammy|Public creator nickname is Sammy (SpyderSammy); the official creator group is BRAZILIAN SPYDER.
what is sammy's username;what is sammys username;what is sammy roblox username;what is the developer username;what is the creator username;what is sammy's full username|SpyderSammy|Public Roblox username of Sammy.
what's sammy's name;who is sammy;what is sammys name;what name is the admin known by|Sammy|SpyderSammy's display name.
what is the developer group;which group created steal a brainrot;what is the creator group;who published steal a brainrot;what is the official group|BRAZILIAN SPYDER|The official game creator group.
what game did sammy create;what roblox game was created by sammy|Steal a Brainrot|A popular Roblox multiplayer game about collecting and stealing meme characters.
what platform is steal a brainrot on;what platform is the game on|Roblox|Steal a Brainrot is a Roblox experience.
when was steal a brainrot released;what is the release date of steal a brainrot;when did steal a brainrot come out|2025|Sources disagree on exact May launch day; year is confirmed.
what year was steal a brainrot made;what year did steal a brainrot release|2025|Released in 2025.
what is the main goal in steal a brainrot;how do you play steal a brainrot;what do you do in steal a brainrot|Collect brainrots|Buy and steal characters to earn income; defend your base.
what do brainrots generate;what do brainrots earn;what is passive income in steal a brainrot|Money|Brainrots generate in-game income over time.
what can be stolen;what do you steal in steal a brainrot|Brainrots|Players can steal brainrots from another base.
what is the red carpet;where do you buy brainrots|Red carpet|Brainrots appear on the central conveyor / red carpet.
what protects brainrots;what should you lock in steal a brainrot|Base|Players protect their brainrots by locking their base.
what is rebirth;why rebirth|Rebirth|Reset progression in exchange for persistent benefits.
what is the index;where is the list of brainrots;how to see collected brainrots|Index|Collectible encyclopedia with mutation variants.
what is the rarest main rarity;what rarity comes after secret|OG|OG is the rarest standard rarity tier.
what is the lowest rarity;what is the first rarity|Common|Common is the lowest tier.
what comes after common|Rare|The rarity tier after Common.
what comes after rare|Epic|The rarity tier after Rare.
what comes after epic|Legendary|The rarity tier after Epic.
what comes after legendary|Mythic|The rarity tier after Legendary.
what comes after mythic|Brainrot God|The rarity tier after Mythic.
what comes after brainrot god|Secret|The tier after Brainrot God.
what comes after secret|OG|OG is above Secret.
what is taco tuesday;which event happens on tuesday;what event is on tuesday|Taco Tuesday|An admin-hosted special event with tacos and rare spawns.
who hosts taco tuesday;who does taco tuesday|Sammy|SpyderSammy is associated with Taco Tuesday events.
what is admin abuse;what does admin abuse mean|Admin Abuse|Special events hosted by in-game admins with rare spawns and boosts.
when does the weekly update happen;what day are weekly updates|Saturday|Weekly content releases are usually on Saturdays.
what is sammy base;what is sammys base|Sammy's Base|A special floating admin event base.
what is fat sammy;who takes taco trait brainrots|Fat Sammy|A Taco Tuesday NPC that accepts taco-trait brainrots.
how many taco brainrots for fat sammy;how many brainrots does fat sammy need|10|The Taco Tuesday mechanic takes ten Taco-trait brainrots (previously 15).
which trait does the taco event give|Taco|Taco event can add a Taco trait to Brainrots.
which code is the publicly listed regular code;what code gives la vacca saturno saturnita|BESTBRAINROTEVER|Publicly listed redeem code; availability changes.
what was the first merch code character;what was the first plush code|Festive 67|First plush-linked brainrot on community reference pages.
which brainrot is based on sammy;what brainrot looks like sammy;what is sammy's spider brainrot|Sammyni Spyderini|Secret event brainrot based on SpyderSammy.
what rarity is sammyni spyderini|Secret|Sammyni Spyderini is a Secret brainrot.
what is the sammy spider ritual;how many sammyni spyderinis for ritual|4|Community wiki describes a four-Sammyni-Spyderini ritual.
what does the sammyni spider ritual spawn|Los Spyderinis|The ritual triggers Los Spyderinis.
what does dlc mean|Downloadable content|Physical merchandise may include unique game redemption codes.
what is inside a blind box;what are the collectibles called;what are mini figures|Minifigures|Merch blind boxes can contain surprise collectible figures with DLC codes.
which toy has a shark with sneakers;what is the sneaker shark called|Tralalero Tralala|Italian brainrot shark character.
which brainrot is a coffee ballerina;who is the ballerina with a coffee cup|Ballerina Cappuccina|Well-known collectible and game character.
what is the strawberry elephant called;what is the og elephant|Strawberry Elephant|A popular OG brainrot.
what is the number meme brainrot;which character is called 67|67|The well-known number-themed brainrot.
what is the crocodile bomber called|Bombardiro Crocodilo|Italian brainrot meme character.
what is the cow in space called;what brainrot has saturn in its name|La Vacca Saturno Saturnita|A famous brainrot character.
which special toy dragon is golden;what is the gold dragon toy|Dragon Cannelloni|One of the listed mystery toys.
what is the first common brainrot;which brainrot starts the game|Noobini Pizzanini|Common early-game character.
what happens if you steal a brainrot;how do you get brainrots without buying|Steal|The central PvP mechanic.
what does mutation do;what are mutations in steal a brainrot|Boost|Mutation changes a brainrot's appearance and income multiplier.
what is the most common mutation;what is the default mutation|Normal|Basic nonmutated unit state.
what does gold mutation mean|Gold|A permanent mutation with a gold appearance and income bonus.
what does rainbow mutation mean|Rainbow|A high-value permanent mutation.
who is jandel;who created grow a garden|Jandel|A developer associated with Grow a Garden.
who is steak in steal a brainrot|Steak|One of the game's admin-event hosts.
who is caylus in steal a brainrot|Caylus|Another known admin-event host.
where can i enter codes;where do you redeem codes|Codes|The game has a dedicated Codes GUI.
what do codes unlock;what can redeem codes give|Rewards|Codes may grant brainrots, blocks or other rewards.
what is the name of the game;what game are we playing|Steal a Brainrot|The current target game.
what is a lucky block;what are lucky blocks|Random rewards|A block with random brainrot / item outcomes.
What has keys but cannot open locks|Piano
What has a face and two hands but no arms|Clock
What goes up but never comes down|Age
What has hands but cannot clap|Clock
What has a neck but no head|Bottle
What has an eye but cannot see|Needle
What is full of holes but still holds water|Sponge
What gets wetter as it dries|Towel
What is always in front of you but cannot be seen|Future
What is black when clean and white when dirty|Blackboard
What can travel around the world while staying in a corner|Stamp
What has many teeth but cannot bite|Comb
What has words but never speaks|Book
What has one head one foot and four legs|Bed
What has legs but does not walk|Table
What has a thumb and four fingers but is not alive|Glove
What can you catch but not throw|Cold
What has a ring but no finger|Telephone
What has branches but no leaves|Bank
What has a bottom at the top|Legs
What becomes smaller every time it takes a bath|Soap
What comes once in a minute twice in a moment and never in a thousand years|M
What has cities but no houses rivers but no water and forests but no trees|Map
What starts with t ends with t and has tea inside|Teapot
What has an end but no beginning|Stick
The more you take the more you leave behind|Footsteps
What is so fragile that saying its name breaks it|Silence
I am tall when young and short when old|Candle
What is easy to lift but hard to throw|Feather
What can fill a room but takes up no space|Light
What is always coming but never arrives|Tomorrow
What can be broken without being touched|Promise
What has four wheels and flies|Garbage truck
What has many needles but does not sew|Pine tree
What can run but never walks|Water
I have a head and tail but no body|Coin
What has a bed but never sleeps|River
What has a mouth but never eats|River
What has an eye but cannot cry|Needle
What has a lot of eyes but cannot see|Potato
What is at the end of the rainbow|W
What begins with e and has one letter|Envelope
What kind of room has no doors or windows|Mushroom
I speak without a mouth and hear without ears|Echo
What has to be broken before you can use it|Egg
What is yours but other people use more than you|Name
What has 13 hearts but no organs|Deck of cards
What is the only thing you can hold in your right hand but not in your left hand|Left elbow
What has a spine but no bones|Book
What has a crown but is not a king|Pineapple
What gets sharper the more you use it|Brain
What is the first letter of the alphabet|A
What is the last letter of the alphabet|Z
what are the main rarity tiers;name the eight rarities;what are all standard rarities|Common Rare Epic Legendary Mythic Brainrot God Secret OG|Eight standard rarity tiers in ascending order.
what are the six og brainrots;name the og brainrots;which brainrots are og|Skibidi Toilet John Pork Headless Horseman Meowl Strawberry Elephant Spyder Elephant|OG characters listed by community reference.
which og brainrot is a cat;what is the og cat called|Meowl|Community OG brainrot.
which og brainrot is the pig;which og is the pig character|John Pork|Community OG brainrot.
what og brainrot produces a billion per second;which og gives 1b per second|Spyder Elephant|Community wiki's OG category.
which og produces 750m per second;how much does strawberry elephant produce|750M|Reported base income of Strawberry Elephant.
how much does meowl produce per second|600M|Reported base income for Meowl.
how much does john pork produce per second|500M|Reported base income for John Pork.
how much does skibidi toilet produce per second|450M|Reported base income for Skibidi Toilet.
how much does spyder elephant produce per second|1B|Reported base income for Spyder Elephant.
what is the income of headless horseman;how much does headless horseman give|600M|Reported base income per second.
when was og rarity added;which update added og rarity|Update 14|August 30, 2025 game update.
which brainrot was the first og;what was the first og|Strawberry Elephant|Introduced with OG rarity in Update 14.
what do blind bag toys include;do mystery toys have codes;what is on a blind box dlc token|DLC code|Blind bags may contain a unique code for in-game rewards.
how long is festive 67 dlc code;how many characters are festive 67 codes|12|Festive 67 merch redemption tokens are twelve characters long.
how long is boppin bunny dlc code;how many characters are boppin bunny codes|12|Boppin Bunny merch redemption tokens are twelve characters long.
what merch dlc is exclusive s1 a;which toy is exclusive s1 a|Festive 67|MerchShop DLC entry Exclusive-S1-A.
what merch dlc is exclusive s1 b;which toy is exclusive s1 b|Boppin Bunny|MerchShop DLC entry Exclusive-S1-B.
what does common 001 merch dlc give;which dlc gives 2x server luck|2x Luck|10 minute Server Luck reward.
what does common 002 merch dlc give;which dlc gives 4x server luck|4x Luck|10 minute Server Luck reward.
what reward is rare 001;which dlc gives pineaplino|Pineaplino|MerchShop DLC reward.
what reward is rare 002;which dlc gives lazy ducky|Lazy Ducky|MerchShop DLC reward.
what reward is rare 003;which dlc gives tenini ballini|Tenini Ballini|MerchShop DLC reward.
what reward is rare 004;which dlc gives slushi huski|Slushi Huski|MerchShop DLC reward.
which merch dlc gives globa steppa;what reward is ultra 001|Globa Steppa|MerchShop DLC reward.
which merch dlc gives rico dinero;what reward is ultra 002|Rico Dinero|MerchShop DLC reward.
which merch dlc gives grabatron;what reward is ultra 003|Grabatron|MerchShop DLC reward.
which merch dlc gives polaroidini;what reward is ultra 004|Polaroidini|MerchShop DLC reward.
which merch dlc gives cobra gelato;what reward is ultra 005|Cobra Gelato|MerchShop DLC reward.
which merch dlc gives arcadragon;what reward is op 002|Arcadragon|MerchShop DLC reward.
which merch dlc gives pancake and syrup;what reward is op 001|Pancake and Syrup|MerchShop DLC reward.
which merch dlc gives arca bros;what reward is op 003|Arca Bros|MerchShop DLC reward.
what was the first admin lucky block;what is an admin lucky block|Admin Lucky Block|Admin-spawned block during special events.
what is the admin machine;what does admin machine do|Admin Machine|Historic limited-time machine spawning items and events.
when did the admin machine arrive;which day was admin machine added|November 29 2025|Reported introduction date.
what is a fuse machine;what does fuse machine do|Fuse Machine|Game mechanic for combining brainrots in special update cycles.
what is craft machine;what is crafting|Craft Machine|Special mechanic for crafting brainrots.
what is the rng machine;when was rng machine added|RNG Machine|Introduced with an August 2026 update.
what is the first brainrot in common rarity|Noobini Pizzanini|Common starter brainrot.
which rare brainrot has a cactus hippo name|Cacto Hipopotamo|Listed Rare character.
which rare brainrot is a frog elf|Frogo Elfo|Listed Rare character.
which legendary brainrot is a cappuccino ballerina|Ballerina Cappuccina|Famous character in Legendary list.
which legendary brainrot is a banana chimpanzee|Chimpanzini Bananini|Listed Legendary character.
which legendary brainrot is a crab chef|Chef Crabracadabra|Listed Legendary character.
which legendary is a purple squid;what is blueberrinni octopusini|Blueberrinni Octopusini|Legendary character.
which brainrot is called pipi potato|Pipi Potato|Listed Legendary character.
what is the income of noobini pizzanini|1|Early common brainrot typical income 1 per second.
which figure is in a blind box;name a mystery minifigure|Ballerina Cappuccina|One of several character figures; exact box content is random.
what does the taco trait do;how do you get taco trait|Taco|Can be applied by special Taco events.
what happens during taco tuesday|Taco Event|Traits, themed blocks, Fat Sammy and rare brainrot spawns.
what is the name of sammy's company;what studio works with sammy|Do Big Studios|Game development studio associated with the developer.
who is the official publisher;who is the owner group|BRAZILIAN SPYDER|Verified Roblox creator group for Steal a Brainrot.
which two brainrot gods are in the taco machine|Tipi Topi Taco and Capi Taco|Example Taco Tuesday rewards.
what did update 14 add|OG rarity|Introduced OG tier and Strawberry Elephant.
what character does the sammy ritual need|Sammyni Spyderini|Four placed in a square are used for the ritual.
what does index completion give;what does the index reward|Base multiplier|Index milestones can add base bonuses and skins.
what does rebirth give;what is rebirth reward|Multiplier|Rebirth unlocks multipliers, gear and upgrades.
what kind of game is steal a brainrot;what is the genre|PvP tycoon|Roblox collecting, stealing and idle income gameplay.
What has a head a tail is brown and has no legs|Penny
What can be seen once in a year twice in a week and never in a day|E
I shave every day but my beard stays the same|Barber
What is lighter than a feather but even the strongest person cannot hold it for long|Breath
What goes through cities and fields but never moves|Road
What is the last thing you take off before bed|Feet off the floor
What has a lock but no door|Hair
What is bought by the yard and worn by the foot|Carpet
What is so delicate that saying its name destroys it|Silence
What has a heart that does not beat|Artichoke
What can you keep after giving to someone|Word
What can be opened but has no lid|Conversation
What has a tongue but cannot talk|Shoe
What has no beginning end or middle|Circle
I have four legs and a back but cannot walk|Chair
What has four fingers and a thumb but is not alive|Glove
What has lots of locks but no keys|Hair
What has no life but can die|Battery
What building has the most stories|Library
What kind of coat is always wet when you put it on|Paint
]==]
local RIDDLE_FACT_MAP={}
local function normalizeRiddle(q)
    return tostring(q or ""):lower():gsub("<.->"," "):gsub("[^%w%s]"," "):gsub("%s+"," "):match("^%s*(.-)%s*$") or ""
end
for row in RIDDLE_QUESTION_FACTS:gmatch("[^\r\n]+") do
    local rawKeys,answer=row:match("^(.-)|([^|]+)")
    if rawKeys and answer then
        for key in rawKeys:gmatch("[^;]+") do
            local nk=normalizeRiddle(key)
            if #nk>=3 then RIDDLE_FACT_MAP[nk]=answer:upper():gsub("[^A-Z0-9]","") end
        end
    end
end
RIDDLE_QUESTION_FACTS=nil

local function solveRiddle(prompt)
    local normalized=normalizeRiddle(prompt)
    local q=normalized:gsub("^the riddle is%s*",""):gsub("^riddle is%s*",""):
        gsub("^question%s*",""):gsub("^answer this%s*","")
    local suffix=""
    local base,x=q:match("^(.-)%s+and%s+add%s+(%w+)%s+at%s+the%s+end$")
    if not base then base,x=q:match("^(.-)%s+and%s+add%s+in%s+the%s+end%s+(%w+)$") end
    if not base then base,x=q:match("^(.-)%s+and%s+add%s+(%w+)%s+in%s+the%s+end$") end
    if not base then base,x=q:match("^(.-)%s+and%s+append%s+(%w+)$") end
    if base then q=base;suffix=x:upper() end
    if #q<3 then return nil end
    local ans=RIDDLE_FACT_MAP[q]
    local function all(...)
        for _,token in ipairs({...}) do if not q:find(token,1,true) then return false end end
        return true
    end
    if not ans then
        if all("favorite","brainrot") or all("favourite","brainrot") then ans="MEOWL"
        elseif all("favorite","color") or all("favourite","colour") then ans="BLUE"
        elseif all("favorite","food") then ans="PIZZA"
        elseif all("favorite","sport") then ans="FOOTBALL"
        elseif all("favorite","player") then ans="RONALDO"
        elseif all("favorite","number") then ans="67"
        elseif all("first","trait") then ans="LIGHTNING"
        elseif all("first","event") then ans="BLOODMOON"
        elseif all("where","born") then ans="ALGERIA"
        elseif all("birthday","year") then ans="2002"
        elseif all("birthday","month") then ans="FEBRUARY"
        elseif all("how","old","sammy") then ans="24"
        elseif all("co","owner") then ans="LUKE"
        elseif all("who","created","brainrot") then ans="SAMMY"
        elseif all("strongest","brainrot") or all("best","brainrot") then ans="SPYDERELEPHANT"
        elseif all("how","many","minifigure") then ans="10"
        elseif all("unobtainable","og") then ans="HEADLESSHORSEMAN"
        elseif all("lightning","trait","name") then ans="MATEO"
        elseif all("my","name") then ans="SAMMY"
        elseif all("my","username") then ans="SPYDERSAMMY"
        end
    end
    if not ans then
        local w=q:match("how many vowels in%s+([a-z]+)")
        if w then local _,n=w:gsub("[aeiou]","");ans=tostring(n) end
        w=q:match("how many letters in%s+([a-z]+)")
        if w then ans=tostring(#w) end
        w=q:match("reverse the word%s+([a-z]+)") or q:match("spell%s+([a-z]+)%s+backwards")
        if w then ans=w:reverse():upper() end
    end
    if not ans then
        local a,op,b=q:match("^what is%s+(%-?%d+)%s+([%a]+)%s+(%-?%d+)$")
        if a and b then
            a=tonumber(a);b=tonumber(b)
            local res
            if op=="plus" or op=="add" then res=a+b
            elseif op=="minus" then res=a-b
            elseif op=="times" or op=="multiplied" then res=a*b
            elseif op=="divided" and b~=0 then res=a/b end
            if res and math.abs(res)<1e12 and res==math.floor(res) then ans=tostring(res) end
        end
    end
    if not ans then return nil end
    local code=(tostring(ans)..suffix):upper():gsub("[^A-Z0-9]","")
    if #code<1 or #code>80 then return nil end
    return code
end

-- ==================== OCCURRENCE-BASED BANNER SCANNER ====================
function App.Clean(raw)
    local text=tostring(raw or ""):gsub("<[^>]->","")
    text=text:gsub("&nbsp;"," "):gsub("&quot;",'"'):gsub("&apos;","'")
        :gsub("&amp;","&"):gsub("&lt;","<"):gsub("&gt;",">")
    text=text:gsub("\226\128\139",""):gsub("\239\187\191","")
    return text:gsub("[%c]"," "):gsub("%s+"," "):match("^%s*(.-)%s*$") or ""
end

-- Filters and marker grammar ported from the supplied traced redeemer.
App.SystemPhrases={"code is","use code","font color","fontcolour","fontcolor","font colour","sammy has activated bubblegum machine","sammy activated 2x luck","sammy activated 6x luck","sammy activated 8x luck","sammy activated 10x luck","sammy activated 12x luck","sammy activated 15x luck","sammy activated 20x luck","sammy activated 25x luck","sammy activated 30x luck","sammy activated 35x luck","sammy activated","coins shop","brainrot trader","robux shop","robuxshop","spin wheel","spinwheel","trade plaza","tradeplaza","event has started","eventhasstarted","allowfriends","setcreatorid","to buy this","tobuythis","your base is already locked","your base is full","request failed","you locked your base for","you got a free spin","broke into your base","someone is stealing","trade has been completed","tradehasbeencompleted","event has been activated","has been activated","has activated","base is already locked","you locked your base","you have locked your base","locked your base","brainrot express has arrived","brainrot express has arrv","brainrot express leaving in"}
App.SystemPrefixes={"sammy:","spydersammy:"}
App.CodePatterns={"code%s+is","codes?%s+are","code%s+for","code%s+to%s+use","code%s*[:%-]","new%s+code","free%s+code","secret%s+code","working%s+code","another%s+code"}
for _,lead in ipairs({"use","using","redeem","type","enter","claim","with","grab","got","here is","heres","here's","there is","theres","there's"}) do
    local pattern=lead:gsub("%s+","%%s+")
    for _,article in ipairs({"","the%s+","a%s+","an%s+","this%s+","your%s+","new%s+"}) do
        App.CodePatterns[#App.CodePatterns+1]=pattern.."%s+"..article.."code"
    end
end
function App.CompactText(text)
    return App.Clean(text):lower():gsub("[^%w]","")
end
App.CompactSystemPhrases={}
for _,phrase in ipairs(App.SystemPhrases) do
    App.CompactSystemPhrases[#App.CompactSystemPhrases+1]={phrase=phrase,key=App.CompactText(phrase)}
end
function App.IsSystemText(text,includeMarkers)
    if not App.Settings.ignoreSystem then return false end
    local lower=App.Clean(text):lower()
    local noSpace=lower:gsub("%s+","")
    for _,prefix in ipairs(App.SystemPrefixes) do
        if noSpace:find(prefix,1,true) then return true,prefix end
    end
    local compact=lower:gsub("[^%w]","")
    for _,item in ipairs(App.CompactSystemPhrases) do
        if (includeMarkers or (item.phrase~="code is" and item.phrase~="use code"))
            and item.key~="" and compact:find(item.key,1,true) then return true,item.phrase end
    end
    return false
end
function App.CodeTail(text)
    for at,word in text:gmatch("()([%w_]+)") do
        if #word>=4 and word:match("%a") and (word:match("%u") or word:match("%d")) then
            return text:sub(at)
        end
    end
end
function App.CodeCandidate(text)
    local candidate
    for word in text:gmatch("[%w_]+") do
        if #word>=4 and word:match("%a") and (word:match("%u") or word:match("%d")) then candidate=word end
    end
    if candidate then return candidate end
    for word in text:gmatch("[%w_]+") do if #word>=4 then return word end end
end
function App.CodeMarker(raw)
    local text=App.Clean(raw)
    local lower=text:lower()
    -- Все поддерживаемые шаблоны содержат слово code.
    if not lower:find("code",1,true) then return end
    local last,byName
    local function scan(pattern,plain,name)
        local start=1
        while true do
            local first,finish=lower:find(pattern,start,plain)
            if not first then break end
            if not last or finish>last then last=finish;byName=name end
            start=finish+1
        end
    end
    for _,pattern in ipairs(App.CodePatterns) do scan(pattern,false,false) end
    if lower:find("code",1,true) then scan("sammy",true,true) end
    if not last then return end
    local tail=App.CodeTail(text:sub(last+1))
    if byName and not tail then return end
    return last,tail or ""
end
function App.ClassifyDrop(text)
    local lower=text:lower()
    local words={}
    for word in text:gmatch("[%w']+") do words[#words+1]=word end
    local count=#words
    if count==0 then return end
    local spaced=" "..lower:gsub("[^%w]"," ").." "
    if lower:find("?",1,true) then return "riddle" end
    for _,word in ipairs({"what","how","which","whose","when","who","whats","where","why","guess","riddle","answer","my"}) do
        if spaced:find(" "..word.." ",1,true) then return "riddle" end
    end
    if count>=2 and (spaced:find(" plus ",1,true) or lower:find("+",1,true)) then return "riddle" end
    if count>=4 and spaced:find(" and ",1,true) then return "riddle" end
    if lower:find("code",1,true) then return "code" end
    for _,word in ipairs({"redeem","type","enter","claim"}) do
        if spaced:find(" "..word.." ",1,true) then return "code" end
    end
    if count>=7 then return "riddle" end
    if count==1 then return "code" end
    if count<=3 then
        for _,word in ipairs(words) do
            if #word<3 or not ((word==word:upper() and word:match("%a")) or word:match("%d")) then return end
        end
        return "code"
    end
end

function App.RiddleMarker(raw)
    local text=App.Clean(raw):lower():gsub("^the%s+","")
    return text:match("^riddle%s+is%f[%A]")~=nil or text:match("^riddle%s*:")~=nil
end

function App.RiddleQuestion(raw)
    return App.Clean(raw):gsub("^[Tt][Hh][Ee]%s+","")
        :gsub("^[Rr][Ii][Dd][Dd][Ll][Ee]%s+[Ii][Ss]%s*[:%-]?%s*","")
        :gsub("^[Rr][Ii][Dd][Dd][Ll][Ee]%s*:%s*","")
end

function App.ParseWords(raw)
    local text=App.Clean(raw)
    if text=="" or #text>App.MaxWordLength*App.MaxWords+16 or App.IsSystemText(text,true) then return end
    local tokens={}
    -- Same tokenizer as traced: preserve case, include digits/underscores.
    for word in text:gmatch("[%w_]+") do
        if #word>App.MaxWordLength or App.PhantomWords[word:upper()] then return end
        tokens[#tokens+1]=word
        if #tokens>App.MaxWords then return end
    end
    if #tokens>0 then return tokens end
end

function App.Root(obj)
    while obj and obj~=PlayerGui do
        if obj:IsA("ScreenGui") then return obj end
        obj=obj.Parent
    end
end

function App.BannerHint(obj)
    local depth=0
    while obj and obj~=PlayerGui and depth<9 do
        local name=obj.Name:lower()
        for _,part in ipairs({"top","announce","notify","notification","broadcast","banner",
            "alert","global","hint","message","riddle"}) do
            if name:find(part,1,true) then return true end
        end
        obj=obj.Parent;depth=depth+1
    end
    return false
end

function App.BannerContainer(obj)
    local original=obj
    while obj and obj~=PlayerGui do
        if obj~=original and App.BannerHint(obj) and not obj:IsA("ScreenGui") then return obj end
        if obj:IsA("ScreenGui") then return obj end
        obj=obj.Parent
    end
    return original and original.Parent
end

function App.Visible(obj,feedback)
    if not obj or not (obj:IsA("TextLabel") or obj:IsA("TextButton"))
        or not obj:IsDescendantOf(PlayerGui) or obj:IsDescendantOf(gui) then return false end
    local curr=obj
    while curr and curr~=PlayerGui do
        if curr:IsA("GuiObject") and not curr.Visible then return false end
        if curr:IsA("ScreenGui") and not curr.Enabled then return false end
        if curr:IsA("CanvasGroup") and curr.GroupTransparency>=1 then return false end
        if curr:IsA("TextBox") then return false end
        local name=curr.Name:lower()
        for _,part in ipairs({"chat","leaderboard","inventory","settings","textbox","search",
            "qvariks"}) do
            if name:find(part,1,true) then return false end
        end
        if not feedback and (name:find("redeem",1,true) or name=="codes" or name=="shop") then return false end
        curr=curr.Parent
    end
    if obj.TextTransparency>=1 then return false end
    local camera=workspace.CurrentCamera
    if camera then
        local pos,size,vp=obj.AbsolutePosition,obj.AbsoluteSize,camera.ViewportSize
        if size.X<1 or size.Y<1 or pos.X+size.X<0 or pos.Y+size.Y<0 or pos.X>vp.X or pos.Y>vp.Y then return false end
        if not App.BannerHint(obj) and pos.Y>vp.Y*0.78 then return false end
    end
    return true
end

function App.Related(obj,riddle)
    if not obj then return true end
    local s=App.State
    local source=riddle and s.riddleSource or s.codeSource
    local container=riddle and s.riddleContainer or s.codeContainer
    if source==obj then return true end
    if container and obj:IsDescendantOf(container) then return true end
    if not source then return App.BannerHint(obj) end
    return App.Root(obj)==App.Root(source) and App.BannerHint(obj)
end

-- Overlapping text/shadow/outline labels are layers of the same display.
-- Distinct banner containers and separate on-screen word positions stay separate.
function App.PresentationRoot(obj)
    local parent=obj and obj.Parent
    local fallback=parent
    while parent and parent~=PlayerGui do
        if parent:IsA("ScreenGui") then return fallback or parent end
        local name=parent.Name:lower()
        for _,part in ipairs({"banner","announce","notify","notification","broadcast","alert","message","top"}) do
            if name:find(part,1,true) then return parent end
        end
        parent=parent.Parent
    end
    return fallback
end

function App.SamePresentation(a,b,compareText)
    if not a or not b or a==b or not a.Parent or not b.Parent then return false end
    if a.Parent~=b.Parent and App.PresentationRoot(a)~=App.PresentationRoot(b) then return false end
    local ap,bp,asz,bsz=a.AbsolutePosition,b.AbsolutePosition,a.AbsoluteSize,b.AbsoluteSize
    if math.abs(ap.X-bp.X)>6 or math.abs(ap.Y-bp.Y)>6
        or math.abs(asz.X-bsz.X)>12 or math.abs(asz.Y-bsz.Y)>12 then return false end
    if compareText then
        local function displayKey(label)
            local text=App.Clean(label.Text):upper()
            local marker,tail=App.CodeMarker(text)
            return marker and ("marker:"..tail:upper()) or text
        end
        return App.Visible(a,true) and App.Visible(b,true) and displayKey(a)==displayKey(b)
    end
    return true
end

-- One occurrence can have any number of visual layers. Track each label's
-- text revision and token slot, instead of consuming a single 'mirrored' flag.
-- Separate remote callbacks and fresh GUI text revisions remain occurrences.
function App.IsMirror(key,kind,obj,anyGeneration,tokenSlot)
    local now=os.clock()
    for i=#App.Recent,1,-1 do
        local item=App.Recent[i]
        local feedback=item.key:sub(1,9)=="feedback:"
        local limit=feedback and App.MirrorWindow or App.CodeWindow
        if now-item.at>limit or (not feedback and item.generation~=App.State.generation
            and now-item.at>App.MirrorWindow) then table.remove(App.Recent,i) end
    end
    local guiEntry=obj and App.GUIEntries[obj]
    local version=guiEntry and guiEntry.textVersion or 0
    local slot=tokenSlot or 0
    local function markRemoteView(entry,label,view)
        local watched=label and App.GUIEntries[label]
        if watched then
            watched.remoteBacked=true;watched.remoteVersion=view.version
        end
    end
    for _,entry in ipairs(App.Recent) do
        local sameSession=entry.generation==App.State.generation
        local fadingCopy=kind=="gui" and entry.remoteSeen and now-entry.at<=App.MirrorWindow
        if (anyGeneration or sameSession or fadingCopy) and entry.key==key then
            if kind=="remote" and not entry.remoteSeen then
                entry.remoteSeen=true
                for label,view in pairs(entry.views) do markRemoteView(entry,label,view) end
                return true,entry
            elseif kind=="gui" and obj then
                local view=entry.views[obj]
                if view then
                    if entry.remoteSeen and view.version==version and view.slot==slot then return true,entry end
                else
                    local copy=entry.remoteSeen and not entry.primary
                    if entry.primary then
                        copy=App.SamePresentation(entry.primary,obj,not entry.remoteSeen)
                        if entry.remoteSeen and not entry.primary.Parent and now-entry.at<=App.MirrorWindow then copy=true end
                    end
                    if copy then
                        local newView={version=version,slot=slot}
                        entry.views[obj]=newView
                        if not entry.primary or not entry.primary.Parent then entry.primary=obj end
                        if entry.remoteSeen then markRemoteView(entry,obj,newView) end
                        return true,entry
                    end
                end
            end
        end
    end
    local entry={key=key,kind=kind,at=now,generation=App.State.generation,
        remoteSeen=kind=="remote",primary=obj,views=setmetatable({},{__mode="k"})}
    if obj then entry.views[obj]={version=version,slot=slot} end
    App.Recent[#App.Recent+1]=entry
    if #App.Recent>96 then table.remove(App.Recent,1) end
    return false,entry
end

function App.BindCodeSource(obj,remote)
    local s=App.State
    if obj and (not s.codeSource or not s.codeSource.Parent) then
        s.codeSource=obj;s.codeContainer=App.BannerContainer(obj)
    end
    if remote then s.codeRemote=remote end
end

function App.BeginCode(obj,remote)
    App.Reset()
    local s=App.State
    s.collecting=true;s.codeAt=os.clock()
    App.BindCodeSource(obj,remote)
    local generation=s.generation
    task.delay(App.CodeWindow,function()
        if alive() and App.State.generation==generation and App.State.collecting then
            App.Reset("Banner session expired.")
        end
    end)
    App.UpdateStatus();App.Log("New code marker · input restarted.","success")
end

function App.RecordWords(raw,obj,kind,remote,top)
    -- No GUI text, text boxes, generic remotes or implicit channel inheritance.
    if obj~=nil or kind~="remote" or top~=true or not App.IsAnnouncementRemote(remote) then return end
    local s=App.State
    if not s.collecting or not App.Settings.detectCode or s.codeRemote~=remote
        or os.clock()-s.codeAt>App.CodeWindow then return end
    local tokens=App.ParseWords(raw)
    if not tokens then return end
    local added={}
    for index,word in ipairs(tokens) do
        if not App.IsMirror("word:"..word,"remote",nil,false,index) and #s.words<App.MaxWords then
            s.words[#s.words+1]=word
            added[#added+1]={index=#s.words,word=word}
        end
    end
    if #added>0 then
        App.TrySubmit()
        App.UpdateStatus()
        for _,item in ipairs(added) do
            App.Log("Word "..item.index.."/"..App.MaxWords.." [Announcement/Top]: "..item.word,"word")
        end
    end
end

function App.SubmitRiddle(raw)
    local s=App.State
    if not App.Settings.autoRiddle then return end
    local question=App.RiddleQuestion(raw)
    if #question<4 or #question>420 or App.CodeMarker(question) then return end
    if question==s.lastRiddleQuestion then return end
    local answer=solveRiddle(question)
    if not answer then return end
    local box,confirm=App.GetCodesUI()
    if not box or not confirm then App.Log("Riddle answer ready: "..answer.." · open Codes.","warn");return end
    local ok=pcall(function() box.Text=answer end)
    if ok and box.Text==answer and App.FireConfirm(confirm) then
        s.lastRiddleQuestion=question
        App.Log("Riddle answer sent: "..answer,"info")
    end
end

function App.OnAnnouncement(raw,obj,kind,remote,top)
    -- This gate is repeated here so no GUI/fallback caller can start a session.
    if not alive() or obj~=nil or kind~="remote" or top~=true
        or not App.IsAnnouncementRemote(remote) or type(raw)~="string" or #raw>600
        or not (App.Settings.detectCode or App.Settings.autoRiddle) then return end
    local text=App.Clean(raw)
    if text=="" or App.Feedback(text,"remote") then return end
    local system,reason=App.IsSystemText(text,false)
    -- The reference allows an initial Sammy-prefixed trigger, then filters
    -- sender-prefixed messages once collection has started.
    local initialPrefix=not App.State.collecting and (reason=="sammy:" or reason=="spydersammy:")
    if system and not initialPrefix then return end
    local marker,tail=App.CodeMarker(text)
    local classification=not marker and App.ClassifyDrop(text) or nil
    if not marker and (App.RiddleMarker(text) or classification=="riddle") then
        if not App.Settings.autoRiddle then return end
        local mirrored,occurrence=App.IsMirror("riddle:"..text:upper(),"remote")
        if not mirrored then
            App.Reset()
            local s=App.State
            s.riddleAt=os.clock();s.riddleRemote=remote;occurrence.generation=s.generation
            App.Log("Riddle [Announcement/Top].","info");App.SubmitRiddle(text)
        end
        return
    end
    if marker and App.Settings.detectCode then
        local mirrored,occurrence=App.IsMirror("marker:"..tail:upper(),"remote")
        if mirrored then return end
        App.BeginCode(nil,remote)
        occurrence.generation=App.State.generation
        if tail~="" then App.RecordWords(tail,nil,"remote",remote,true) end
        return
    end
    local s=App.State
    if s.riddleAt>0 and s.riddleRemote==remote and os.clock()-s.riddleAt<App.RiddleWindow then
        App.SubmitRiddle(text);return
    end
    if s.collecting and classification=="code" and not App.IsSystemText(text,true) then
        App.RecordWords(text,nil,"remote",remote,true)
    end
end

-- GUI is used ONLY for game redemption feedback, never as a code source.
function App.IsCodeFeedbackLabel(obj)
    if not obj or not obj:IsA("TextLabel") or not obj:IsDescendantOf(PlayerGui)
        or obj:IsDescendantOf(gui) then return false end
    local curr=obj.Parent
    while curr and curr~=PlayerGui do
        if curr:IsA("TextBox") then return false end
        if curr.Name=="Codes" then return true end
        curr=curr.Parent
    end
    return false
end

function App.QueueLabel(obj)
    local entry=App.GUIEntries[obj]
    if not entry or not obj.Parent or not App.IsCodeFeedbackLabel(obj) then return end
    if not App.Visible(obj,true) then entry.wasVisible=false;return end
    local text=App.Clean(obj.Text)
    if entry.wasVisible and entry.raw==text then return end
    entry.raw=text;entry.wasVisible=true
    if text~="" then App.Feedback(text,"gui",obj) end
end

function App.RecheckTree(root)
    -- Перепроверяем только известные метки обратной связи, а не всё дерево GUI.
    local labels=App.Ancestors[root]
    if not labels then return end
    for obj in pairs(labels) do
        if obj==root or (obj.Parent and obj:IsDescendantOf(root)) then App.QueueLabel(obj) end
    end
end

function App.WatchAncestors(obj)
    local curr=obj
    while curr and curr~=PlayerGui do
        local labels=App.Ancestors[curr]
        if not labels then
            labels=setmetatable({},{__mode="k"})
            App.Ancestors[curr]=labels
            local ancestor=curr
            local property=curr:IsA("ScreenGui") and "Enabled" or (curr:IsA("GuiObject") and "Visible" or nil)
            if property then
                track(curr:GetPropertyChangedSignal(property):Connect(function() App.RecheckTree(ancestor) end))
            end
            if curr:IsA("CanvasGroup") then
                track(curr:GetPropertyChangedSignal("GroupTransparency"):Connect(function() App.RecheckTree(ancestor) end))
            end
        end
        labels[obj]=true
        curr=curr.Parent
    end
end

function App.WatchText(obj)
    if App.GUIEntries[obj] or not App.IsCodeFeedbackLabel(obj) then return end
    local entry={raw=App.Clean(obj.Text),wasVisible=App.Visible(obj,true),textVersion=0}
    App.GUIEntries[obj]=entry
    track(obj:GetPropertyChangedSignal("Text"):Connect(function()
        entry.textVersion=entry.textVersion+1;App.QueueLabel(obj)
    end))
    track(obj:GetPropertyChangedSignal("TextTransparency"):Connect(function() App.QueueLabel(obj) end))
    track(obj.AncestryChanged:Connect(function()
        if obj.Parent then App.WatchAncestors(obj) end
        App.QueueLabel(obj)
    end))
    App.WatchAncestors(obj)
    if App.State.attempt then entry.wasVisible=false;App.QueueLabel(obj) end
end

function App.InCodesTree(obj)
    local curr=obj
    while curr and curr~=PlayerGui do
        if curr.Name=="Codes" then return true end
        curr=curr.Parent
    end
    return false
end

track(PlayerGui.DescendantAdded:Connect(function(obj)
    if obj:IsA("TextLabel") then App.WatchText(obj) end
    if (obj:IsA("TextBox") or obj:IsA("GuiButton")) and App.InCodesTree(obj)
        and not App.CodeUIRefreshQueued then
        App.CodeUIRefreshQueued=true
        task.defer(function()
            App.CodeUIRefreshQueued=false
            if not alive() then return end
            App.GetCodesUI()
            if App.State.collecting then App.TrySubmit() end
        end)
    end
end))
task.spawn(function()
    local count=0
    for _,obj in ipairs(PlayerGui:GetDescendants()) do
        if not alive() then return end
        if obj:IsA("TextLabel") then App.WatchText(obj) end;count=count+1
        if count%200==0 then task.wait() end
    end
end)

-- ==================== REMOTE BANNER FAST PATH ====================
function App.NotificationNet()
    local packages=ReplicatedStorage:FindFirstChild("Packages")
    return packages and packages:FindFirstChild("Net")
end
function App.ResolveNotificationRemote()
    local net=App.NotificationNet()
    local controllers=ReplicatedStorage:FindFirstChild("Controllers")
    local module=controllers and controllers:FindFirstChild("NotificationController",true)
    local getter=(debug and debug.getupvalues) or getupvalues
    if not net or not module or type(getter)~="function" then return end
    local ok,controller=pcall(require,module)
    if not ok or type(controller)~="table" or type(controller.Start)~="function" then return end
    local got,values=pcall(getter,controller.Start)
    if not got or type(values)~="table" then return end
    -- Same discovery as the reference: the remote captured by Start under Net.
    for _,obj in pairs(values) do
        if typeof(obj)=="Instance" and obj.Parent==net
            and (obj:IsA("RemoteEvent") or obj:IsA("UnreliableRemoteEvent")) then return obj end
    end
end
function App.IsAnnouncementRemote(obj)
    if not obj or not (obj:IsA("RemoteEvent") or obj:IsA("UnreliableRemoteEvent"))
        or not obj:IsDescendantOf(ReplicatedStorage) then return false end
    if App.NotificationRemote and App.NotificationRemote.Parent then return obj==App.NotificationRemote end
    -- Narrow fallback if this executor cannot inspect controller upvalues.
    local name=obj.Name:lower()
    return name=="announcement" or name=="announcements"
        or name=="re/announcement" or name=="re/announcements"
end
function App.OnRemote(remote,text,_,_,channel)
    -- Строгий фильтр источника и канала остаётся прежним.
    if not alive() or not App.IsAnnouncementRemote(remote) or type(text)~="string"
        or channel~="Top" or #text==0 or #text>600 then return end
    local last=App.LastRemoteNotice
    local now=os.clock()
    if last and last.remote==remote and last.text==text and now-last.at<0.25 then return end
    App.LastRemoteNotice={remote=remote,text=text,at=now}
    App.OnAnnouncement(text,nil,"remote",remote,true)
end

function App.HookRemote(obj)
    if App.Remotes[obj] or not App.IsAnnouncementRemote(obj) then return end
    local ok,connection=pcall(function()
        return obj.OnClientEvent:Connect(function(...) App.OnRemote(obj,...) end)
    end)
    if ok and connection then App.Remotes[obj]=true;track(connection) end
end
function App.RefreshAnnouncementSource()
    if not alive() then return end
    local remote=App.ResolveNotificationRemote()
    if remote then
        App.NotificationRemote=remote
        App.HookRemote(remote)
    end
end
App.NotificationRemote=App.ResolveNotificationRemote()
track(ReplicatedStorage.DescendantAdded:Connect(function(obj)
    App.HookRemote(obj)
    if not App.SourceSearchQueued and (not App.NotificationRemote or not App.NotificationRemote.Parent) then
        if obj.Name=="NotificationController" or obj:IsA("RemoteEvent") or obj:IsA("UnreliableRemoteEvent") then
            App.SourceSearchQueued=true
            task.defer(function() App.SourceSearchQueued=false;App.RefreshAnnouncementSource() end)
        end
    end
end))
if App.NotificationRemote then
    App.HookRemote(App.NotificationRemote)
else
    -- Частые варианты находятся сразу; редкий полный поиск делим на порции.
    local net=App.NotificationNet()
    for _,root in ipairs(net and {net,ReplicatedStorage} or {ReplicatedStorage}) do
        for _,name in ipairs({"Announcement","Announcements","RE/Announcement","RE/Announcements"}) do
            local obj=root:FindFirstChild(name)
            if obj then App.HookRemote(obj) end
        end
    end
    task.spawn(function()
        local count=0
        for _,obj in ipairs(ReplicatedStorage:GetDescendants()) do
            if not alive() then return end
            App.HookRemote(obj);count=count+1
            if count%200==0 then task.wait() end
        end
    end)
end
for _,delay in ipairs({1,3,8}) do task.delay(delay,App.RefreshAnnouncementSource) end


-- ==================== SERVER INFO / INTERFACE SCALE ====================
App.Section(App.UI.pages["Server Info"],"Server Info")
local profile=App.Card(App.UI.pages["Server Info"],76)
local avatar=new("ImageLabel",{Position=UDim2.fromOffset(12,12),Size=UDim2.fromOffset(52,52),
    BackgroundColor3=C.bg,BorderSizePixel=0,ScaleType=Enum.ScaleType.Crop},profile)
corner(avatar,12)
new("TextLabel",{Position=UDim2.fromOffset(78,13),Size=UDim2.new(1,-94,0,26),
    BackgroundTransparency=1,Font=Enum.Font.GothamBold,Text=LP.DisplayName,TextSize=15,
    TextColor3=C.white,TextXAlignment=Enum.TextXAlignment.Left,TextTruncate=Enum.TextTruncate.AtEnd},profile)
new("TextLabel",{Position=UDim2.fromOffset(78,40),Size=UDim2.new(1,-94,0,20),
    BackgroundTransparency=1,Font=Enum.Font.Gotham,Text="@"..LP.Name,TextSize=11,
    TextColor3=C.dim,TextXAlignment=Enum.TextXAlignment.Left,TextTruncate=Enum.TextTruncate.AtEnd},profile)
task.spawn(function()
    local ok,url=pcall(function()
        return Players:GetUserThumbnailAsync(LP.UserId,Enum.ThumbnailType.HeadShot,Enum.ThumbnailSize.Size100x100)
    end)
    if ok and alive() and avatar.Parent then avatar.Image=url end
end)

function App.InfoRow(title,value,copy)
    local row=App.Card(App.UI.pages["Server Info"],58)
    new("TextLabel",{Position=UDim2.fromOffset(14,8),Size=UDim2.new(1,-100,0,16),
        BackgroundTransparency=1,Font=Enum.Font.GothamBold,Text=title,TextSize=9,
        TextColor3=C.dim,TextXAlignment=Enum.TextXAlignment.Left},row)
    local label=new("TextLabel",{Position=UDim2.fromOffset(14,27),Size=UDim2.new(1,-100,0,20),
        BackgroundTransparency=1,Font=Enum.Font.Code,Text=tostring(value),TextSize=11,
        TextColor3=C.text,TextXAlignment=Enum.TextXAlignment.Left,TextTruncate=Enum.TextTruncate.AtEnd},row)
    if copy then
        local button=new("TextButton",{AnchorPoint=Vector2.new(1,0.5),Position=UDim2.new(1,-12,0.5,0),
            Size=UDim2.fromOffset(64,28),BackgroundColor3=C.bg,BorderSizePixel=0,AutoButtonColor=false,
            Font=Enum.Font.GothamBold,Text="COPY",TextSize=9,TextColor3=C.text},row)
        corner(button,8)
        button.Activated:Connect(function()
            local clipboard=setclipboard or toclipboard
            local ok=type(clipboard)=="function" and pcall(clipboard,tostring(copy))
            button.Text=ok and "COPIED" or "N/A"
            task.delay(1,function() if alive() and button.Parent then button.Text="COPY" end end)
        end)
    end
    return label
end
App.InfoRow("PLAYER ID",LP.UserId,LP.UserId)
App.InfoRow("PLACE ID",PLACE_ID,PLACE_ID)
App.InfoRow("SERVER ID",JOB_ID~="" and JOB_ID or "Local session",JOB_ID~="" and JOB_ID or nil)
App.UI.playerCount=App.InfoRow("PLAYERS",#Players:GetPlayers())
local function updatePlayerCount()
    task.defer(function()
        if alive() then App.UI.playerCount.Text=tostring(#Players:GetPlayers()) end
    end)
end
track(Players.PlayerAdded:Connect(updatePlayerCount))
track(Players.PlayerRemoving:Connect(updatePlayerCount))

-- ==================== GLASS SLIDER / LIVE FONT GALLERY ====================
function App.GlassSlider(parent)
    local card=App.Card(parent,90)
    new("TextLabel",{Position=UDim2.fromOffset(14,10),Size=UDim2.new(1,-96,0,23),
        BackgroundTransparency=1,Font=Enum.Font.GothamMedium,Text="Glass transparency",TextSize=12,
        TextColor3=C.text,TextXAlignment=Enum.TextXAlignment.Left},card)
    local valueLabel=new("TextLabel",{Position=UDim2.new(1,-80,0,10),Size=UDim2.fromOffset(66,23),
        BackgroundTransparency=1,Font=Enum.Font.GothamBold,Text="12%",TextSize=12,
        TextColor3=C.white,TextXAlignment=Enum.TextXAlignment.Right},card)
    local hit=new("TextButton",{Name="TransparencySlider",Position=UDim2.fromOffset(14,41),
        Size=UDim2.new(1,-28,0,32),BackgroundTransparency=1,BorderSizePixel=0,Text="",
        AutoButtonColor=false,Active=true,Selectable=true},card)
    local rail=new("Frame",{Position=UDim2.new(0,0,0.5,-3),Size=UDim2.new(1,0,0,6),
        BackgroundColor3=C.off,BorderSizePixel=0},hit)
    corner(rail,3)
    local fill=new("Frame",{Size=UDim2.new(0,0,1,0),BackgroundColor3=C.blue,BorderSizePixel=0},rail)
    corner(fill,3)
    local knob=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0,0.5),
        Size=UDim2.fromOffset(16,16),BackgroundColor3=C.white,BorderSizePixel=0},hit)
    corner(knob,8)
    local activeInput,scrollWasEnabled
    local function paint(value)
        local ratio=math.clamp(value/0.8,0,1)
        fill.Size=UDim2.new(ratio,0,1,0)
        knob.Position=UDim2.fromScale(ratio,0.5)
        valueLabel.Text=tostring(math.floor(value*100+0.5)).."%"
    end
    local function fromPointer(input)
        local width=hit.AbsoluteSize.X
        if width<1 then return end
        local ratio=math.clamp((input.Position.X-hit.AbsolutePosition.X)/width,0,1)
        App.SetGlass(ratio*0.8)
    end
    local function release()
        if not activeInput then return end
        activeInput=nil
        if parent.Parent then parent.ScrollingEnabled=scrollWasEnabled end
        App.SaveNow()
    end
    App.ReleaseSlider=release
    track(hit.InputBegan:Connect(function(input)
        if input.KeyCode==Enum.KeyCode.Left then App.SetGlass(App.Layout.transparency-0.01);return end
        if input.KeyCode==Enum.KeyCode.Right then App.SetGlass(App.Layout.transparency+0.01);return end
        if input.UserInputType~=Enum.UserInputType.MouseButton1 and input.UserInputType~=Enum.UserInputType.Touch then return end
        if activeInput then return end
        activeInput=input;scrollWasEnabled=parent.ScrollingEnabled;parent.ScrollingEnabled=false
        fromPointer(input)
    end))
    track(UserInputService.InputChanged:Connect(function(input)
        if not alive() or not activeInput or not hit.Parent then return end
        local mouse=activeInput.UserInputType==Enum.UserInputType.MouseButton1
            and input.UserInputType==Enum.UserInputType.MouseMovement
        if mouse or input==activeInput then fromPointer(input) end
    end))
    track(UserInputService.InputEnded:Connect(function(input)
        if input==activeInput then release() end
    end))
    local control={Paint=paint,Hit=hit,Fill=fill,Knob=knob,Label=valueLabel,Card=card}
    paint(App.Layout.transparency)
    return control
end

App.Section(App.UI.pages["Server Info"],"Appearance")
App.UI.glassSlider=App.GlassSlider(App.UI.pages["Server Info"])

App.Section(App.UI.pages["Server Info"],"GUI Font")
App.UI.fontCard=App.Card(App.UI.pages["Server Info"],374)
App.UI.fontSelected=App.KeepFont(new("TextLabel",{Position=UDim2.fromOffset(14,10),
    Size=UDim2.new(1,-106,0,21),BackgroundTransparency=1,Font=Enum.Font.GothamBold,
    Text="FONT · "..App.Layout.font,TextSize=10,TextColor3=C.dim,
    TextXAlignment=Enum.TextXAlignment.Left,TextTruncate=Enum.TextTruncate.AtEnd},App.UI.fontCard),Enum.Font.GothamBold,10)
local defaultButton=new("TextButton",{Name="DefaultFont",AnchorPoint=Vector2.new(1,0),
    Position=UDim2.new(1,-14,0,9),Size=UDim2.fromOffset(68,25),BackgroundColor3=C.bg,
    BorderSizePixel=0,AutoButtonColor=false,Text="RESET",Font=Enum.Font.GothamBold,
    TextSize=9,TextColor3=C.text},App.UI.fontCard)
corner(defaultButton,7);App.KeepFont(defaultButton,Enum.Font.GothamBold,9)
defaultButton.Activated:Connect(function() App.SetFont("Default");playSound("click") end)
App.UI.fontPreview=new("TextLabel",{Name="FontPreview",Position=UDim2.fromOffset(14,43),
    Size=UDim2.new(1,-28,0,28),BackgroundTransparency=1,Font=Enum.Font.GothamBold,
    Text="QVARIKS · 0123456789",TextSize=17,TextColor3=C.white,
    TextXAlignment=Enum.TextXAlignment.Left,TextTruncate=Enum.TextTruncate.AtEnd},App.UI.fontCard)
App.UI.fontSearch=App.KeepFont(new("TextBox",{Name="FontSearch",Position=UDim2.fromOffset(14,84),
    Size=UDim2.new(1,-28,0,32),BackgroundColor3=C.bg,BorderSizePixel=0,ClearTextOnFocus=false,
    Text="",PlaceholderText="Search fonts...",PlaceholderColor3=C.dim,
    Font=Enum.Font.Gotham,TextSize=11,TextColor3=C.text,TextXAlignment=Enum.TextXAlignment.Left},App.UI.fontCard),Enum.Font.Gotham,11)
corner(App.UI.fontSearch,8)
new("UIPadding",{PaddingLeft=UDim.new(0,10),PaddingRight=UDim.new(0,10)},App.UI.fontSearch)
App.UI.fontList=new("ScrollingFrame",{Name="FontGallery",Position=UDim2.fromOffset(14,128),
    Size=UDim2.new(1,-28,1,-142),BackgroundTransparency=1,BorderSizePixel=0,
    CanvasSize=UDim2.new(),AutomaticCanvasSize=Enum.AutomaticSize.Y,ScrollBarThickness=3,
    ScrollBarImageColor3=C.stroke,ScrollingDirection=Enum.ScrollingDirection.Y},App.UI.fontCard)
new("UIGridLayout",{CellSize=UDim2.new(0.5,-7,0,60),CellPadding=UDim2.fromOffset(8,8),
    FillDirectionMaxCells=2,SortOrder=Enum.SortOrder.LayoutOrder},App.UI.fontList)
new("UIPadding",{PaddingTop=UDim.new(0,1),PaddingBottom=UDim.new(0,4),
    PaddingLeft=UDim.new(0,1),PaddingRight=UDim.new(0,5)},App.UI.fontList)
App.UI.fontTiles={}
function App.BuildFontGallery()
    if App.FontGalleryBuilt then return end
    App.FontGalleryBuilt=true
    -- Редко используемую галерею создаём только при открытии вкладки.
    task.spawn(function()
    for index,choice in ipairs(App.FontChoices) do
        if not alive() then return end
        local tile=new("TextButton",{Name="Font_"..choice.Name,Size=UDim2.fromOffset(220,60),
        BackgroundColor3=C.bg,BorderSizePixel=0,AutoButtonColor=false,Text="",LayoutOrder=index},App.UI.fontList)
    corner(tile,9)
    local stroke=mkStroke(tile,C.stroke,1,0.45)
    local marker=new("Frame",{Position=UDim2.fromOffset(0,16),Size=UDim2.fromOffset(3,28),
        BackgroundColor3=C.blue,BorderSizePixel=0,Visible=false},tile)
    corner(marker,2)
    App.KeepFont(new("TextLabel",{Position=UDim2.fromOffset(10,6),Size=UDim2.new(1,-20,0,16),
        BackgroundTransparency=1,Font=Enum.Font.Gotham,Text=choice.Label,TextSize=9,
        TextColor3=C.dim,TextXAlignment=Enum.TextXAlignment.Left,
        TextTruncate=Enum.TextTruncate.AtEnd},tile),Enum.Font.Gotham,9)
    App.KeepFont(new("TextLabel",{Position=UDim2.fromOffset(10,27),Size=UDim2.new(1,-20,0,23),
        BackgroundTransparency=1,Font=choice.Font or Enum.Font.GothamBold,Text="Qvariks 123",
        TextSize=12,TextColor3=C.text,TextXAlignment=Enum.TextXAlignment.Left,
        TextTruncate=Enum.TextTruncate.AtEnd},tile),choice.Font or Enum.Font.GothamBold,12)
        App.UI.fontTiles[choice.Name]={button=tile,stroke=stroke,marker=marker}
        tile.Activated:Connect(function() App.SetFont(choice.Name);playSound("click") end)
        if index%8==0 then task.wait() end
    end
    if alive() then
        App.SetFont(App.Layout.font,false)
        if App.FilterFonts then App.FilterFonts(App.UI.fontSearch.Text) end
    end
    end)
end
function App.FilterFonts(query)
    query=tostring(query or ""):lower():match("^%s*(.-)%s*$") or ""
    for name,tile in pairs(App.UI.fontTiles) do tile.button.Visible=name:lower():find(query,1,true)~=nil end
    App.UI.fontList.CanvasPosition=Vector2.new(0,0)
end
track(App.UI.fontSearch:GetPropertyChangedSignal("Text"):Connect(function()
    App.FilterFonts(App.UI.fontSearch.Text)
end))



-- Scale remains the final control on Server Info.
App.Section(App.UI.pages["Server Info"],"GUI Scale")
App.UI.scaleCard=App.Card(App.UI.pages["Server Info"],58)
App.UI.scaleLabel=new("TextLabel",{Position=UDim2.new(0.34,0,0,0),Size=UDim2.new(0.32,0,1,0),
    BackgroundTransparency=1,Font=Enum.Font.GothamBold,Text="100%",TextSize=16,
    TextColor3=C.white},App.UI.scaleCard)
function App.ChangeScale(delta)
    local current=math.floor(App.Layout.scale*20+0.5)
    App.Layout.scale=math.clamp(current+math.round(delta*20),10,30)/20
    App.Fit()
    App.SaveSoon()
end
for _,spec in ipairs({{delta=-0.05,text="− 5%",x=0.03},{delta=0.05,text="+ 5%",x=0.69}}) do
    local button=new("TextButton",{Position=UDim2.new(spec.x,0,0.5,-17),Size=UDim2.new(0.28,0,0,34),
        BackgroundColor3=C.bg,BorderSizePixel=0,AutoButtonColor=false,Font=Enum.Font.GothamBold,
        Text=spec.text,TextSize=12,TextColor3=C.text},App.UI.scaleCard)
    corner(button,9)
    button.Activated:Connect(function()
        App.ChangeScale(spec.delta)
    end)
end

-- ==================== POSITION / VIEWPORT FIT ====================
function App.Viewport()
    local camera=workspace.CurrentCamera
    local vp=camera and camera.ViewportSize or Vector2.new(1280,720)
    return Vector2.new(math.max(1,vp.X),math.max(1,vp.Y))
end

function App.Fit()
    local vp=App.Viewport()
    local fit=math.max(.05,math.min(1,(vp.X-20)/(1.5*App.Width),(vp.Y-20)/(1.5*App.Height)))
    local scale=fit*App.Layout.scale
    App.UI.scale.Scale=scale
    local halfX=math.min(0.5,(App.Width*scale/2+8)/vp.X)
    local halfY=math.min(0.5,(App.Height*scale/2+8)/vp.Y)
    App.Layout.x=math.clamp(App.Layout.x,halfX,1-halfX)
    App.Layout.y=math.clamp(App.Layout.y,halfY,1-halfY)
    App.UI.window.Position=UDim2.fromScale(App.Layout.x,App.Layout.y)
    App.UI.scaleLabel.Text=tostring(math.floor(App.Layout.scale*100+0.5)).."%"
end

App.Drag={active=false}
-- Проверяем область заголовка по экранным координатам: дочерние элементы не мешают вводу.
local function dragHit(guiObject, position)
    if not guiObject or not guiObject.Visible then return false end
    local p, size=guiObject.AbsolutePosition, guiObject.AbsoluteSize
    return position.X>=p.X and position.X<=p.X+size.X
        and position.Y>=p.Y and position.Y<=p.Y+size.Y
end
track(UserInputService.InputBegan:Connect(function(input)
    local kind=input.UserInputType
    if App.Drag.active or (kind~=Enum.UserInputType.MouseButton1 and kind~=Enum.UserInputType.Touch) then return end
    if not App.UI.gui.Enabled or not App.UI.window.Visible or not dragHit(App.UI.top,input.Position) then return end
    for _,button in ipairs({App.UI.Close,App.UI.Smaller,App.UI.Larger}) do
        if dragHit(button,input.Position) then return end
    end
    App.Drag={active=true,input=input,startX=input.Position.X,startY=input.Position.Y,
        x=App.Layout.x,y=App.Layout.y}
end))
track(UserInputService.InputChanged:Connect(function(input)
    local drag=App.Drag
    if not drag.active then return end
    local mouse=drag.input.UserInputType==Enum.UserInputType.MouseButton1
        and input.UserInputType==Enum.UserInputType.MouseMovement
    if not mouse and input~=drag.input then return end
    local vp=App.Viewport()
    App.Layout.x=drag.x+(input.Position.X-drag.startX)/vp.X
    App.Layout.y=drag.y+(input.Position.Y-drag.startY)/vp.Y
    App.Fit()
end))
track(UserInputService.InputEnded:Connect(function(input)
    local drag=App.Drag
    if drag.active and (input==drag.input or
        (drag.input.UserInputType==Enum.UserInputType.MouseButton1 and input.UserInputType==Enum.UserInputType.MouseButton1)) then
        drag.active=false
        App.SaveNow()
    end
end))

function App.HookCamera()
    if App.CameraConnection then App.CameraConnection:Disconnect() end
    local camera=workspace.CurrentCamera
    if camera then
        App.CameraConnection=track(camera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
            App.Fit();App.SaveSoon()
        end))
    end
end
track(workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
    App.HookCamera();App.Fit();App.SaveSoon()
end))
App.HookCamera();App.Fit()

-- ==================== MINIMIZE / CLEANUP ====================
App.UI.open=new("TextButton",{Name="OpenQvariks",AnchorPoint=Vector2.new(1,1),
    Position=UDim2.new(1,-18,1,-18),Size=UDim2.fromOffset(48,48),BackgroundColor3=C.card,
    BorderSizePixel=0,AutoButtonColor=false,Text="Q",Font=Enum.Font.GothamBold,TextSize=19,
    TextColor3=C.white,Visible=false},gui)
corner(App.UI.open,14);mkStroke(App.UI.open,C.stroke,1)
function App.SetOpen(open)
    if not open and App.ReleaseSlider then App.ReleaseSlider() end
    App.UI.window.Visible=open;App.UI.open.Visible=not open
    App.SaveNow()
end

App.UI.open.Activated:Connect(function() App.SetOpen(true) end)
-- ==================== BINDS PAGE ====================
App.Section(App.UI.pages.Bind,"Menu Bind")
App.ListeningBind=false
local function formatBindName(keyName)
    if not keyName or keyName=="None" or keyName=="" then return "NONE" end
    return keyName:upper()
end
do
    local row=App.Card(App.UI.pages.Bind,56)
    new("TextLabel",{Position=UDim2.fromOffset(14,8),Size=UDim2.new(1,-150,0,20),
        BackgroundTransparency=1,Font=Enum.Font.GothamMedium,Text="Toggle Menu",TextSize=13,
        TextColor3=C.text,TextXAlignment=Enum.TextXAlignment.Left,
        TextTruncate=Enum.TextTruncate.AtEnd},row)
    new("TextLabel",{Position=UDim2.fromOffset(14,29),Size=UDim2.new(1,-150,0,18),
        BackgroundTransparency=1,Font=Enum.Font.Gotham,Text="Hide or open the GUI",TextSize=10,
        TextColor3=C.dim,TextXAlignment=Enum.TextXAlignment.Left,
        TextTruncate=Enum.TextTruncate.AtEnd},row)
    local btn=new("TextButton",{AnchorPoint=Vector2.new(1,0.5),Position=UDim2.new(1,-12,0.5,0),
        Size=UDim2.fromOffset(118,30),BackgroundColor3=C.bg,BorderSizePixel=0,
        AutoButtonColor=false,Font=Enum.Font.GothamBold,Text=formatBindName(App.Binds.toggleGUI),
        TextSize=10,TextColor3=C.white,ZIndex=4,Active=true},row)
    corner(btn,8)
    local stroke=mkStroke(btn,C.stroke,1,0.35)
    App.UI.bindButton=btn
    App.UI.bindStroke=stroke
    btn.Activated:Connect(function()
        App.ListeningBind=not App.ListeningBind
        btn.Text=App.ListeningBind and "PRESS KEY..." or formatBindName(App.Binds.toggleGUI)
        stroke.Color=App.ListeningBind and C.blue or C.stroke
        playSound("click")
    end)
end

track(UserInputService.InputBegan:Connect(function(input)
    if input.UserInputType~=Enum.UserInputType.Keyboard then return end
    if App.ListeningBind then
        App.ListeningBind=false
        if input.KeyCode==Enum.KeyCode.Escape or input.KeyCode==Enum.KeyCode.Backspace then
            App.Binds.toggleGUI="None"
        elseif input.KeyCode~=Enum.KeyCode.Unknown then
            App.Binds.toggleGUI=input.KeyCode.Name
        end
        if App.UI.bindButton then App.UI.bindButton.Text=formatBindName(App.Binds.toggleGUI) end
        if App.UI.bindStroke then App.UI.bindStroke.Color=C.stroke end
        playSound("click")
        App.SaveNow()
        return
    end
    if UserInputService:GetFocusedTextBox() then return end
    local bind=App.Binds.toggleGUI
    if bind and bind~="None" and bind~="" and input.KeyCode.Name==bind then
        App.SetOpen(not App.UI.window.Visible)
    end
end))

function App.Stop()
    if App.Stopped then return end
    if App.ReleaseSlider then App.ReleaseSlider() end
    App.SaveNow();App.Stopped=true
    if ENV.__QCS2_TOKEN==TOKEN then ENV.__QCS2_TOKEN=TOKEN+1 end
    for _,connection in ipairs(Connections) do pcall(function() connection:Disconnect() end) end
    if gui.Parent then gui:Destroy() end
    if ENV.__QVARIKS_CLIENT==App then ENV.__QVARIKS_CLIENT=nil end
end
App.UI.Close.Activated:Connect(App.Stop)
App.UI.Smaller.Activated:Connect(function() App.ChangeScale(-.05) end)
App.UI.Larger.Activated:Connect(function() App.ChangeScale(.05) end)
ENV.__QVARIKS_CLIENT=App
track(gui.Destroying:Connect(function()
    if App.ReleaseSlider then App.ReleaseSlider() end
    App.SaveNow()
end))
if LP.OnTeleport then track(LP.OnTeleport:Connect(function() App.SaveNow() end)) end

App.SetFont(App.Layout.font,false)
App.SetGlass(App.Layout.transparency,false)
App.Ready=true
App.ShowPage(App.Layout.page)
App.GetCodesUI()
App.UpdateStatus()
App.SaveSoon()
task.spawn(function()
    local tick=0
    while alive() do
        tick=tick+1
        -- UI уже найден — перепроверяем раз в секунду; ещё не найден — ищем реже.
        if (App.Box and App.Box.Parent) or tick%4==0 then pcall(App.Prewarm) end
        task.wait(1)
    end
end)
App.Log("Ready · remote + GUI banner listeners.","success")
