-- Script by CapOsorio and KarmaxKoma


local places = workspace.Places

local Phones = game:GetService("ReplicatedStorage"):WaitForChild("Phones")

local DataStore = game:GetService("DataStoreService")
local CoreDataStore = DataStore:GetDataStore("CoreDataStoreV3")
local BankDataStore = DataStore:GetDataStore("BankDataStoreV3")
local IndexDataStore = DataStore:GetDataStore("IndexDataStoreV3")
local CashLeaderboardDataStore = DataStore:GetOrderedDataStore("CashLeaderboardDataStoreV4")
local RebirthsLeaderboardDataStore = DataStore:GetOrderedDataStore("RebirthsLeaderboardDataStoreV4")
local StealsLeaderboardDataStore = DataStore:GetOrderedDataStore("StealsLeaderboardDataStoreV4")

local PhoneDictionary = require(game:GetService("ReplicatedStorage"):WaitForChild("Modules"):WaitForChild("PhoneDictionary"))

local SellStealTemplate = game:GetService("ReplicatedStorage"):WaitForChild("Templates"):WaitForChild("SellAndStealPhone")
local IndexTable = game:GetService("ReplicatedStorage"):WaitForChild("Events"):WaitForChild("IndexTable")

local LeaderboardPlayerTemplate = game:GetService("ReplicatedStorage"):WaitForChild("Templates"):WaitForChild("LeaderboardPlayer")

local RebirthDictionary = require(game:GetService("ReplicatedStorage"):WaitForChild("Modules"):WaitForChild("RebirthDictionary"))
local NumberFormat = require(game:GetService("ReplicatedStorage"):WaitForChild("Modules"):WaitForChild("NumberFormat"))

local SendNotification = game:GetService("ReplicatedStorage"):WaitForChild("Events"):WaitForChild("SendNotification")
local RebirthEvent = game:GetService("ReplicatedStorage"):WaitForChild("Events"):WaitForChild("Rebirth")

local SellAndSteal = game:GetService("ServerStorage"):WaitForChild("Events"):WaitForChild("SellAndSteal")

local function PlayersFriendJoined(player)
	local friendBoost = player:WaitForChild("Friend Boost")
	for _, otherPlayer in pairs(game:GetService("Players"):GetPlayers()) do
		if otherPlayer:IsFriendsWith(player.UserId) then
			friendBoost.Value += 0.1 -- 10% boost for each friend to the player joined the game
			otherPlayer:WaitForChild("Friend Boost").Value += 0.1 -- 10% boost for each player who is friend of joined player
		end
	end
end

local function PlayersFriendLeft(player)
	for _, otherPlayer in pairs(game:GetService("Players"):GetPlayers()) do
		if player:IsFriendsWith(otherPlayer.UserId) then
			otherPlayer:WaitForChild("Friend Boost").Value -= 0.1 -- subtract 10% for left player from each friend of this player
		end
	end
end

local function DeleteAllPhonesFromBase(place)
	for _, phone in pairs(place.PhoneHolders:GetChildren()) do
		if phone:FindFirstChild("Handle") then
			local handle = phone:FindFirstChild("Handle")
			local phoneInHandle = handle:FindFirstChildOfClass("Model")
			local bank = handle:WaitForChild("Bank")
			if phoneInHandle then
				bank.Value = 0
				phoneInHandle:Destroy()
			end
		end
	end
end

local function ClearCollectParts(place)
	
	local phoneHolders = place:WaitForChild("PhoneHolders")
	for _, holder in pairs(phoneHolders:GetChildren()) do
		if holder:IsA("Model") then
			local handle = holder:WaitForChild("Handle")
			if handle then
				if handle:FindFirstChild("Bank") then
					handle.Bank.Value = 0
				else
					return
				end
			end
		end
	end
	
end

local function FindPlace(player)
	for i, place in pairs(places:GetChildren()) do
		if place:IsA("Model") then
			local owner = place:FindFirstChild("Owner")
			if owner and owner.Value == player then
				return place
			end
		end
	end
end

local function getBaseOwnerFromPrompt(prompt)
	local phone = prompt.Parent.Parent              
	local baseModel = phone.Parent.Parent.Parent.Parent

	if baseModel then
		local ownerValue = baseModel:FindFirstChild("Owner")
		if ownerValue and ownerValue.Value then
			return ownerValue.Value
		end
	end
	return nil
end

local function DetectPhoneInBase(player, phoneName)
	local base = FindPlace(player)
	
	if not phoneName then
		return true
	end

	if base then
		for _, phone in pairs(base:GetDescendants()) do
			if phone:IsA("Model") and phone.Name == phoneName then
				return true
			end
		end

		return false
	end

end

local function FindPhoneSlot(phone, player)
	for i, slot in pairs(player.PhoneSlots:GetChildren()) do
		if slot:IsA("ObjectValue") then
			if slot.Value == phone then
				return slot
			end
		end
	end
	
	return nil
end


local function Rebirth(player)
	print("ok")
	local rebirths = player.leaderstats.Rebirth.Value
	local money = player.leaderstats.Cash.Value
	local goal = RebirthDictionary:GetGoalForRebirth(rebirths + 1)
	local place = FindPlace(player)

	if money >= goal.Cash then
		local phone1 = goal.phone1
		local phone2 = goal.phone2
		
		
		local detectedPhone1 = DetectPhoneInBase(player, phone1)
		local detectedPhone2 = DetectPhoneInBase(player, phone2)
		
		print(detectedPhone1)
		print(detectedPhone2)
		
		if detectedPhone1 and detectedPhone2 then
			player.leaderstats.Rebirth.Value += 1
			
			
			
			
			local rewards = RebirthDictionary:GetRewardsForRebirth(player.leaderstats.Rebirth.Value)
			player.leaderstats.Cash.Value = rewards.startMoney
			player.Multiplier.Multiplier.Value = rewards.multiplier
			
			
			if rewards.tool then

				

				local slaps = game:GetService("ServerStorage"):WaitForChild("Slaps")

				local slapTool = slaps:FindFirstChild(rewards.tool)
				local slapClone = slapTool:Clone()
				slapClone.Parent = player.Character


			end
			
			DeleteAllPhonesFromBase(place)
			ClearCollectParts(place)
			
			local message = "The rebirth was made with success!"
			local messageType = "Information"
			local duration = 5

			SendNotification:FireClient(player, message, messageType, duration)
			
			
			
		else
			local message = "You do not have the required devices to rebirth!"
			local messageType = "Error"
			local duration = 3

			SendNotification:FireClient(player, message, messageType, duration)
		end
		
		
		
	else
		local message = "You do not have enough cash to rebirth!"
		local messageType = "Error"
		local duration = 3
		
		SendNotification:FireClient(player, message, messageType, duration)
	end
end






local function UpdateCashLeaderboard()
	local success, pages = pcall(function()
		return CashLeaderboardDataStore:GetSortedAsync(false, 5)
	end)

	if not success then
		warn("Error fetching leaderboard:", pages)
		return
	end

	local data = pages:GetCurrentPage()
	
	local list = workspace.Leaderboards.CashLeaderboard.Screen.SurfaceGui.List
	for _, frame in pairs(list:GetChildren()) do
		if frame:IsA("Frame") then
			frame:Destroy()
		end
	end
	
	for rank, entry in ipairs(data) do
		
		local userId = tonumber(entry.key)
		
		
		
		local LeaderboardPlayer = LeaderboardPlayerTemplate:Clone()
		LeaderboardPlayer.Parent = list
		LeaderboardPlayer:WaitForChild("Rank").Text = tostring(rank)
		LeaderboardPlayer:WaitForChild("Value").Text = NumberFormat:Transform(entry.value)
		LeaderboardPlayer:WaitForChild("Username").Text = game:GetService("Players"):GetNameFromUserIdAsync(entry.key)
	end
end

local function UpdateRebirthsLeaderboard()
	local success, pages = pcall(function()
		return RebirthsLeaderboardDataStore:GetSortedAsync(false, 5)
	end)

	if not success then
		warn("Error fetching leaderboard:", pages)
		return
	end

	local data = pages:GetCurrentPage()
	
	local list = workspace.Leaderboards.RebirthsLeaderboard.Screen.SurfaceGui.List
	for _, frame in pairs(list:GetChildren()) do
		if frame:IsA("Frame") then
			frame:Destroy()
		end
	end
	
	for rank, entry in ipairs(data) do

		local userId = tonumber(entry.key)
		

		local LeaderboardPlayer = LeaderboardPlayerTemplate:Clone()
		LeaderboardPlayer.Parent = list
		LeaderboardPlayer:WaitForChild("Rank").Text = tostring(rank)
		LeaderboardPlayer:WaitForChild("Value").Text = NumberFormat:Transform(entry.value)
		LeaderboardPlayer:WaitForChild("Username").Text = game:GetService("Players"):GetNameFromUserIdAsync(entry.key)
	end
end

local function UpdateStealsLeaderboard()
	local success, pages = pcall(function()
		return StealsLeaderboardDataStore:GetSortedAsync(false, 5)
	end)

	if not success then
		warn("Error fetching leaderboard:", pages)
		return
	end

	local data = pages:GetCurrentPage()
	
	local list = workspace.Leaderboards.StealsLeaderboard.Screen.SurfaceGui.List
	
	for _, frame in pairs(list:GetChildren()) do
		if frame:IsA("Frame") then
			frame:Destroy()
		end
	end
	
	
	for rank, entry in ipairs(data) do

		local userId = tonumber(entry.key)
		
		

		local LeaderboardPlayer = LeaderboardPlayerTemplate:Clone()
		LeaderboardPlayer.Parent = list
		LeaderboardPlayer:WaitForChild("Rank").Text = tostring(rank)
		LeaderboardPlayer:WaitForChild("Value").Text = NumberFormat:Transform(entry.value)
		LeaderboardPlayer:WaitForChild("Username").Text = game:GetService("Players"):GetNameFromUserIdAsync(entry.key)
	end
end

--UpdateLeaderboard()



local function SaveData(player)
	local success, error = pcall(function()

		local data = {}
		local bankdata = {}
		local indexdata = {}

		-- SAVE BANK DATA
		
		for i = 1, 12 do
			local slot = player.PhoneSlots:FindFirstChild(tostring(i))
			if slot and slot.Value then
				data[tostring(i)] = slot.Value.Name
			else
				data[tostring(i)] = ""
			end

			local place = FindPlace(player)
			local holder = place.PhoneHolders:FindFirstChild(tostring(i))
			local handle = holder.Handle
			local bank = handle.Bank
			bankdata[i] = bank.Value
		end
		
		local phones = game:GetService("ReplicatedStorage"):WaitForChild("Phones")
		
		-- SAVE PHONE INDEX
		for i, phone in pairs(phones:GetChildren()) do
			if phone:IsA("Model") then
				local phoneState = player:WaitForChild("PhoneIndex"):FindFirstChild(phone.Name)
				
				if phoneState then
					indexdata[phone.Name] = phoneState.Value
				end
			end
		end

		-- SAVE IMPORTANT INTEGERS
		data["Cash"] = player.leaderstats.Cash.Value
		data["Rebirth"] = player.leaderstats.Rebirth.Value
		data["Steals"] = player.leaderstats.Steals.Value
		data["Multiplier"] = player.Multiplier.Multiplier.Value 
		data["LastPlay"] = os.time()
		
		CoreDataStore:SetAsync("Player_" .. player.UserId, data)
		BankDataStore:SetAsync("Player_".. player.UserId, bankdata)
		IndexDataStore:SetAsync("Player_"..player.UserId, indexdata)
		
		-- SAVE CASH TO WORLD LEADERBOARD
		local successLeaderboard1, errLeaderboard1 = pcall(function()
			CashLeaderboardDataStore:SetAsync(player.UserId, player.leaderstats.Cash.Value)
		end)
		if not successLeaderboard1 then
			warn("Failed to save leaderboard cash for " .. player.Name .. ": " .. errLeaderboard1)
		end
		
		-- SAVE REBIRTHS TO WORLD LEADERBOARD
		local successLeaderboard2, errLeaderboard2 = pcall(function()
			RebirthsLeaderboardDataStore:SetAsync(player.UserId, player.leaderstats.Rebirth.Value)
		end)
		if not successLeaderboard2 then
			warn("Failed to save leaderboard cash for " .. player.Name .. ": " .. errLeaderboard2)
		end
		
		-- SAVE STEALS TO WORLD LEADERBOARD
		local successLeaderboard3, errLeaderboard3 = pcall(function()
			StealsLeaderboardDataStore:SetAsync(player.UserId, player.leaderstats.Steals.Value)
		end)
		if not successLeaderboard3 then
			warn("Failed to save leaderboard cash for " .. player.Name .. ": " .. errLeaderboard3)
		end
		
	end)

	if not success then
		warn("Failed to save data for " .. player.Name .. ": " .. error)
	end
end

local function LoadData(player)
	
	

	local leaderstats = Instance.new("Folder", player)
	leaderstats.Name = "leaderstats"
	
	local multiplier = Instance.new("Folder", player)
	multiplier.Name = "Multiplier"
	
	local Cash = Instance.new("IntValue", leaderstats)
	Cash.Name = "Cash"
	Cash.Value = 100 

	local Rebirth = Instance.new("IntValue", leaderstats)
	Rebirth.Name = "Rebirth"

	local Steals = Instance.new("IntValue", leaderstats)
	Steals.Name = "Steals"

	local PhoneSlots = Instance.new("Folder", player)
	PhoneSlots.Name = "PhoneSlots"
	
	local Multiplier = Instance.new("NumberValue", multiplier)
	Multiplier.Name = "Multiplier"
	Multiplier.Value = 1 -- default
	
	for i = 1, 12 do
		local slot = Instance.new("ObjectValue", PhoneSlots)
		slot.Name = tostring(i)
	end
	
	local PhoneIndex = Instance.new("Folder", player)
	PhoneIndex.Name = "PhoneIndex"
	
	
	

	

	local data
	local bankdata
	local indexdata
	
	local success, err = pcall(function()
		data = CoreDataStore:GetAsync("Player_" .. player.UserId)
		bankdata = BankDataStore:GetAsync("Player_"..player.UserId)
		indexdata = IndexDataStore:GetAsync("Player_"..player.UserId)
	end)

	local place = FindPlace(player)

	if success and data and bankdata and indexdata then
		for i = 1, 12 do

			local slot = PhoneSlots:FindFirstChild(tostring(i))

			local holder = place.PhoneHolders:FindFirstChild(slot.Name)
			local handle = holder.Handle
			local bank = handle:WaitForChild("Bank")

			local bankAmount = bankdata[i] -- using numbers will use less space than string names
			




			local phone = game:GetService("ReplicatedStorage").Phones:FindFirstChild(data[tostring(i)])

			if phone and data["LastPlay"] then
				local howLongYouHaventPlayed = os.time() - data["LastPlay"]



				local phoneClone = phone:Clone()


				local guiTemplate = game:GetService("ReplicatedStorage").Templates.PhoneInfo:Clone()
				local phoneFromList, rarity = PhoneDictionary.findPhoneByName(phone.Name)

				if bankAmount then
					bank.Value = bankAmount + (howLongYouHaventPlayed * 0.5 * phoneFromList.Profit)
				else
					bank.Value = 0
				end


				phoneClone:SetPrimaryPartCFrame(handle.CFrame)
				phoneClone.PrimaryPart.Anchored = true

				phoneClone.Parent = handle
				slot.Value = phoneClone 

				guiTemplate.Parent = phoneClone.PrimaryPart
				guiTemplate.PhoneName.Text = phoneClone.Name
				guiTemplate.Cost.Text = NumberFormat:Transform(phoneFromList.Cost).."$"
				guiTemplate.Profit.Text = NumberFormat:Transform(phoneFromList.Profit, true).."$/sec"

				local textBrickColor = PhoneDictionary.getColorFromRarity(rarity)
				guiTemplate.PhoneName.TextColor = textBrickColor
				
				
				local slot = FindPhoneSlot(phoneClone, player)
				
				SellAndSteal:Fire(phoneClone.PrimaryPart, handle, slot)

			end
		end


		player.leaderstats.Cash.Value = data["Cash"]
		player.leaderstats.Rebirth.Value = data["Rebirth"]
		player.leaderstats.Steals.Value = data["Steals"]
		player.Multiplier.Multiplier.Value = data["Multiplier"]
		
		for _, phone in pairs(Phones:GetChildren()) do
			if phone:IsA("Model") then
				local locked = Instance.new("BoolValue", PhoneIndex)
				locked.Name = phone.Name
				locked.Value = indexdata[phone.Name]
				
				--if not indexdata[phone.Name] then
					--locked.Value = true
				--end
			end
		end
		
		local rewards = RebirthDictionary:GetRewardsForRebirth(player.leaderstats.Rebirth.Value)
		local protectionTime = Instance.new("IntValue", place)
		protectionTime.Name = "ProtectionTime"
		
		if rewards.protectionSeconds then
			protectionTime.Value = rewards.protectionSeconds
		else
			protectionTime.Value = 60
		end
		--return place
	else

		player.leaderstats.Cash.Value = 100
		player.leaderstats.Rebirth.Value = 0
		player.leaderstats.Steals.Value = 0
		player.Multiplier.Multiplier.Value = 1
		-- Set locked to false as default
		for _, phone in pairs(Phones:GetChildren()) do
			if phone:IsA("Model") then
				local locked = Instance.new("BoolValue", PhoneIndex)
				locked.Name = phone.Name
				locked.Value = true
			end
		end
		
		
		error("Failed to load data for "..player.Name)
	end
end


game.Players.PlayerAdded:Connect(function(player)
	
	local friendBoost = Instance.new("NumberValue", player)
	friendBoost.Name = "Friend Boost"
	friendBoost.Value = 0
	
	PlayersFriendJoined(player)
	
	for i, place in pairs(places:GetChildren()) do

		if place:IsA("Model") then

			local owner = place:WaitForChild("Owner")
			local unoccupiedPart = place:FindFirstChild("Unoccupied"..place.Name)


			if owner and owner.Value == nil then

				owner.Value = player
				local placeLabel = place:FindFirstChild("UsernameLabel")
				placeLabel.SurfaceGui.TextLabel.Text = player.Name

				player.CharacterAdded:Connect(function(char)
					local spawnPart = place:WaitForChild("SpawnPart")
					char:MoveTo(spawnPart.Position)
					unoccupiedPart.Parent = game:GetService("ServerStorage").UnoccupiedParts

					for _, part in pairs(char:GetChildren()) do
						if part:IsA("BasePart") then
							part.CollisionGroup = "Players"
						end
					end
					
					-- LOAD TOOLS
					
					for i = 1, player.leaderstats.Rebirth.Value do
						local rewards = RebirthDictionary:GetRewardsForRebirth(i)
						if rewards then
							local rewardTool = rewards.tool
							if rewardTool then

								task.spawn(function()
									local tool = game:GetService("ServerStorage"):WaitForChild("Slaps"):FindFirstChild(rewardTool)
									tool:WaitForChild("SERVER")
									tool:WaitForChild("CLIENT")
									if tool then
										print("Script got here")

										local toolClone = tool:Clone()
										toolClone.Parent = player.Backpack --- SOMETIMES THIS DOESNT EXECUTE

										print(toolClone)
									end
								end)

							end
						end
					end
				end)

				break
			end
		end
	end
	
	
	
	LoadData(player)
end)

game.Players.PlayerRemoving:Connect(function(player)
	
	
	
	SaveData(player)
	
	for i, place in pairs(places:GetChildren()) do

		if place:IsA("Model") then

			local owner = place:WaitForChild("Owner")



			if owner and owner.Value == player then


				local unoccupiedPart = game:GetService("ServerStorage").UnoccupiedParts:FindFirstChild("Unoccupied"..place.Name)

				unoccupiedPart.Parent = place
				
				owner.Value = nil
				
				local placeLabel = place:FindFirstChild("UsernameLabel")
				placeLabel.SurfaceGui.TextLabel.Text = "Vacant"
				
				local collectParts = place:FindFirstChild("Phone")
				
				DeleteAllPhonesFromBase(place)
				ClearCollectParts(place)
			end
			
			
		end
	end
	
	PlayersFriendLeft(player)
end)

local lastTime = os.time()
local db = false

UpdateCashLeaderboard()
UpdateRebirthsLeaderboard()
UpdateStealsLeaderboard()

local connection

connection = game:GetService("RunService").Heartbeat:Connect(function()

	local currentTime = os.time()

	if currentTime ~= lastTime then
		if currentTime % 60 == 0 and db == false then
			db = true
			UpdateCashLeaderboard()
			UpdateRebirthsLeaderboard()
			UpdateStealsLeaderboard()
			
			for _, player in pairs(game:GetService("Players"):GetPlayers()) do
				SaveData(player)
			end
			
			task.wait(2)
			
			db = false
		end
		
	end

	lastTime = currentTime
end)

RebirthEvent.OnServerEvent:Connect(function(player)
	print("event")
	Rebirth(player)
end)