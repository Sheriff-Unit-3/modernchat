std = "luajit"

globals = {
	"modernchat",
}

read_globals = {
	-- Luanti
	"core",
	"minetest",
	"vector",
	"dump",
	"dump2",
	"DIR_DELIM",
	"INIT",
	"AreaStore",
	"ItemStack",
	"PcgRandom",
	"PerlinNoise",
	"PerlinNoiseMap",
	"PseudoRandom",
	"Raycast",
	"SecureRandom",
	"Settings",
	"ValueNoise",
	"ValueNoiseMap",
	"VoxelArea",
	"VoxelManip",
	"bit",
	"jit",
	math = { fields = { "factorial", "hypot", "round", "sign" } },
	string = { fields = { "pack", "packsize", "split", "trim", "unpack" } },
	table = { fields = { "copy", "indexof", "insert_all", "key_value_swap", "shuffle" } },
}
