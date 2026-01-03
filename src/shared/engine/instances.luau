local ReplicatedStorage = game:GetService("ReplicatedStorage")

local constants = require("./constants")
local run_context = require("@shared/run_context")

type Identity = {
	handshake_event: RemoteEvent,
	update_event: UnreliableRemoteEvent,
	command_event: UnreliableRemoteEvent,
	effects_event: UnreliableRemoteEvent,
}

local REMOTES_PARENT: Folder
if run_context.IS_SERVER then
	REMOTES_PARENT = Instance.new("Folder")
	REMOTES_PARENT.Name = constants.REMOTE_FOLDER_NAME
	REMOTES_PARENT.Parent = ReplicatedStorage
else
	REMOTES_PARENT = ReplicatedStorage:WaitForChild(constants.REMOTE_FOLDER_NAME) :: Folder
end

if run_context.IS_SERVER then -- Create the events on the server
	local handshake_remote = Instance.new("RemoteEvent")
	handshake_remote.Name = constants.HANDSHAKE_REMOTE_NAME
	handshake_remote.Parent = REMOTES_PARENT

	local update_remote = Instance.new("UnreliableRemoteEvent")
	update_remote.Name = constants.UPDATE_REMOTE_NAME
	update_remote.Parent = REMOTES_PARENT

	local command_remote = Instance.new("UnreliableRemoteEvent")
	command_remote.Name = constants.COMMAND_REMOTE_NAME
	command_remote.Parent = REMOTES_PARENT

	local effects_remote = Instance.new("UnreliableRemoteEvent")
	effects_remote.Name = constants.EFFECTS_REMOTE_NAME
	effects_remote.Parent = REMOTES_PARENT

	return {
		handshake_event = handshake_remote,
		update_event = update_remote,
		command_event = command_remote,
		effects_event = effects_remote,
	} :: Identity
else -- Wait for them on the client
	return {
		handshake_event = REMOTES_PARENT:WaitForChild(constants.HANDSHAKE_REMOTE_NAME),
		update_event = REMOTES_PARENT:WaitForChild(constants.UPDATE_REMOTE_NAME),
		command_event = REMOTES_PARENT:WaitForChild(constants.COMMAND_REMOTE_NAME),
		effects_event = REMOTES_PARENT:WaitForChild(constants.EFFECTS_REMOTE_NAME),
	} :: Identity
end
