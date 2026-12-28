local ok, api = GLOBAL.pcall(require, "glassicapi")
if not ok then
	GLOBAL.error("Night Stories requires Glassic API 4.99 or newer. Update and enable it before entering a world.\n" .. api)
end

GA = api.ForMod(env)
