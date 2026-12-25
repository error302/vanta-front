-- DEV_ONLY. Separate local solo probe. Deploy manually and leave controls untouched.
local fs = require("@lune/fs")
local rb = require("@lune/roblox")
local luau = require("@lune/luau")
local tag = assert(require("@lune/process").args[1], "Supply the harbor build tag")
assert(tag:match("^[%w_-]+$"))
local output = "places/Roster-" .. tag .. ".rbxl"
assert(not fs.isFile(output), "Use a fresh tag. Existing probe preserved.")
local place = rb.deserializePlace(fs.readFile("places/DeadHarbor-" .. tag .. ".rbxl"))
assert(place.ReplicatedStorage:GetAttribute("VFMap") == "DeadHarbor", "Expected the isolated Dead Harbor build")
assert(place.ServerScriptService.server:FindFirstChild("HarborOpponents"))
local guard = [=[
if not game:GetService("RunService"):IsStudio() or game.PlaceId ~= 0 then return end
local storage = game:GetService("ReplicatedStorage")
if storage:GetAttribute("VFMap") ~= "DeadHarbor" then return end
local folder = workspace:WaitForChild("VF_Opponents", 20)
assert(folder,"Missing defender folder")
local function log(text) print("[DEV_ONLY] ROSTER " .. text) end
]=]
local function install(parent, kind, source)
	local script = rb.Instance.new(kind)
	script.Name = "DEV_ONLY_RosterProbe"
	script.Source = guard .. source
	luau.load(script.Source)
	script.Parent = parent
end
install(
	place.ServerScriptService,
	"Script",
	[=[
local players = game:GetService("Players")
local p = players:GetPlayers()[1] or players.PlayerAdded:Wait()
repeat task.wait(0.1) until p:GetAttribute("VFDeployReady") == "DeadHarbor"
task.wait(1.5)
local char = assert(p.Character)
local h = assert(char:FindFirstChildOfClass("Humanoid"))
local root = assert(h.RootPart)
local function active()
	return p.Character == char and h.Health > 0 and p:GetAttribute("VFDeployReady") == "DeadHarbor"
end
for _, test in {{"KIFARU",8,16},{"ECHO",0,-46}} do
	if not active() then log("interrupted") return end
	local name = test[1]
	local bot = assert(folder:FindFirstChild(name))
	root.CFrame = CFrame.new(test[2],h.HipHeight + root.Size.Y/2 + 0.2,test[3])
	root.AssemblyLinearVelocity = Vector3.zero
	task.wait(0.6)
	local startDowns = char:GetAttribute("VFPracticeDowns") or 0
	local startHits = p:GetAttribute("VFHits") or 0
	local shots, lost = 0, 0
	local last = {}
	local function sample()
		local count, own = 0, false
		for _, unit in folder:GetChildren() do
			if unit:IsA("Model") then
				local stamp = unit:GetAttribute("VFFired")
				if stamp and stamp ~= last[unit] then
					count += 1
					if unit == bot then own = true end
				end
				last[unit] = stamp
			end
		end
		return count, own
	end
	sample()
	local hp = h.Health
	local expire = os.clock()+16
	while active() and os.clock()<expire and lost==0 do
		game:GetService("RunService").Heartbeat:Wait()
		local count, own = sample()
		if own then
			shots += 1
			-- Credit only unambiguous health loss in the target's server shot frame.
			if count==1 then lost += math.max(0,hp-h.Health) end
		end
		hp=h.Health
	end
	log(string.format("%s returnShots=%d observedDamage=%.1f",name,shots,lost))
	p:SetAttribute("ProbeTarget",name)
	expire=os.clock()+8
	while active() and not bot:GetAttribute("VFBotDown") and os.clock()<expire do task.wait(0.05) end
	p:SetAttribute("ProbeTarget",nil)
	local health=bot:GetAttribute("VFBotHealth")
	local down=bot:GetAttribute("VFBotDown")
	local credit=(char:GetAttribute("VFPracticeDowns") or 0)-startDowns
	local hits=(p:GetAttribute("VFHits") or 0)-startHits
	log(string.format("%s hits=%d hp=%d down=%s credit=%d",name,hits,health,tostring(down),credit))
	expire=os.clock()+13
	while active() and bot:GetAttribute("VFBotDown") and os.clock()<expire do task.wait(0.1) end
	local revived=down and bot:GetAttribute("VFBotHealth")==100 and bot:GetAttribute("VFBotDown")==false
	local pass=active() and lost>0 and hits>=5 and health==0 and credit==1 and revived
	log(string.format("%s respawn=%s result=%s",name,tostring(revived),if pass then "PASS" else "CHECK"))
end
log("finished")
]=]
)
install(
	place.StarterPlayer.StarterPlayerScripts,
	"LocalScript",
	[=[
local p = game.Players.LocalPlayer
local request = storage:WaitForChild("VF_Request")
log("waiting for manual deployment")
for _,name in {"KIFARU","ECHO"} do
	local expire=os.clock()+300
	repeat task.wait(0.05) until p:GetAttribute("ProbeTarget")==name or os.clock()>expire
	local target=folder:FindFirstChild(name)
	local sent=0
	while p:GetAttribute("ProbeTarget")==name and p:GetAttribute("VFDeployReady")=="DeadHarbor"
		and not p:GetAttribute("VFMenuOpen") and sent<12 and target and not target:GetAttribute("VFBotDown") do
		request:FireServer("Pulse",target.Torso.Position)
		sent+=1
		task.wait(0.28)
	end
	log(string.format("%s requests=%d",name,sent))
end
]=]
)
fs.writeFile(output, rb.serializePlace(place))
print("DEV_ONLY local roster probe", output)
