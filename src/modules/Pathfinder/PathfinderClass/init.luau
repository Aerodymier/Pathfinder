--!strict

local PathfindingService = game:GetService("PathfindingService")

local Types = require(script.Parent.Types)
local PathfinderMethods = require(script.PathfinderMethods)
local PathfinderHelper = require(script.PathfinderMethods.PathfinderHelper)

local Pathfinder = {}
Pathfinder.__index = setmetatable(Pathfinder, PathfinderMethods)

export type PathfinderInstance = typeof(setmetatable(
	{} :: Types.Pathfinder
, Pathfinder))

--[[
	Create a new Pathfinder instance.
]]
function Pathfinder.new(char: Model, config: Types.PathfinderConfiguration): PathfinderInstance
	assert(char, "A character is required for Pathfinder.")

	if config.MovingTarget then
		assert(typeof(config.Target) ~= "Vector3", "A BasePart or a Model needs to be provided if MovingTarget is enabled.")
	end

	if config.AbilitiesTable then
		for i, _ in config.AbilitiesTable do
			assert(typeof(i) == "number", "AbilitiesTable keys must be numeric.")
		end
	end

	if config.DebugLevel then
		assert(config.DebugLevel > 0 and config.DebugLevel <= 3, "DebugLevel must be in between 1 and 3.")
	end

	local _, charBoundingBox = char:GetBoundingBox()

	local s = {} :: Types.Pathfinder
	s._character = char
	s._running = false
	s._destroyed = false
	s._target = config.Target
	s._pathfinderAbilities = config.AbilitiesTable :: Types.PathfinderAbilities
	s._movingTargetTrackingRange = config.MovingTargetTrackingRange or 100
	s._movingTargetRetargetingRange = config.MovingTargetRetargetingRange or
		math.max(charBoundingBox.X, charBoundingBox.Y, charBoundingBox.Z)
	s._activateAbilitiesInSequence = config.ActivateAbilitiesInSequence or false
	s._movingTarget = config.MovingTarget or false
	s._debugMode = config.DebugMode or false
	s._debugWaypoint = config.DebugWaypoint or false
	s._randomMove = config.RandomMove or false
	s._debugLevel = config.DebugLevel or 1
	s._moveFunction = config.MoveFunction
	s._jumpFunction = config.JumpFunction
	s._randomMoveFunction = config.RandomMoveFunction
	s._noPathAction = config.NoPathAction
	s._characterState = "Idle"
	s._abilityLastActivated = -1
	s._currentAbilityIndex = 0
	s._pathCount = 0
	s._startTime = 0
	s._connections = {}
	s._memory = {}
	s._abilityCooldowns = {}

	s._pathCompletedEvent = Instance.new("BindableEvent")
	s._pathBlockedEvent = Instance.new("BindableEvent")
	s._waypointReachedEvent = Instance.new("BindableEvent")
	s._idleEvent = Instance.new("BindableEvent")
	s._moveEvent = Instance.new("BindableEvent")

	s.OnPathCompleted = s._pathCompletedEvent.Event
	s.OnPathBlocked = s._pathBlockedEvent.Event
	s.OnWaypointReached = s._waypointReachedEvent.Event
	s.OnIdle = s._idleEvent.Event
	s.OnMove = s._moveEvent.Event

	s._path = PathfindingService:CreatePath(config.AgentParameters or 	
		{
			AgentRadius = 2, 
			AgentHeight = 5,
			AgentCanJump = true,
			AgentCanClimb =  true,
			PathSettings = 
				{
					SupportPartialPath = true
				}
		}
	)

	local rp = RaycastParams.new()
	rp.FilterDescendantsInstances = {char}
	rp.FilterType = Enum.RaycastFilterType.Exclude

	s._rp = rp

	setmetatable(s, Pathfinder)

	return s
end

--[[
	Change the target. Use this when you want to change the active target.
]]
function Pathfinder:ChangeTarget(newTarget: Vector3 | BasePart | Model | Attachment)
	self._target = newTarget

	if self._movingTarget then
		self._pathDone = true
	end
end

--[[
	Run Pathfinder. Will continue to run unless stopped if movingTarget is true.
]]
function Pathfinder:Run()
	assert(not self._destroyed, "A destroyed Pathfinder instance cannot be run.")

	self:_DebugPrint(1, "Pathfinding started.")
	self._running = true
	self._startTime = os.clock()
	self._pathCount = 0
	self:_InitPathfinding()
	
	local function checkAbilities(dist: number)
		if self._pathfinderAbilities and #self._pathfinderAbilities > 0 then
			if self._activateAbilitiesInSequence then
				local currentIndex = self._currentAbilityIndex :: number -- luau typing issue
				local newInd = currentIndex % #self._pathfinderAbilities + 1

				if self:_CheckAndRunAbility(dist, newInd) then
					self._currentAbilityIndex = newInd
				end
			else
				local randomTable = {}
				local total = 1
				local rollN
				local abilityToActivate

				for n, v in ipairs(self._pathfinderAbilities) do
					if self:_CheckIfAbilityCanBeActivated(dist, n) then
						table.insert(randomTable, {
							Weight = v.Weight or 1,
							n = n
						}) -- set up a table for roll

						total += v.Weight
					end
				end

				if #randomTable == 0 then return end -- no abilities to activate

				rollN = math.random(total, total*4)
				abilityToActivate = PathfinderHelper:Roll(rollN, randomTable)
				
				self:_CheckAndRunAbility(dist, abilityToActivate)
			end
		end
	end

	if self._movingTarget then
		task.spawn(function()
			while self._running do
				if self._debugMode then
					if os.clock() - self._startTime > 3 then
						self._startTime = os.clock()
						self:_DebugPrint(1, "Paths per second: " .. self._pathCount :: number/3)
						self._pathCount = 0
					end
				end

				if self._target.Parent then
					local charPos = self:_GetCharacterPosition() :: Vector3
					local targetPos = self:_GetTargetPosition() :: Vector3
					
					local dist = (charPos - targetPos).Magnitude
					
					checkAbilities(dist)
					
					if dist <= self._movingTargetTrackingRange
						and dist > self._movingTargetRetargetingRange then
						self:_PathOperations(self._target)
					else
						self:_DebugPrint(1, "Moving target not in range or distance is lower than "
							.. "retargeting range: " .. tostring(dist) ..
							" - " .. tostring(self._movingTargetTrackingRange)
						)

						if self._abilityLastActivated < os.clock() and self._randomMove then 
							self:_RandomMove()
						else
							self:_SetCharacterState("Idle")
						end
					end
				elseif self._abilityLastActivated < os.clock() and self._randomMove then
					self:_RandomMove()
				else
					self:_SetCharacterState("Idle")
				end

				task.wait()
			end
		end)
	else
		local pos = self:_GetTargetPosition()

		self:_DebugPrint(1, "Moving to " .. tostring(pos))

		self:_PathOperations(pos)
		
		task.spawn(function()
			while not self._pathDone do
				local charPos = self:_GetCharacterPosition() :: Vector3
				local targetPos = self:_GetTargetPosition() :: any 
				-- for some reasons, Luau thinks that this Vector3 return has a parent
	
				local dist = (charPos - targetPos).Magnitude
				
				checkAbilities(dist)
				task.wait()
			end
		end)
		
		self._running = false
	end
end

--[[
	Stops the Pathfinder instance.
]]
function Pathfinder:Stop()
	self._running = false
	self._pathDone = true
	self:_SetCharacterState("Idle")
end

--[[
	Get the current character state ("Move" or "Idle").
]]
function Pathfinder:GetState(): Types.CharacterState
	return self._characterState
end

--[[
	Destroy the Pathfinder instance. Can be called while it is running.
]]
function Pathfinder:Destroy()
	self._destroyed = true

	if self._running then
		self:Stop()
	end

	self._pathDone = true -- _running is already false while moving to a still target

	for _, c: RBXScriptConnection in self._connections do
		c:Disconnect()
	end

	self._waypointReachedEvent:Destroy()
	self._pathCompletedEvent:Destroy()
	self._pathBlockedEvent:Destroy()
	self._idleEvent:Destroy()
	self._moveEvent:Destroy()

	-- The metatable is kept, running threads still call methods until they exit
end

return Pathfinder