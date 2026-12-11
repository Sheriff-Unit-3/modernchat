modernchat = {}
local modname = core.get_current_modname()
local modpath = core.get_modpath(modname)
local load = function(file)
	return dofile(modpath .. "/" .. file)
end
