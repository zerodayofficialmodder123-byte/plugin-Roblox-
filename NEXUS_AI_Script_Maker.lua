
-- NEXUS AI SCRIPT MAKER
-- Roblox Studio Plugin
-- AI powered by Groq API

local HttpService = game:GetService("HttpService")
local ServerScriptService = game:GetService("ServerScriptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local API_URL = "https://api.groq.com/openai/v1/chat/completions"
local MODEL = "llama-3.3-70b-versatile"
local SETTING_KEY = "NEXUS_GROQ_API_KEY"

-- Toolbar
local toolbar = plugin:CreateToolbar("NEXUS AI")
local openButton = toolbar:CreateButton(
    "NEXUSScriptMaker",
    "Open NEXUS AI Script Maker",
    ""
)

-- Widget
local widgetInfo = DockWidgetPluginGuiInfo.new(
    Enum.InitialDockState.Right,
    false,
    false,
    390,
    560,
    320,
    420
)

local widget = plugin:CreateDockWidgetPluginGui(
    "NEXUS_AI_SCRIPT_MAKER",
    widgetInfo
)

widget.Title = "NEXUS AI Script Maker"

-- UI helpers
local function create(class, properties, parent)
    local obj = Instance.new(class)

    for key, value in pairs(properties) do
        obj[key] = value
    end

    obj.Parent = parent
    return obj
end

local root = create("Frame", {
    Size = UDim2.fromScale(1, 1),
    BackgroundColor3 = Color3.fromRGB(18, 20, 29),
    BorderSizePixel = 0
}, widget)

create("UIPadding", {
    PaddingTop = UDim.new(0, 12),
    PaddingBottom = UDim.new(0, 12),
    PaddingLeft = UDim.new(0, 12),
    PaddingRight = UDim.new(0, 12)
}, root)

create("UIListLayout", {
    Padding = UDim.new(0, 8),
    SortOrder = Enum.SortOrder.LayoutOrder
}, root)

local function makeLabel(text, height, order)
    return create("TextLabel", {
        Size = UDim2.new(1, 0, 0, height),
        BackgroundTransparency = 1,
        Text = text,
        TextColor3 = Color3.fromRGB(240, 242, 255),
        TextSize = 14,
        Font = Enum.Font.GothamMedium,
        TextXAlignment = Enum.TextXAlignment.Left,
        LayoutOrder = order
    }, root)
end

local function makeInput(name, placeholder, height, order, multiline)
    return create("TextBox", {
        Name = name,
        Size = UDim2.new(1, 0, 0, height),
        BackgroundColor3 = Color3.fromRGB(32, 36, 49),
        BorderSizePixel = 0,
        TextColor3 = Color3.fromRGB(245, 245, 255),
        PlaceholderColor3 = Color3.fromRGB(145, 150, 170),
        PlaceholderText = placeholder,
        Text = "",
        TextSize = 13,
        Font = Enum.Font.Code,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = multiline and Enum.TextYAlignment.Top
            or Enum.TextYAlignment.Center,
        ClearTextOnFocus = false,
        MultiLine = multiline or false,
        TextWrapped = false,
        LayoutOrder = order
    }, root)
end

local function makeButton(text, order)
    return create("TextButton", {
        Size = UDim2.new(1, 0, 0, 36),
        BackgroundColor3 = Color3.fromRGB(75, 99, 220),
        BorderSizePixel = 0,
        Text = text,
        TextColor3 = Color3.new(1, 1, 1),
        TextSize = 13,
        Font = Enum.Font.GothamBold,
        LayoutOrder = order
    }, root)
end

-- Header
makeLabel("NEXUS AI SCRIPT MAKER", 25, 1)

-- API key
makeLabel("GROQ API KEY", 18, 2)

local keyBox = makeInput(
    "APIKey",
    "Paste Groq API key...",
    34,
    3,
    false
)

keyBox.Text = plugin:GetSetting(SETTING_KEY) or ""

local saveButton = makeButton("SAVE API KEY", 4)

-- Prompt
makeLabel("DESCRIBE YOUR SCRIPT", 18, 5)

local promptBox = makeInput(
    "Prompt",
    "Example: Create a working door system...",
    75,
    6,
    true
)

-- Script type
makeLabel("SCRIPT TYPE", 18, 7)

local typeRow = create("Frame", {
    Size = UDim2.new(1, 0, 0, 34),
    BackgroundTransparency = 1,
    LayoutOrder = 8
}, root)

create("UIListLayout", {
    FillDirection = Enum.FillDirection.Horizontal,
    Padding = UDim.new(0, 5)
}, typeRow)

local selectedType = "Script"
local typeButtons = {}

local function selectType(value)
    selectedType = value

    for name, button in pairs(typeButtons) do
        button.BackgroundColor3 =
            name == value
            and Color3.fromRGB(75, 99, 220)
            or Color3.fromRGB(42, 46, 61)
    end
end

for _, name in ipairs({
    "Script",
    "LocalScript",
    "ModuleScript"
}) do
    local button = create("TextButton", {
        Size = UDim2.new(1/3, -4, 1, 0),
        BackgroundColor3 = Color3.fromRGB(42, 46, 61),
        BorderSizePixel = 0,
        Text = name,
        TextColor3 = Color3.new(1, 1, 1),
        TextSize = 11,
        Font = Enum.Font.GothamMedium
    }, typeRow)

    typeButtons[name] = button

    button.MouseButton1Click:Connect(function()
        selectType(name)
    end)
end

selectType("Script")

-- Generate
local generateButton = makeButton("GENERATE WITH AI", 9)

-- Code preview
makeLabel("GENERATED LUAU CODE", 18, 10)

local codeBox = makeInput(
    "CodePreview",
    "-- Generated code appears here",
    185,
    11,
    true
)

-- Create script
local createButton = makeButton(
    "CREATE SCRIPT IN EXPLORER",
    12
)

local statusLabel = makeLabel(
    "NEXUS READY. Enter your API key.",
    36,
    13
)

statusLabel.TextWrapped = true
statusLabel.TextColor3 = Color3.fromRGB(160, 190, 255)

local function setStatus(message, isError)
    statusLabel.Text = message

    statusLabel.TextColor3 = isError
        and Color3.fromRGB(255, 130, 130)
        or Color3.fromRGB(160, 190, 255)
end

-- Save API key
saveButton.MouseButton1Click:Connect(function()
    local key = keyBox.Text:gsub("%s+", "")

    if key == "" then
        setStatus("Enter your Groq API key first.", true)
        return
    end

    plugin:SetSetting(SETTING_KEY, key)
    setStatus("API key saved locally.")
end)

-- Remove Markdown fences
local function cleanCode(source)
    source = source:gsub("^%s*```[%w_%-]*%s*", "")
    source = source:gsub("%s*```%s*$", "")
    return source
end

-- Generate code
generateButton.MouseButton1Click:Connect(function()
    local apiKey = keyBox.Text:gsub("%s+", "")
    local prompt = promptBox.Text
    local scriptType = selectedType

    if apiKey == "" then
        setStatus("API key is missing.", true)
        return
    end

    if prompt:gsub("%s+", "") == "" then
        setStatus("Describe your script first.", true)
        return
    end

    generateButton.Text = "GENERATING..."
    generateButton.Active = false

    setStatus("Connecting to Groq AI...")

    task.spawn(function()
        local requestData = {
            model = MODEL,
            temperature = 0.2,
            messages = {
                {
                    role = "system",
                    content =
                        "You are an expert Roblox Luau developer. " ..
                        "Return only valid Luau code without Markdown. " ..
                        "The requested script type is " .. scriptType .. "."
                },
                {
                    role = "user",
                    content = prompt
                }
            }
        }

        local success, response = pcall(function()
            return HttpService:RequestAsync({
                Url = API_URL,
                Method = "POST",
                Headers = {
                    ["Content-Type"] = "application/json",
                    ["Authorization"] = "Bearer " .. apiKey
                },
                Body = HttpService:JSONEncode(requestData)
            })
        end)

        generateButton.Text = "GENERATE WITH AI"
        generateButton.Active = true

        if not success then
            setStatus(
                "Request failed: " .. tostring(response),
                true
            )
            return
        end

        if not response.Success then
            setStatus(
                "Groq HTTP error: " .. tostring(response.StatusCode),
                true
            )
            return
        end

        local decodedSuccess, data = pcall(function()
            return HttpService:JSONDecode(response.Body)
        end)

        if not decodedSuccess then
            setStatus("Could not decode AI response.", true)
            return
        end

        local content =
            data.choices
            and data.choices[1]
            and data.choices[1].message
            and data.choices[1].message.content

        if type(content) ~= "string" or content == "" then
            setStatus("AI returned empty code.", true)
            return
        end

        codeBox.Text = cleanCode(content)

        setStatus("Code generated! Review it before creating.")
    end)
end)

-- Insert into Explorer
createButton.MouseButton1Click:Connect(function()
    local source = codeBox.Text

    if source:gsub("%s+", "") == "" then
        setStatus("There is no code to insert.", true)
        return
    end

    local object

    if selectedType == "LocalScript" then
        object = Instance.new("LocalScript")
        object.Parent =
            StarterPlayer:WaitForChild("StarterPlayerScripts")

    elseif selectedType == "ModuleScript" then
        object = Instance.new("ModuleScript")
        object.Parent = ReplicatedStorage

    else
        object = Instance.new("Script")
        object.Parent = ServerScriptService
    end

    object.Name = "NexusGeneratedScript"
    object.Source = source

    setStatus(
        "Created in " .. object.Parent:GetFullName()
    )
end)

-- Open / close widget
openButton.Click:Connect(function()
    widget.Enabled = not widget.Enabled
end)
