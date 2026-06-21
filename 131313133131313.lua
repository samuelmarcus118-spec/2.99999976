local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

local bridgenet = require(ReplicatedStorage.Packages:WaitForChild("bridgenet"))
local SubmitBridge = bridgenet.ClientBridge("SubmitBridge")
local TypingBridge = bridgenet.ClientBridge("TypingBridge")

local isAutoPlay = false
local isSuggesting = false
local usedWords = {}
local words = {}
local currentLetter = ""

local autoModes = {"LONG", "KILLER", "RANDOM"}
local currentModeIndex = 1

local suggestModes = {"ALL", "LONG", "KILLER", "NORMAL"}
local currentSuggestModeIndex = 1



-- Fetch extra words from GitHub
local successExtra, resultExtra = pcall(function()
    return loadstring(game:HttpGet("https://raw.githubusercontent.com/samuelmarcus118-spec/Words.lua/main/Words.lua"))()
end)

if successExtra and type(resultExtra) == "table" then
    extraEnglishwords = resultExtra
else
    warn("Failed to load extraEnglishwords from GitHub. Check the URL or file format.") --dc to remove this
end

-- get standard 10k English words
local success, result = pcall(function()
    return game:HttpGet("https://raw.githubusercontent.com/first20hours/google-10000-english/master/google-10000-english-no-swears.txt")
end)

if success and result then
    for word in string.gmatch(result, "[^\r\n]+") do
        if #word >= 3 then
            table.insert(words, string.upper(word))
        end
    end
end

-- Merge extra words into main list
for _, word in ipairs(extraEnglishwords) do
    table.insert(words, string.upper(word))
end

local function getValidWord(startingLetter)
    local validWords = {}
    for _, word in ipairs(words) do
        if string.sub(word, 1, 1) == startingLetter and not usedWords[word] then
            table.insert(validWords, word)
        end
    end
    
    if #validWords == 0 then return nil end
    
    local mode = autoModes[currentModeIndex]
    
    if mode == "LONG" then
        table.sort(validWords, function(a, b) return #a > #b end)
        return validWords[1] 
        
    elseif mode == "KILLER" then
        local killerLetters = {Y=true, X=true, V=true, Z=true}
        local killerPool = {}
        for _, w in ipairs(validWords) do
            local lastChar = string.sub(w, -1, -1)
            if killerLetters[lastChar] then
                table.insert(killerPool, w)
            end
        end
        if #killerPool > 0 then
            return killerPool[math.random(1, #killerPool)]
        end
        return validWords[math.random(1, #validWords)] 
        
    else 
        return validWords[math.random(1, #validWords)]
    end
end


local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "WordHelperHub"
ScreenGui.ResetOnSpawn = false

local MainFrame = Instance.new("Frame")
MainFrame.Name = "MainFrame"
MainFrame.Size = UDim2.new(0, 220, 0, 135)
MainFrame.Position = UDim2.new(0.5, -110, 0.5, -50)
MainFrame.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
MainFrame.BorderSizePixel = 0
MainFrame.Parent = ScreenGui

local UICorner = Instance.new("UICorner")
UICorner.CornerRadius = UDim.new(0, 8)
UICorner.Parent = MainFrame

-- AutoPlay Toggle
local AutoPlayBtn = Instance.new("TextButton")
AutoPlayBtn.Size = UDim2.new(0.9, 0, 0, 30)
AutoPlayBtn.Position = UDim2.new(0.05, 0, 0, 10)
AutoPlayBtn.BackgroundColor3 = Color3.fromRGB(150, 40, 40)
AutoPlayBtn.Text = "AutoPlay: OFF"
AutoPlayBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
AutoPlayBtn.Font = Enum.Font.GothamBold
AutoPlayBtn.TextSize = 14
AutoPlayBtn.Parent = MainFrame

local AutoPlayCorner = Instance.new("UICorner")
AutoPlayCorner.CornerRadius = UDim.new(0, 8)
AutoPlayCorner.Parent = AutoPlayBtn

-- Auto Mode Selector
local AutoModeBtn = Instance.new("TextButton")
AutoModeBtn.Size = UDim2.new(0.9, 0, 0, 30)
AutoModeBtn.Position = UDim2.new(0.05, 0, 0, 50)
AutoModeBtn.BackgroundColor3 = Color3.fromRGB(180, 100, 0)
AutoModeBtn.Text = "Auto Mode: LONG"
AutoModeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
AutoModeBtn.Font = Enum.Font.GothamBold
AutoModeBtn.TextSize = 14
AutoModeBtn.Parent = MainFrame

local AutoModeCorner = Instance.new("UICorner")
AutoModeCorner.CornerRadius = UDim.new(0, 8)
AutoModeCorner.Parent = AutoModeBtn

-- Suggestion Toggle
local SuggestBtn = Instance.new("TextButton")
SuggestBtn.Size = UDim2.new(0.9, 0, 0, 30)
SuggestBtn.Position = UDim2.new(0.05, 0, 0, 90)
SuggestBtn.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
SuggestBtn.Text = "Suggestions: OFF"
SuggestBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
SuggestBtn.Font = Enum.Font.GothamBold
SuggestBtn.TextSize = 14
SuggestBtn.Parent = MainFrame

local SuggestCorner = Instance.new("UICorner")
SuggestCorner.CornerRadius = UDim.new(0, 8)
SuggestCorner.Parent = SuggestBtn

-- Suggestion Category Filter
local SuggestFilterBtn = Instance.new("TextButton")
SuggestFilterBtn.Size = UDim2.new(0.9, 0, 0, 30)
SuggestFilterBtn.Position = UDim2.new(0.05, 0, 0, 130)
SuggestFilterBtn.BackgroundColor3 = Color3.fromRGB(80, 80, 80)
SuggestFilterBtn.Text = "Filter: ALL"
SuggestFilterBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
SuggestFilterBtn.Font = Enum.Font.GothamBold
SuggestFilterBtn.TextSize = 14
SuggestFilterBtn.Visible = false
SuggestFilterBtn.Parent = MainFrame

local SuggestFilterCorner = Instance.new("UICorner")
SuggestFilterCorner.CornerRadius = UDim.new(0, 8)
SuggestFilterCorner.Parent = SuggestFilterBtn

-- Suggestion List
local SuggestionList = Instance.new("ScrollingFrame")
SuggestionList.Size = UDim2.new(0.9, 0, 0, 150)
SuggestionList.Position = UDim2.new(0.05, 0, 0, 170)
SuggestionList.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
SuggestionList.BorderSizePixel = 0
SuggestionList.ScrollBarThickness = 4
SuggestionList.Visible = false
SuggestionList.Parent = MainFrame

local ListLayout = Instance.new("UIListLayout")
ListLayout.SortOrder = Enum.SortOrder.LayoutOrder
ListLayout.Padding = UDim.new(0, 2)
ListLayout.Parent = SuggestionList

ScreenGui.Parent = PlayerGui


local function makeDraggable(gui)
    local dragging, dragInput, dragStart, startPos

    local function update(input)
        local delta = input.Position - dragStart
        gui.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
    end

    gui.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragStart = input.Position
            startPos = gui.Position
        end
    end)

    gui.InputChanged:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
            dragInput = input
        end
    end)

    UserInputService.InputChanged:Connect(function(input)
        if input == dragInput and dragging then
            update(input)
        end
    end)
    
    UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = false
        end
    end)
end

makeDraggable(MainFrame)


local function createCategoryHeader(text, color)
    local header = Instance.new("TextLabel")
    header.Size = UDim2.new(1, 0, 0, 20)
    header.BackgroundTransparency = 1
    header.Text = text
    header.TextColor3 = color
    header.Font = Enum.Font.GothamBold
    header.TextSize = 12
    header.Parent = SuggestionList
    return 20 
end

local function createWordButton(word)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, 0, 0, 25)
    btn.BackgroundColor3 = Color3.fromRGB(45, 45, 45)
    btn.Text = word .. " (" .. #word .. ")"
    btn.TextColor3 = Color3.fromRGB(255, 255, 255)
    btn.Font = Enum.Font.Gotham
    btn.TextSize = 12
    btn.Parent = SuggestionList
    
    btn.MouseButton1Click:Connect(function()
        TypingBridge:Fire(word)
        SubmitBridge:Fire(word)
        usedWords[word] = true
        btn.BackgroundColor3 = Color3.fromRGB(150, 40, 40)
        btn.Text = "SUBMITTED"
        task.delay(1, function() btn:Destroy() end)
    end)
    return 27 
end

local function updateSuggestions(letter)
    for _, child in ipairs(SuggestionList:GetChildren()) do
        if not child:IsA("UIListLayout") then
            child:Destroy()
        end
    end

    local validWords = {}
    for _, word in ipairs(words) do
        if string.sub(word, 1, 1) == letter and not usedWords[word] then
            table.insert(validWords, word)
        end
    end

    local longPool = {}
    for _, w in ipairs(validWords) do table.insert(longPool, w) end
    table.sort(longPool, function(a, b) return #a > #b end)

    local killerLetters = {Y=true, X=true, V=true, Z=true}
    local ySize = 0
    local filter = suggestModes[currentSuggestModeIndex]

    if filter == "ALL" then
        local longWords = {}
        local killerWords = {}
        local normalWords = {}
        local addedToUI = {}

        for i = 1, math.min(10, #longPool) do
            local w = longPool[i]
            table.insert(longWords, w)
            addedToUI[w] = true
        end

        for _, w in ipairs(validWords) do
            local lastChar = string.sub(w, -1, -1)
            if killerLetters[lastChar] and not addedToUI[w] then
                table.insert(killerWords, w)
                addedToUI[w] = true
                if #killerWords >= 15 then break end
            end
        end

        for _, w in ipairs(validWords) do
            if not addedToUI[w] then
                table.insert(normalWords, w)
                addedToUI[w] = true
                if (#longWords + #killerWords + #normalWords) >= 50 then break end
            end
        end

        if #longWords > 0 then
            ySize = ySize + createCategoryHeader("🔥 LONG WORDS", Color3.fromRGB(255, 100, 100))
            for _, w in ipairs(longWords) do ySize = ySize + createWordButton(w) end
        end

        if #killerWords > 0 then
            ySize = ySize + createCategoryHeader("💀 KILLER WORDS", Color3.fromRGB(200, 100, 255))
            for _, w in ipairs(killerWords) do ySize = ySize + createWordButton(w) end
        end

        if #normalWords > 0 then
            ySize = ySize + createCategoryHeader("🔹 NORMAL WORDS", Color3.fromRGB(100, 200, 255))
            for _, w in ipairs(normalWords) do ySize = ySize + createWordButton(w) end
        end

    elseif filter == "LONG" then
        ySize = ySize + createCategoryHeader("🔥 LONG WORDS ONLY", Color3.fromRGB(255, 100, 100))
        for i = 1, math.min(50, #longPool) do
            ySize = ySize + createWordButton(longPool[i])
        end

    elseif filter == "KILLER" then
        ySize = ySize + createCategoryHeader("💀 KILLER WORDS ONLY", Color3.fromRGB(200, 100, 255))
        local count = 0
        for _, w in ipairs(validWords) do
            local lastChar = string.sub(w, -1, -1)
            if killerLetters[lastChar] then
                ySize = ySize + createWordButton(w)
                count = count + 1
                if count >= 50 then break end
            end
        end

    elseif filter == "NORMAL" then
        ySize = ySize + createCategoryHeader("🔹 NORMAL WORDS ONLY", Color3.fromRGB(100, 200, 255))
        local count = 0
        for _, w in ipairs(validWords) do
            local lastChar = string.sub(w, -1, -1)
            if not killerLetters[lastChar] then
                ySize = ySize + createWordButton(w)
                count = count + 1
                if count >= 50 then break end
            end
        end
    end

    SuggestionList.CanvasSize = UDim2.new(0, 0, 0, ySize)
end


AutoPlayBtn.MouseButton1Click:Connect(function()
    isAutoPlay = not isAutoPlay
    if isAutoPlay then
        AutoPlayBtn.Text = "AutoPlay: ON"
        AutoPlayBtn.BackgroundColor3 = Color3.fromRGB(40, 150, 40)
    else
        AutoPlayBtn.Text = "AutoPlay: OFF"
        AutoPlayBtn.BackgroundColor3 = Color3.fromRGB(150, 40, 40)
    end
end)

AutoModeBtn.MouseButton1Click:Connect(function()
    currentModeIndex = currentModeIndex + 1
    if currentModeIndex > #autoModes then
        currentModeIndex = 1
    end
    AutoModeBtn.Text = "Auto Mode: " .. autoModes[currentModeIndex]
end)

SuggestBtn.MouseButton1Click:Connect(function()
    isSuggesting = not isSuggesting
    SuggestionList.Visible = isSuggesting
    SuggestFilterBtn.Visible = isSuggesting
    
    if isSuggesting then
        SuggestBtn.Text = "Suggestions: ON"
        SuggestBtn.BackgroundColor3 = Color3.fromRGB(0, 120, 200)
        MainFrame.Size = UDim2.new(0, 220, 0, 330)
        if currentLetter ~= "" then
            updateSuggestions(currentLetter)
        end
    else
        SuggestBtn.Text = "Suggestions: OFF"
        SuggestBtn.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
        MainFrame.Size = UDim2.new(0, 220, 0, 135)
    end
end)

SuggestFilterBtn.MouseButton1Click:Connect(function()
    currentSuggestModeIndex = currentSuggestModeIndex + 1
    if currentSuggestModeIndex > #suggestModes then
        currentSuggestModeIndex = 1
    end
    SuggestFilterBtn.Text = "Filter: " .. suggestModes[currentSuggestModeIndex]
    
    if currentLetter ~= "" then
        updateSuggestions(currentLetter)
    end
end)
task.spawn(function()
    while task.wait(0.5) do
        pcall(function()
            local activeFrame = nil
            local reqLetter = ""
            
            for _, gui in ipairs(PlayerGui:GetChildren()) do
                local frame = gui:FindFirstChild("Frame")
                local letterLabel = gui:FindFirstChild("Letter")
                
                if frame and letterLabel and frame.Visible then
                    activeFrame = frame
                    reqLetter = string.gsub(letterLabel.Text, "%s+", "")
                    break
                end
            end
            
            if activeFrame and reqLetter ~= "" and reqLetter ~= "?" then
                if isSuggesting and reqLetter ~= currentLetter then
                    currentLetter = reqLetter
                    updateSuggestions(reqLetter)
                end
                
                if not isSuggesting then
                    currentLetter = reqLetter
                end
                
                if isAutoPlay then
                    local wordToUse = getValidWord(reqLetter)
                    
                    if wordToUse then
                        usedWords[wordToUse] = true
                        
                        local textBox = activeFrame:FindFirstChild("TextBox")
                        if textBox then textBox.Text = wordToUse end
                        
                        TypingBridge:Fire(wordToUse)
                        task.wait(0.2)
                        SubmitBridge:Fire(wordToUse)
                        
                        if isSuggesting then
                            updateSuggestions(reqLetter)
                        end
                        
                        task.wait(2.5) 
                    end
                end
            else
                if currentLetter ~= "" then
                    currentLetter = ""
                    if isSuggesting then
                        for _, child in ipairs(SuggestionList:GetChildren()) do
                            if not child:IsA("UIListLayout") then child:Destroy() end
                        end
                    end
                end
            end
        end)
    end
end)
