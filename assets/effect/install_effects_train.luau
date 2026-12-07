-- install_effects_train.luau
-- Builds the five pieces of the training "absorb" animation into ReplicatedStorage/Assets,
-- replacing any older copy: effect/fx_train_orb, fx_train_trail, fx_train_ring, fx_train_pop
-- and audio/sfx_train_absorb. Nothing to upload or download: the textures and the sound ship
-- with every Roblox client.
--
-- Studio: paste into View > Command Bar and press Enter. Without Studio:
--   lune run scripts/install_into_place assets/effect/install_effects_train.luau <place in> <place out>
--
-- What the game (src/client/Controllers/AbsorbController.luau) expects, if you replace a piece:
--   fx_train_orb      one Part or MeshPart about 1 stud wide. Code sets its size and colour.
--                     ParticleEmitters directly inside it run while it flies.
--   fx_train_trail    a Trail. Code adds the attachments and the colour.
--   fx_train_ring     an Attachment with ParticleEmitters, each with an EmitCount attribute.
--   fx_train_pop      the same kind of Attachment.
--   sfx_train_absorb  a Sound. Code raises PlaybackSpeed with the tier.

local TEX = "rbxasset://textures/particles/"

local function keys(list)
	local out = {}
	for _, k in ipairs(list) do
		table.insert(out, NumberSequenceKeypoint.new(k[1], k[2]))
	end
	return NumberSequence.new(out)
end

local function make(class, name, props, children)
	local inst = Instance.new(class)
	inst.Name = name
	for key, value in pairs(props) do
		if key == "EmitCount" then
			inst:SetAttribute(key, value)
		else
			inst[key] = value
		end
	end
	for _, child in ipairs(children or {}) do
		child.Parent = inst
	end
	return inst
end

local pieces = {
	effect = {
		make("Part", "fx_train_orb", {
			Shape = Enum.PartType.Ball,
			Size = Vector3.new(1, 1, 1),
			Material = Enum.Material.Neon,
			Anchored = true,
			CanCollide = false,
			CanTouch = false,
			CanQuery = false,
			CastShadow = false,
		}, {
			make("ParticleEmitter", "Glow", {
				Texture = TEX .. "explosion01_implosion_main.dds",
				LockedToPart = true,
				Rate = 18,
				Lifetime = NumberRange.new(0.16),
				Speed = NumberRange.new(0),
				Size = keys({ { 0, 2.6 }, { 1, 2.2 } }),
				Transparency = keys({ { 0, 0.6 }, { 1, 0.85 } }),
				LightEmission = 1,
				LightInfluence = 0,
				ZOffset = -0.2,
			}),
		}),
		make("Trail", "fx_train_trail", {
			Lifetime = 0.2,
			MinLength = 0.05,
			FaceCamera = true,
			LightEmission = 0.8,
			LightInfluence = 0,
			WidthScale = keys({ { 0, 1 }, { 1, 0 } }),
			Transparency = keys({ { 0, 0.15 }, { 1, 1 } }),
		}),
		make("Attachment", "fx_train_ring", {}, {
			make("ParticleEmitter", "Ring", {
				Texture = TEX .. "explosion01_shockwave_main.dds",
				EmitCount = 1,
				Rate = 0,
				Lifetime = NumberRange.new(0.45),
				Speed = NumberRange.new(0.01),
				Orientation = Enum.ParticleOrientation.VelocityPerpendicular,
				Size = keys({ { 0, 6 }, { 0.5, 25 }, { 1, 32 } }),
				Transparency = keys({ { 0, 0 }, { 0.4, 0.2 }, { 1, 1 } }),
				Brightness = 1.6,
				LightEmission = 0.7,
				LightInfluence = 0,
			}),
			make("ParticleEmitter", "Flash", {
				Texture = TEX .. "explosion01_implosion_main.dds",
				EmitCount = 1,
				Rate = 0,
				Lifetime = NumberRange.new(0.18),
				Speed = NumberRange.new(0),
				Size = keys({ { 0, 5 }, { 1, 11 } }),
				Transparency = keys({ { 0, 0.6 }, { 1, 1 } }),
				LightEmission = 1,
				LightInfluence = 0,
				ZOffset = 1,
			}),
		}),
		make("Attachment", "fx_train_pop", {}, {
			make("ParticleEmitter", "Star", {
				Texture = TEX .. "sparkles_main.dds",
				EmitCount = 1,
				Rate = 0,
				Lifetime = NumberRange.new(0.16, 0.22),
				Speed = NumberRange.new(0),
				Rotation = NumberRange.new(0, 90),
				Size = keys({ { 0, 0.6 }, { 0.35, 1.9 }, { 1, 0 } }),
				Brightness = 3,
				LightEmission = 1,
				LightInfluence = 0,
				ZOffset = 1,
			}),
			make("ParticleEmitter", "Sparks", {
				Texture = TEX .. "sparkles_main.dds",
				EmitCount = 4,
				Rate = 0,
				Lifetime = NumberRange.new(0.2, 0.35),
				Speed = NumberRange.new(5, 9),
				SpreadAngle = Vector2.new(180, 180),
				Drag = 5,
				Size = keys({ { 0, 0.5 }, { 1, 0 } }),
				Brightness = 2,
				LightEmission = 1,
				LightInfluence = 0,
				ZOffset = 1,
			}),
		}),
	},
	audio = {
		make("Sound", "sfx_train_absorb", {
			SoundId = "rbxasset://sounds/volume_slider.ogg",
			Volume = 0.18,
		}),
	},
}

local storage = game:GetService("ReplicatedStorage")
local root = storage:FindFirstChild("Assets") or make("Folder", "Assets", { Parent = storage })
for category, list in pairs(pieces) do
	local folder = root:FindFirstChild(category) or make("Folder", category, { Parent = root })
	for _, piece in ipairs(list) do
		local old = folder:FindFirstChild(piece.Name)
		if old then
			old:Destroy()
		end
		piece.Parent = folder
	end
end
print("Installed the training absorb pieces: 4 effects and 1 sound.")
