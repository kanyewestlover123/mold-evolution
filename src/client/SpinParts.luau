--!strict
-- SpinParts: Glow_/Glass_ meshes that spin around their model's vertical axis
-- (SpinController). Speeds are radians per second; negative spins the other way.
-- Each listed mesh must hold ONLY the spinning piece: give it a Glow colour no
-- other piece of the model uses (see assets/hub/_build/hub_teleport.py).

local spins: { [string]: { [string]: number } } = {
	hub_teleport_station = {
		Glow_2EE6FF = 0.7, -- lower warp ring
		Glow_3D6BFF = -1.1, -- middle warp ring
		Glow_C04DFF = 1.6, -- upper warp ring
		Glow_E8FDFF = 2.4, -- light spiral in the beam
	},
	-- World 2's station uses the same Glow colours (assets/hub/_build/hub2.py).
	hub2_teleport_station = {
		Glow_2EE6FF = 0.7,
		Glow_3D6BFF = -1.1,
		Glow_C04DFF = 1.6,
		Glow_E8FDFF = 2.4,
	},
}

-- Rising particle columns: model -> where the column sits (studs above the model's
-- bottom centre), its height, radius and colour.
local columns: { [string]: { bottom: number, height: number, radius: number, color: Color3, accent: Color3 } } =
	{
		hub_teleport_station = {
			bottom = 1.6,
			height = 10,
			radius = 1.1,
			color = Color3.fromHex("8FF3FF"),
			accent = Color3.fromHex("FF4DD2"),
		},
		hub2_teleport_station = {
			bottom = 1.6,
			height = 10,
			radius = 1.1,
			color = Color3.fromHex("8FF3FF"),
			accent = Color3.fromHex("FF4DD2"),
		},
	}

return { spins = spins, columns = columns }
