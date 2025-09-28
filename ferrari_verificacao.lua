local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local CoreGui = game:GetService("CoreGui")

local LOCAL_PLAYER = Players.LocalPlayer

-- Config
local LOADING_TIME = 10
local MESSAGE_TIME = 6
local LOADING_BAR_MAX = 12
local EXPLOIT_SPEED_THRESHOLD = 150 -- studs/s (ajuste se quiser mais sensível)
local TELEPORT_DELTA_THRESHOLD = 60 -- studs em curto espaço => suspeita
local TELEPORT_CHECK_INTERVAL = 0.4

-- Lista exemplifica de "famosos" (edite conforme quiser)
local FAMOUS_NAMES = {
	"Michael", "Cristiano", "Neymar", "PewDiePie", "Notable", "Admin", "YouTuber"
}

-- UI base
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "FerrariVerificacaoGui"
screenGui.ResetOnSpawn = false
screenGui.Parent = CoreGui

-- Loading frame
local loadingFrame = Instance.new("Frame")
loadingFrame.Size = UDim2.new(1, 0, 1, 0)
loadingFrame.Position = UDim2.new(0, 0, 0, 0)
loadingFrame.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
loadingFrame.Parent = screenGui

local ferrariImage = Instance.new("ImageLabel")
ferrariImage.Name = "FerrariImage"
ferrariImage.Size = UDim2.new(0, 520, 0, 260)
ferrariImage.Position = UDim2.new(0.5, -260, 0.28, -130)
ferrariImage.BackgroundTransparency = 1
ferrariImage.Image = "rbxassetid://INSERT_ID_DA_FERRARI_AQUI"
ferrariImage.Parent = loadingFrame

local loadingText = Instance.new("TextLabel")
loadingText.Size = UDim2.new(0, 600, 0, 50)
loadingText.Position = UDim2.new(0.5, -300, 0.62, 0)
loadingText.BackgroundTransparency = 1
loadingText.TextColor3 = Color3.fromRGB(255, 215, 0)
loadingText.Font = Enum.Font.SourceSansBold
loadingText.TextSize = 28
loadingText.Text = "Carregando Ferrari Verificação..."
loadingText.Parent = loadingFrame

local versionText = Instance.new("TextLabel")
versionText.Size = UDim2.new(0, 420, 0, 28)
versionText.Position = UDim2.new(0.5, -210, 0.75, 0)
versionText.BackgroundTransparency = 1
versionText.TextColor3 = Color3.fromRGB(255, 215, 0)
versionText.Font = Enum.Font.SourceSansBold
versionText.TextSize = 20
versionText.Text = "v1.0 | Criado por Leo/Rafa"
versionText.Parent = loadingFrame

-- Optional nice loading bar background
local barBg = Instance.new("Frame")
barBg.Size = UDim2.new(0, 520, 0, 18)
barBg.Position = UDim2.new(0.5, -260, 0.68, 30)
barBg.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
barBg.BorderSizePixel = 0
barBg.Parent = loadingFrame

local barFill = Instance.new("Frame")
barFill.Size = UDim2.new(0, 0, 1, 0)
barFill.Position = UDim2.new(0, 0, 0, 0)
barFill.BackgroundColor3 = Color3.fromRGB(255, 215, 0)
barFill.BorderSizePixel = 0
barFill.Parent = barBg

-- Mensagens (sistema para empilhar e sumir)
local mensagensAtuais = {}

local function reorganizarMensagens()
	for i, v in ipairs(mensagensAtuais) do
		if v and v.Parent then
			v.Position = UDim2.new(0.5, -225, 0, 50 + (i-1) * 45)
		end
	end
end

local function criarMensagem(texto)
	local mensagem = Instance.new("TextLabel")
	mensagem.Size = UDim2.new(0, 450, 0, 40)
	mensagem.Position = UDim2.new(0.5, -225, 0, 50)
	mensagem.BackgroundTransparency = 0.2
	mensagem.BackgroundColor3 = Color3.fromRGB(255, 255, 0)
	mensagem.TextColor3 = Color3.fromRGB(0, 0, 0)
	mensagem.Font = Enum.Font.SourceSansBold
	mensagem.TextSize = 20
	mensagem.Text = texto
	mensagem.ZIndex = 10
	mensagem.Parent = screenGui

	table.insert(mensagensAtuais, mensagem)
	reorganizarMensagens()

	task.delay(MESSAGE_TIME, function()
		if mensagem and mensagem.Parent then
			mensagem:Destroy()
		end
		for i, v in ipairs(mensagensAtuais) do
			if v == mensagem then
				table.remove(mensagensAtuais, i)
				break
			end
		end
		reorganizarMensagens()
	end)
end

-- Detectores simples (cliente observa o mundo e avisa localmente)
local function isFamous(name)
	for _, v in ipairs(FAMOUS_NAMES) do
		if string.find(string.lower(name), string.lower(v)) then
			return true
		end
	end
	return false
end

-- Monitoramento básico de exploits (velocidade / teleporte)
local monitored = {} -- player -> dados

local function startMonitorPlayer(player)
	if monitored[player] then return end
	monitored[player] = {lastPos = nil, lastTime = tick(), suspicious = 0}

	local function onCharAdded(char)
		local hrp = char:WaitForChild("HumanoidRootPart", 5)
		if not hrp then return end
		monitored[player].lastPos = hrp.Position
		monitored[player].lastTime = tick()

		task.spawn(function()
			while char.Parent do
				local data = monitored[player]
				if not data or not data.lastPos then break end
				local now = tick()
				local pos = hrp.Position
				local dt = now - data.lastTime
				if dt > 0 then
					local dist = (pos - data.lastPos).Magnitude
					local speed = dist / dt
					-- velocidade anormal
					if speed > EXPLOIT_SPEED_THRESHOLD then
						criarMensagem(player.Name .. " possivelmente com exploit (velocidade: " .. math.floor(speed) .. ")")
						data.suspicious = data.suspicious + 1
					end
					-- teleporte brusco
					if dist > TELEPORT_DELTA_THRESHOLD then
						criarMensagem(player.Name .. " possivelmente com exploit (teleporte detectado)")
						data.suspicious = data.suspicious + 1
					end
					data.lastPos = pos
					data.lastTime = now
				end
				task.wait(TELEPORT_CHECK_INTERVAL)
			end
		end)
	end

	player.CharacterAdded:Connect(onCharAdded)
	if player.Character then
		onCharAdded(player.Character)
	end
end

local function stopMonitorPlayer(player)
	monitored[player] = nil
end

-- Conexões para players
local function onPlayerAdded(p)
	criarMensagem(p.Name .. " entrou")

	-- checar impersonation (nome parecido com famoso)
	if isFamous(p.Name) or (p.DisplayName and isFamous(p.DisplayName)) then
		criarMensagem(p.Name .. " está fingindo ser famoso")
	end

	-- iniciar monitoramento de exploit
	startMonitorPlayer(p)

	-- regenerou detect via CharacterAdded
	p.CharacterAdded:Connect(function()
		criarMensagem(p.Name .. " regenerou")
	end)
end

local function onPlayerRemoving(p)
	criarMensagem(p.Name .. " saiu")
	stopMonitorPlayer(p)
end

-- Inicializa monitor para todos já presentes
for _, p in ipairs(Players:GetPlayers()) do
	startMonitorPlayer(p)
end

Players.PlayerAdded:Connect(function(p)
	onPlayerAdded(p)
end)
Players.PlayerRemoving:Connect(function(p)
	onPlayerRemoving(p)
end)

-- Também detectar novos que já existiam (mostrar entrou para todos que estiverem presentes ao ativar)
for _, p in ipairs(Players:GetPlayers()) do
	criarMensagem(p.Name .. " entrou")
end

-- Loading animation
task.spawn(function()
	local t0 = tick()
	local elapsed = 0
	local step = 0
	while elapsed < LOADING_TIME do
		step = step + 1
		local frac = math.clamp(step / LOADING_BAR_MAX, 0, 1)
		barFill.Size = UDim2.new(frac, 0, 1, 0)
		local dots = string.rep(".", (step % 4))
		loadingText.Text = "Carregando Ferrari Verificação" .. dots
		task.wait(LOADING_TIME / LOADING_BAR_MAX)
		elapsed = tick() - t0
	end

	-- finaliza loading
	loadingFrame:Destroy()
	criarMensagem("Ferrari Verificação Ativo")
end)
