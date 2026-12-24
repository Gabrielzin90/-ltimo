-- Botão móvel "ez" | Arceus X
-- toque: envia "ez" | arraste: move o botão
-- auto execute: volta sozinho depois de trocar de server

-- o script fica guardado em texto para poder se recarregar no próximo server
local CODIGO = [==[
local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local TextChatService = game:GetService("TextChatService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

if not game:IsLoaded() then game.Loaded:Wait() end
local LP = Players.LocalPlayer

local genv = (getgenv and getgenv()) or _G
if genv.EzButtonStop then pcall(genv.EzButtonStop) end

local TRANSPARENCIA = 0.5
local COOLDOWN = 4     -- segundos entre um ez e outro
local LIMITE_SPAM = 5  -- toques durante o cooldown que ativam o bloqueio
local BLOQUEIO = 60    -- segundos sem ez depois do spam

-- auto execute: agenda o script para o próximo server (uma vez por server)
local agendar = queue_on_teleport or queueonteleport
	or (syn and syn.queue_on_teleport)
	or (fluxus and fluxus.queue_on_teleport)

if agendar and genv.EzCodigo and genv.EzAgendado ~= game.JobId then
	genv.EzAgendado = game.JobId
	agendar(string.format(
		"local g = (getgenv and getgenv()) or _G\ng.EzCodigo = %q\nloadstring(g.EzCodigo)()",
		genv.EzCodigo
	))
end

local function sendEz()
	pcall(function()
		if TextChatService.ChatVersion == Enum.ChatVersion.TextChatService then
			local channels = TextChatService:FindFirstChild("TextChannels")
			local channel = channels and channels:FindFirstChild("RBXGeneral")
			if not channel then
				local bar = TextChatService:FindFirstChildOfClass("ChatInputBarConfiguration")
				channel = bar and bar.TargetTextChannel
			end
			if channel then channel:SendAsync("ez") end
		else
			local events = ReplicatedStorage:FindFirstChild("DefaultChatSystemChatEvents")
			local say = events and events:FindFirstChild("SayMessageRequest")
			if say then say:FireServer("ez", "All") end
		end
	end)
end

local gui = Instance.new("ScreenGui")
gui.Name = "EzButton"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 999
pcall(function() gui.Parent = (gethui and gethui()) or game:GetService("CoreGui") end)
if not gui.Parent then gui.Parent = LP:WaitForChild("PlayerGui") end

local button = Instance.new("TextButton")
button.Size = UDim2.fromOffset(64, 64)
button.Position = UDim2.new(1, -90, 0.35, 0)
button.BackgroundColor3 = Color3.new(1, 1, 1)
button.BackgroundTransparency = TRANSPARENCIA
button.BorderSizePixel = 0
button.Text = ""
button.Parent = gui

local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(1, 0)
corner.Parent = button

local gradient = Instance.new("UIGradient")
gradient.Color = ColorSequence.new(Color3.fromRGB(0, 0, 0), Color3.fromRGB(109, 40, 217))
gradient.Rotation = 90
gradient.Parent = button

local stroke = Instance.new("UIStroke")
stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
stroke.Color = Color3.fromRGB(168, 85, 247)
stroke.Thickness = 2
stroke.Transparency = TRANSPARENCIA
stroke.Parent = button

-- label separado: o gradiente do botão também pintaria o texto
local label = Instance.new("TextLabel")
label.Size = UDim2.fromScale(1, 1)
label.BackgroundTransparency = 1
label.Font = Enum.Font.GothamBold
label.Text = "ez"
label.TextColor3 = Color3.new(1, 1, 1)
label.TextSize = 22
label.TextTransparency = TRANSPARENCIA
label.Parent = button

-- avisos ficam nítidos para dar para ler; o "ez" parado fica meio transparente
local function mostrar(texto, tamanho, transparencia)
	label.Text = texto
	label.TextSize = tamanho
	label.TextTransparency = transparencia or 0
end

-- mini animação: a bola acende e solta uma onda
local function animar()
	local info = TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

	button.BackgroundTransparency = 0
	TweenService:Create(button, info, { BackgroundTransparency = TRANSPARENCIA }):Play()

	local onda = Instance.new("Frame")
	onda.AnchorPoint = Vector2.new(0.5, 0.5)
	onda.Position = UDim2.fromScale(0.5, 0.5)
	onda.Size = UDim2.fromScale(1, 1)
	onda.BackgroundTransparency = 1
	onda.Parent = button

	local redondo = Instance.new("UICorner")
	redondo.CornerRadius = UDim.new(1, 0)
	redondo.Parent = onda

	local borda = Instance.new("UIStroke")
	borda.Color = Color3.fromRGB(216, 180, 254)
	borda.Thickness = 4
	borda.Parent = onda

	TweenService:Create(onda, info, { Size = UDim2.fromScale(1.8, 1.8) }):Play()
	TweenService:Create(borda, info, { Transparency = 1 }):Play()
	task.delay(0.5, function() onda:Destroy() end)
end

-- cooldown e bloqueio por spam
local estado = "pronto" -- "pronto" | "cooldown" | "bloqueado"
local spam = 0
local contagem

local function contar(segundos, desenhar)
	if contagem then task.cancel(contagem) end
	contagem = task.spawn(function()
		for s = segundos, 1, -1 do
			desenhar(s)
			task.wait(1)
		end
		contagem, estado, spam = nil, "pronto", 0
		mostrar("ez", 22, TRANSPARENCIA)
	end)
end

local function tocar()
	if estado == "bloqueado" then return end

	if estado == "cooldown" then
		spam = spam + 1
		if spam >= LIMITE_SPAM then
			estado = "bloqueado"
			contar(BLOQUEIO, function(s)
				mostrar("1 minuto\nsem ez\n" .. s .. "s", 12)
			end)
		end
		return
	end

	estado, spam = "cooldown", 0
	animar()
	contar(COOLDOWN, function(s)
		mostrar(s == COOLDOWN and "✓" or tostring(s), 22)
	end)
	task.spawn(sendEz)
end

-- arrastar (acima de 10 px conta como arrasto e não envia)
local activeInput, dragStart, startX, startY
local moved = false

button.InputBegan:Connect(function(input)
	local kind = input.UserInputType
	if kind ~= Enum.UserInputType.Touch and kind ~= Enum.UserInputType.MouseButton1 then return end
	local screen, pos = gui.AbsoluteSize, button.Position
	activeInput, dragStart, moved = input, input.Position, false
	startX = pos.X.Scale * screen.X + pos.X.Offset
	startY = pos.Y.Scale * screen.Y + pos.Y.Offset
end)

local changed = UIS.InputChanged:Connect(function(input)
	if not activeInput then return end
	-- no toque só vale o mesmo dedo (o do analógico não arrasta o botão)
	local mouse = activeInput.UserInputType == Enum.UserInputType.MouseButton1
		and input.UserInputType == Enum.UserInputType.MouseMovement
	if input ~= activeInput and not mouse then return end

	local delta = input.Position - dragStart
	if delta.Magnitude > 10 then moved = true end
	if not moved then return end

	local screen, size = gui.AbsoluteSize, button.AbsoluteSize
	button.Position = UDim2.fromOffset(
		math.clamp(startX + delta.X, 0, screen.X - size.X),
		math.clamp(startY + delta.Y, 0, screen.Y - size.Y)
	)
end)

local ended = UIS.InputEnded:Connect(function(input)
	if not activeInput then return end
	local mouse = activeInput.UserInputType == Enum.UserInputType.MouseButton1
		and input.UserInputType == Enum.UserInputType.MouseButton1
	if input == activeInput or mouse then activeInput = nil end
end)

button.Activated:Connect(function()
	if not moved then tocar() end
end)

genv.EzButtonStop = function()
	if contagem then task.cancel(contagem) end
	changed:Disconnect()
	ended:Disconnect()
	gui:Destroy()
end
]==]

local genv = (getgenv and getgenv()) or _G
genv.EzCodigo = CODIGO
loadstring(CODIGO)()
