# Pathfinder
Pathfinder is a pathfinding NPC character control module, aimed to be easy to use and flexible for different use cases.

## What does Pathfinder do?
- Pathfinder uses PathfindingService for waypoints and waypoint actions, which means it supports every PathfindingService features Roblox offers.
- Pathfinder uses custom logic (instead of MoveToFinished) to control the delays the character needs to follow the target, which can be a still or a moving target.
- Pathfinder offers defaults which will be useful for most of the use cases, however, is designed to be configurable.
- Pathfinder offers user-made actions for NPC characters (example, NPC can jump to the target player if the distance is less than an amount).

## What does Pathfinder NOT do?
- Pathfinder is not a replacement to PathfindingService. It actively uses PathfindingService to create the waypoints.
- Pathfinder is not made for non-Humanoid or non-character (such as cars) entities. They might or might not work.
- Pathfinder will not work as fast as non-pathfinding character control methods, such as the plain MoveTo.
- Pathfinder will not add new waypoints, although it can skip some waypoints to move without stopping, which means your paths will be as good as your navigation mesh in most cases.

## Installation

### Using wally
You can install this module using wally by adding this to your [dependencies],

```
Pathfinder = "aerodymier/pathfinder@^0.2.3"
```

and then run ``wally install`` in your current directory.

### Using Roblox Studio
You can get the module asset from [here](https://create.roblox.com/store/asset/125173551498545/Pathfinder) or download it as a .rbxm file manually from [here](https://github.com/Aerodymier/Pathfinder/releases/latest/download/module.rbxm).

## Usage
You can find better examples in the example place which you can download from Releases or [here](https://github.com/Aerodymier/Pathfinder/releases/latest/download/ExamplePlace.rbxl).

Create a new ``Pathfinder`` instance:

```luau
local p = Pathfinder.new(char, {
    Target = t,
    MovingTarget = false,
    MovingTargetTrackingRange = 100,
    DebugMode = true,
    RandomMove = false,
    DebugWaypoint = true,

    AgentParameters = {
        AgentRadius = 2, 
        AgentHeight = 5,
        AgentCanJump = true, 
        AgentCanClimb =  true,
        PathSettings = 
            {
                SupportPartialPath = true
            },
        Costs = {
            PathfindAvoid = 9999,
            Truss = 1
        }
    },
}) :: any
```
(all options are explained below)

And just use ``p:Run()`` to run Pathfinder.

If you want to use abilities, you will also need to define ``PathfinderAbilities``:

```luau
local PathfinderAbilities = {
    {
        ActivationRange = 30,
        ActiveTime = 3,
        CooldownTime = 10,
        CustomConditions = function(t)
            return true
        end, -- optional
        Callback = function(t)
            -- t.Character, t.Target and t.Distance are available
        end,
    }
} :: PathfinderAbilities
```

Report any issues to the [issues](https://github.com/Aerodymier/Pathfinder/issues) tab.

## API

``Pathfinder.new(char: Model, config: Types.PathfinderConfiguration)``
char: The character which you want to use with Pathfinder, not the target.
Config has the following options as keys of a table:

``["Target"]: Vector3 | BasePart | Model`` : The target you want the NPC to pathfind to. Cannot be a Vector3 if ``MovingTarget`` is ``true``.

``["MovingTargetTrackingRange"]: number?`` : Optional, defaults to 100. Only used when ``MovingTarget`` is ``true``and represents the tracking range. If target is outside of the tracking range, NPC will random move if enabled.

``["MovingTargetRetargetingRange"]: number?`` : Optional, defaults to a max of X, Y, Z of target character's bounding box. Only used when ``MovingTarget`` is ``true``and represents the minimum distance value which NPC will start to move to the target. Setting it too low might cause the character to create short paths and continuously run against the target.

``["DebugMode"]: boolean?`` : Optional, defaults to ``false``, enables or disables the debug prints. Might lag Studio if used with too many NPCs.

``["DebugWaypoint"]: boolean?`` :  Optional, defaults to ``false``, enables or disables the debug waypoints. If you are having path issues, this will be helpful to point out the issue.

``["DebugLevel"]: number?`` : Optional, defaults to ``1``, basically the verbosity level of debug prints. Possible values are ``1``, ``2`` and ``3``.

``["MovingTarget"]: boolean?`` : Optional, defaults to ``false``, enables or disables moving target support. Prefer disabling it if the target will not move.

``["RandomMove"]: boolean?`` : Optional, defaults to ``false``, enables or disables random moving when there is no path or moving target is outside of the tracking range.

``["MoveFunction"]: ((Vector3) -> ())?`` : Optional, defaults to ``Humanoid:MoveTo()``.

``["JumpFunction"]: ((Vector3) -> (boolean))?`` : Optional, defaults to ``Humanoid.Jump = true``. Passes the position which the character needs to jump to and expects a boolean return which represents if character will need to move to the target or not.
Example, if you just want to play an animation, return true, if the character will leap to the target, return false.

``["RandomMoveFunction"]: (() -> (Vector3))?`` : Optional, defaults to

```luau
    pos = Vector3.new(
        RootPart.Position.X + math.random(0, 6), 
        RootPart.Position.Y + math.random(0, 2), 
        RootPart.Position.Z + math.random(0, 6)
    )
```

and expects a Vector3 return which the character will move to.

``["AgentParameters"]: {[string]: any}?`` : Same with [agentParameters](https://create.roblox.com/docs/reference/engine/classes/PathfindingService#CreatePath), defaults to the following:

```luau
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
```

- ``["AbilitiesTable"]: PathfinderAbilities?`` : Optional, defaults to ``nil``. Follows this structure, all time based values are in seconds and all abilities have a string or number key:

- ``["ActivationRange"]: number`` : When the distance is less than ActivationRange, the ability will activate.

- ``["ActiveTime"]: number`` : The time which the ability will be active for. No other abilities will be ran meanwhile.

- ``["CooldownTime"]: number`` : Ability cooldown time

- ``["CustomConditions"]: (({[string]: any}) -> (boolean))?`` : Optional, gets passed the same t as Callback. Custom conditions to check if the ability will activate or not.

- ``["Callback"]: ({[string]: any}) -> ()`` : t.Character, t.Target and t.Distance are available. Ability callback.

- ``["DebugPrint]: (any) -> ()`` : The internal DebugPrint function, you can use this instead of your other prints to filter for your character name in the output.

```luau
{
	[number]: {
		["ActivationRange"]: number,
		["ActiveTime"]: number,
		["CooldownTime"]: number,
		["CustomConditions"]: (({[string]: any}) -> (boolean))?,
		["Callback"]: ({[string]: any}) -> (),
        ["DebugPrint"]: (any) -> (),
	}
}
```

``PathfinderInstance:Run()``: Runs Pathfinder.

``PathfinderInstance:ChangeTarget(Vector3 | BasePart | Model | Attachment))``: Used to change the target and also retarget to the new target. Still targets will not retarget unless ``:Run()`` is called manually.

``PathfinderInstance:Stop()``: Stops a running Pathfinder instance. Pathfinder also stops itself if the character loses its root part, for example when it gets destroyed.

``PathfinderInstance:Destroy()``: Destroys a Pathfinder instance.

``PathfinderInstance:GetState()``: Returns the current character state as a string, namely ``"Move"`` or ``"Idle"``.


## Events
All events get passed the following ``t`` table:

```luau
local t: Types.t = {
    Character = self._character,
    Target = self._target,
    Distance = dist,
    Move = function(p: Vector3)
        self:_InitPathfinding()
        self:_MoveInPath(p)
    end,
    RandomMove = function()	
        self:_RandomMove()
    end,
    DebugPrint = function(...: any)
        self:_DebugPrint(nil, ...)
    end
}
```

``PathfinderInstance.OnPathCompleted`` : Fires when path is completed, either by reaching the last waypoint or one of the waypoints gets timed out.

``PathfinderInstance.OnWaypointReached`` : Fires when the character reaches a waypoint.

``PathfinderInstance.OnPathBlocked`` : Fires when the path gets blocked, just like the ``PathfindingService`` event.

``PathfinderInstance.OnIdle`` : Fires when ``MovingTarget`` is ``true`` and ``RandomMove`` is false, when the ``MovingTarget`` is out of range or the distance is less than retargeting range. Only fires when the character state changes to ``Idle``.

``PathfinderInstance.OnMove`` : Fires when the character state changes from ``Idle`` to ``Move``, so that is when the character starts moving after being idle.