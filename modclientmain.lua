if not GLOBAL.IsInFrontEnd() then
	return
end

PrefabFiles = {
	"ns_skins",
}

Assets = {
	Asset("ATLAS", "images/names_gold_civi.xml"),
	Asset("ATLAS", "images/names_gold_cn_civi.xml"),
	Asset("ATLAS", "images/names_gold_cn_miotan.xml"),
	Asset("ATLAS", "images/names_gold_dummy.xml"),
	Asset("ATLAS", "images/names_gold_cn_dummy.xml"),
	Asset("ATLAS", "bigportraits/miotan_classic.xml"),
	Asset("ATLAS", "images/hud/dummy_status_health.xml"),
}

modimport("main/glassicapi")
modimport("main/tuning")
modimport("main/strings")
modimport("main/prefabskin")

GA.Assets.RegisterCharacter("miotan", "FEMALE")
GA.Assets.RegisterCharacter("dummy", "FEMALE")
GA.Assets.RegisterCharacter("civi", "DUCK")

modimport("postinit/widgets/templates")
