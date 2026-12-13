local MODROOT = MODROOT
GLOBAL.setfenv(1, GLOBAL)

local SPEECHES = {
	civi = require("speech_civi"),
	miotan = require("speech_miotan"),
	dummy = require("speech_dummy"),
}

local strings = {
	ANNOUNCE_GLASSIC_BROKE = "WEAPON BREAK!",
	ACTIONS = {
		BLINK = {
			FUEL = "Shadowpoof",
		},
		BLINK_MAP = {
			FUEL = "Shadowpoof({uses})",
		},
		CHANGE_TACKLE = {
			BATTERY = "Set Battery",
		},
		COOKPACKAGE = "Pacook",
		FUELPOCKETWATCH = "Hack",
		-- MOONLIGHTSHADOW_CHARGE = "Charge",
		LUNARSHADOWCHARGE = "Charge",
		LUNARSHADOWSTATE = "Switch State",
		TOGGLETOTEM = {
			ON = "Activate",
			OFF = "Deactivate",
		},
	},
	UI = {
		CRAFTING = {
			RECIPEACTION = {
				SOULSPLIT = "Split",
			},
		},
	},
	NAMES = {
		CIVI = "Civi",
		LIGHTAMULET = "Light Amulet",
		DARKAMULET = "Dark Amulet",
		NIGHTPACK = "Night Pack",
		NIGHTPACK_BLIGHTED = "Blighted {backpack}",
		NIGHTPACK_RED = "Red Night Pack",
		NIGHTPACK_BLUE = "Blue Night Pack",
		NIGHTPACK_PURPLE = "Purple Night Pack",
		NIGHTPACK_YELLOW = "Yellow Night Pack",
		NIGHTPACK_ORANGE = "Orange Night Pack",
		NIGHTPACK_GREEN = "Green Night Pack",
		NIGHTPACK_OPAL = "Opal Night Pack",
		-- NIGHTPACK_DARK = "Dark Night Pack",
		-- NIGHTPACK_LIGHT = "Light Night Pack",
		NIGHTPACK_FUEL = "Night Pack",
		DARKCRYSTAL = "Dark Crystal",
		LIGHTCRYSTAL = "Light Crystal",
		DARKGEM = "Dark Gem",
		LIGHTGEM = "Light Gem",
		DARKMAGATAMA = "Dark Magatama",
		LIGHTMAGATAMA = "Light Magatama",

		FRIENDSHIPRING = "Ring of Friendship",
		FRIENDSHIPTOTEM_DARK = "Infused Dark Totem",
		FRIENDSHIPTOTEM_LIGHT = "Infused Light Totem",
		BUFF_FRIENDSHIPTOTEM_DARK = "Infused Dark Totem",
		BUFF_FRIENDSHIPTOTEM_LIGHT = "Infused Light Totem",

		MIOTAN = "Mio",
		FUELPOCKETWATCH = "hacking Backtrek Watch",

		DUMMY = "Dummy",
		DUMMY_SOULSPLIT_1 = "Soul Split Ⅰ",
		DUMMY_SOULSPLIT_2 = "Soul Split Ⅱ",
		LOSE_SANITY = "the loss of sanity",
		BLACKHOLESTAFF = "Blackhole Staff",
		BOOK_HARVEST = "Season of Harvest",
		BOOK_TOGGLEDOWNFALL = "Love of Rain",
		-- NIGHTMARE_SPEAR = "Nightmare Spear",
		SHADOWGLASH_BUILDER = "Power of Nightmare",

		BATTLERUINSHAT = "Battle Crown",

		SPICE_CACTUS = "Cactus Powder",
		SPICE_CACTUS_FOOD = "Cactus {food}",

		SPICE_MOONGLASS = "Lunar Powder",
		SPICE_MOONGLASS_FOOD = "Mystic {food}",

		PORTABLE_WARDROBE_WRAP = "Magic Dress",
		PORTABLE_WARDROBE_ITEM = "Portable Wardrobe",
		SALTLICK_DREADSTONE = "Dreadstone Salt Lick",

		CHESSPIECE_HEADUCK = "Headuck Figure",
		CHESSPIECE_HEADUCK_BUILDER = "Headuck Figure",

		BOOK_WETNESS = "The Wetness",
		SKILLTREE_RESPEC_TOOL = STRINGS.SKILLTREE.RESPEC,
		-- Glassic items

		GLASSICCUTTER = "Glassic Cutter",
		GLASSICCUTTER_MOONGLASS = "Gestalt Cutter",
		GLASSICCUTTER_MOONROCK = "Frost Cutter",
		GLASSICCUTTER_DREAM = "Musou Isshin",
		GLASSICCUTTER_FROST = "Frost Mourning",
		MOONGLASSHAMMER = "Moon Glass Hammer",
		MOONGLASSPICKAXE = "Moon Glass Pickaxe",
		MOONLIGHT_SHADOW = "Moonlight Shadow",
		LUNARSHADOW = "Lunar Shadow",

		-- Lunarplant items
		BAT_LUNARPLANT = "Brightshade Spike Bat",
		-- Voidcloth items
		HORRORCHAIN = "Horror Chain",

		COOKPACKAGEWRAP = "Cooker's Bundling Wrap",
		COOKGIFTWRAP = "Cooker's Gift Wrap",
	},
	RECIPE_DESC = {
		REDGEM = "Change ice into fire.",
		BLUEGEM = "Change fire into ice.",
		NIGHTPACK = "Dark away.",

		FRIENDSHIPRING = "Buff your team.",

		DARKCRYSTAL = "Into Dark!",
		LIGHTCRYSTAL = "Into Light!",
		CIVI_PUREBRILLIANCE = "Transmute Pure Horror and Moon Shards into Pure Brilliance.",
		CIVI_LUNARPLANT_HUSK = "Transmute Dark Tatters and Pure Brilliance into Brightshade Husk.",
		CIVI_HORRORFUEL = "Transmute Pure Brilliance and Nightmare Fuel into Pure Horror.",
		CIVI_VOIDCLOTH = "Transmute Brightshade Husk and Pure Horror into Dark Tatters.",

		BLACKHOLESTAFF = "Absorb everything!",
		BOOK_HARVEST = "Should help you harvest!",
		BOOK_TOGGLEDOWNFALL = "/toggledownfall",
		BOOK_WETNESS = "The mystery of weather.",
		-- NIGHTMARE_SPEAR = "Disappear in a moment.",
		SHADOWGLASH_BUILDER = "Disappear in a moment.",
		DUMMY_SOULSPLIT_1 = "Split off a piece of your life as Nightmare Fuel.",
		DUMMY_SOULSPLIT_2 = "Split off a larger piece of your life as Pure Horror.",

		BATTLERUINSHAT = "Complete with ancient force field!",
		SKILLTREE_RESPEC_TOOL = "Quick way to reset insight.",

		BAT_LUNARPLANT = "Deadly food deals deadly damage.",
		LUNARSHADOW = "A sword with super power of both lunar light and nightmare.",
		HORRORCHAIN = "Spread horror.",

		CHESSPIECE_HEADUCK_BUILDER = "I feel headache, but a duck.",
		COOKPACKAGEWRAP = "Package and cook instantly.",
		COOKGIFTWRAP = "Wrap things up and cook them!",
		PORTABLE_WARDROBE_ITEM = "Convenient for dressing up a lot.",
		PORTABLE_WARDROBE_WRAP = "Convenient for dressing up.",
		SALTLICK_DREADSTONE = "Abandon all hope, ye who lick here.",
		SPICE_CACTUS = "Make sanity great again.",
		SPICE_MOONGLASS = "Grant the power of the moon.",
	},
	SKIN_NAMES = {
		civi_none = "Civi",
		armorskeleton_none = "Emperor's New Clothes",
		skeletonhat_glass = "Crystal Skull",
		nightsword_lotus = "Black Lotus",

		miotan_none = "Mio",
		miotan_classic = "Classic",
		lantern_mio = "Camping Lamp",
		-- yellowamulet_heart = "Glowing Heart",

		dummy_none = "Dummy",
		-- greenamulet_heart = "Green Heart",
		raincoat_peggy = "Peggy's Raincoat",

		wx78_potato = "Crop",

		dragonflychest_gingerbread = STRINGS.SKIN_NAMES.treasurechest_gingerbread,
		meatrack_hermit_red = "Hermit's Meat Rack",
		meatrack_hermit_white = "Hermit's Meat Rack",
		hivehat_pigcrown = "Royal Crown",
		hivehat_pigcrown_willow = "Dark Crown",

		eyebrellahat_peggy = "Peggy's Eyebrella",
		alterguardianhat_finger = "Crossed Fingers",
		alterguardianhat_celestial = "Celestial Crown",

		krampus_sack_invisible = "Pantomimed Krampus Sack",
		dreadstonehat_scrap = "Scrappy Hatm",
		dreadstonehat_trans = "Phantomstone Helm",
		-- Glassic items
		cane_glass = "Gane",
		cane_mossling = "Mosling Cane",
		glassiccutter_dream = "Musou Isshin",
		goldenaxe_victorian = "Fanciful Luxury Axe",
		moonglassaxe_northern = "Moon Nordic Axe",
		moonglassaxe_victorian = "Fanciful Moon Glass Axe",
		moonglasshammer_forge = "Moon Forging Hammer",
		moonglasspickaxe_northern = "Moon Nordic Pickaxe",
		orangestaff_glass = "Rod Of Glass",
		orangestaff_mossling = "Mossia Staff",
		-- lunar items
		lunarplanthat_trans = "Phantomshade Helm",
	},
	SKIN_DESCRIPTIONS = {
		-- characters
		civi_none = "Civi can control magic, turning lights into darks, or turning darks into lights.",
		miotan_none = "Mio cames from another world, where nightmare is everywhere.",
		miotan_classic = "Mio's V1 skin!",
		dummy_none = "Another girl comes from nightmare's world.",

		wx78_potato = "A reworked machine becomes a potato!",

		-- items
		armorskeleton_none = "Only clever people can see it.",
		skeletonhat_glass = "Indiana Jones and the Kingdom of the Crystal Skull XD.",
		nightsword_lotus = "She's back.",

		lantern_mio = "A lamp that is fit for camping.",
		-- yellowamulet_heart = "Glowing Heart",

		-- greenamulet_heart = "Green Heart",
		raincoat_peggy = "Wow! There are lots of Peggy...s!",

		dragonflychest_gingerbread = STRINGS.SKIN_DESCRIPTIONS.treasurechest_gingerbread,
		meatrack_hermit_red = "Mimic HD meatrack by Hermit.",
		meatrack_hermit_white = "Mimic HD meatrack by Hermit.",
		hivehat_pigcrown = "Pig Queen likes it.",
		hivehat_pigcrown_willow = "Pig Queen and Willow like it.",

		eyebrellahat_peggy = "Wow! It's Peggy!",
		alterguardianhat_finger = "It's completely an emoji joke.",
		alterguardianhat_celestial = "Every shard has become a Celestial Jewel.",

		krampus_sack_invisible = "Convey an incredibly convincing impression of a krampus sack.",

		dreadstonehat_scrap = STRINGS.CHARACTERS.WANDA.DESCRIBE.SCRAPHAT,
		dreadstonehat_trans = "Transparent!",
		-- Glassic items
		cane_glass = "It's a glassic joke, I assume.",
		cane_mossling = "Mossia!",
		glassiccutter_dream = "Inazuma shines eternal!",
		goldenaxe_victorian = "An elegantly engraved golden axe.",
		moonglassaxe_northern = "A resplendent moon axe, its design reminiscent of days of yore.",
		moonglassaxe_victorian = "An elegantly engraved moon axe.",
		moonglasshammer_forge = STRINGS.SKIN_DESCRIPTIONS.hammer_forge,
		moonglasspickaxe_northern = "A resplendent moon pickaxe, its design reminiscent of days of yore.",
		orangestaff_glass = "It's a glassic joke, I assume.",
		orangestaff_mossling = "Mossia!",
		-- lunar items
		lunarplanthat_trans = "Transparent!",
	},
	SKIN_TAG_CATEGORIES = {
		COLLECTION = {
			PEGGY = "Peggy Collection",
		},
	},
	CIVI_CRYSTALS = {
		OPEN = "Adjust crystals",
		LOCKED = "Locked",
		EMPTY = "Empty",
		REMOVE = "Remove",
		ENERGY = "Energy",
		MOON = "Lunacy",
		SHADOW = "Insanity",
		STATS = "Load %d   Max %d   Food %.1f%%   Hunger %.0f%%\nAttack %.0f%%   Speed %g   Buffs %.0f%%\nNight / negative auras %.0f%%   Alignment %+d (%.1f%%)\n%s",
	},
	CHARACTERS = {
		GENERIC = {
			ANNOUNCE_ATTACH_BUFF_GLASH = "Secret power from the moon!",
			ANNOUNCE_ATTACH_BUFF_SHADOWGLASH = "Secret power from the nightmare!",
			ANNOUNCE_DETACH_BUFF_GLASH = "The moon power has gone.",
			ANNOUNCE_DETACH_BUFF_SHADOWGLASH = "The nightmare power has gone.",
			DESCRIBE = {
				-- GLASSICCUTTER =
				-- {
				--	 GENERIC = "Sharp but probably get broken.",
				--	 MOONGLASS = "Sword with gestalt flash.",
				--	 MOONROCK = "Sword with frost energy.",
				--	 DREAM = "Inazuma shines eternal!",
				--	 FROST = "ao?",
				-- },
				MOONLIGHT_SHADOW = "Secret power comes from the moon.",
				LUNARSHADOW = {
					LUNAR = "I can feel the secret power from the moon.",
					SHADOW = "I can feel the secret power from the nightmare.",
				},
				MOONGLASSHAMMER = STRINGS.CHARACTERS.GENERIC.DESCRIBE.MOONGLASSAXE,
				MOONGLASSPICKAXE = STRINGS.CHARACTERS.GENERIC.DESCRIBE.MOONGLASSAXE,

				NIGHTPACK = {
					GENERIC = "It seems to need some glowing materials.",
					RED = "It shines red.",
					BLUE = "It shines blue.",
					PURPLE = "It shines purple.",
					YELLOW = "It shines yellow.",
					GREEN = "It shines green.",
					ORANGE = "It shines orange.",
					OPAL = "It shines!",
					FUEL = "It glows, but only dimly.",
				},
				FRIENDSHIPRING = "It's the proof of friendship.",
				FRIENDSHIPTOTEM_DARK = "Darkness will be wide-range spread.",
				FRIENDSHIPTOTEM_LIGHT = "Pureness will be wide-range spread.",

				DARKAMULET = "I can feel the darkness coming.",
				LIGHTAMULET = "I can feel the darkness away.",

				DARKCRYSTAL = "Get closer to dark!",
				LIGHTCRYSTAL = "Get closer to light!",

				DARKGEM = "It seems no use.",
				LIGHTGEM = "It seems no use.",

				DARKMAGATAMA = "It seems no use.",
				LIGHTMAGATAMA = "It seems no use.",

				BLACKHOLESTAFF = "???",
				BOOK_HARVEST = "H-A-R-V-E-S-T!",
				BOOK_TOGGLEDOWNFALL = "/toggledownfall",
				NIGHTMARE_SPEAR = "It looks like breaking.",

				BATTLERUINSHAT = "For The King!",

				SPICE_CACTUS = "Make sanity great again.",
				SPICE_MOONGLASS = "Grant the power of the moon.",

				PORTABLE_WARDROBE_WRAP = "Dress up anytime.",
				PORTABLE_WARDROBE_ITEM = "Dress up anywhere.",
				SALTLICK_DREADSTONE = "No beefalo will ever lick through to the center. How dreadful.",

				CHESSPIECE_HEADUCK = "󰂷",
				BOOK_WETNESS = "We would be able to see a wet world.",

				BAT_LUNARPLANT = STRINGS.CHARACTERS.GENERIC.DESCRIBE.HAMBAT,
				HORRORCHAIN = "We never now how it spreads horror.",

				COOKPACKAGEWRAP = "Wrapping things up and cook them together.",
				COOKGIFTWRAP = "That's a cooker's wrap!",
			},
		},
		CIVI = deepcopy(SPEECHES["civi"]),
		MIOTAN = deepcopy(SPEECHES["miotan"]),
		DUMMY = deepcopy(SPEECHES["dummy"]),
		WICKERBOTTOM = {
			ACTIONFAIL = {
				READ = {
					NOHARVESTABLE = "Oh, I don't think there are things to harvest.",
				},
			},
		},
		WAXWELL = {
			ACTIONFAIL = {
				READ = {
					NOHARVESTABLE = "Kidding? Nothing to harvest!",
				},
			},
		},
		WURT = {
			ANNOUNCE_READ_BOOK = {
				BOOK_HARVEST = "Oh, breaking crops is awful.",
				BOOK_TOGGLEDOWNFALL = "I couldn't live without water!",
				BOOK_WETNESS = "A lot of water... soggy!",
			},
		},
	},
	-- character
	CHARACTER_NAMES = {
		civi = "Civi",
		miotan = "Mio",
		dummy = "Dummy",
	},
	CHARACTER_TITLES = {
		civi = "Mogician of Light and Dark",
		miotan = "The Nightmare Eater",
		dummy = "The Nightmare Breaker",
	},
	CHARACTER_ABOUTME = {
		civi = "Civi can control magic, turning lights into darks, or turning darks into lights.",
		miotan = "Mio cames from another world, where nightmare is everywhere.",
		dummy = "Dummy also comes from the nightmare world. She is Mio's sister.",
	},
	CHARACTER_DESCRIPTIONS = {
		civi = "*Travel between light and dark.\n*Can control nightmare.",
		miotan = "*World treats her differently.\n*Friend of nightmare.",
		dummy = "*Unfriendly to people.\n*Friend of nightmare.\n*Forgive.",
	},
	CHARACTER_QUOTES = {
		civi = '"Get close to Nightmare!"',
		miotan = '"If I could eat nightmare..."',
		dummy = '"No one plays with me..."',
	},
	CHARACTER_BIOS = {
		civi = {
			{ title = "Birthday", desc = "Feb 25" },
			{
				title = "Favorite Food",
				desc = "0-1: " .. STRINGS.NAMES.BONESOUP .. "\n2-3: " .. STRINGS.NAMES.MEATBALLS .. "\n4-5: " .. STRINGS.NAMES.VOLTGOATJELLY,
			},
		},
		miotan = {
			{ title = "Birthday", desc = "July 17" },
			{ title = "Favorite Food", desc = "None" },
		},
		dummy = {
			{ title = "Birthday", desc = "July 17" },
			{ title = "Favorite Food", desc = STRINGS.NAMES.NIGHTMAREPIE },
		},
	},
	CHARACTER_SURVIVABILITY = {
		civi = STRINGS.CHARACTER_SURVIVABILITY.wilson,
		miotan = STRINGS.CHARACTER_SURVIVABILITY.wortox,
		dummy = STRINGS.CHARACTER_SURVIVABILITY.wes,
	},
}

GlassicAPI.MergeStringsToGLOBAL(strings)
GlassicAPI.MergeStringsToGLOBAL(require("speech_wortox"), STRINGS.CHARACTERS.MIOTAN, true)
GlassicAPI.MergeStringsToGLOBAL(require("speech_wendy"), STRINGS.CHARACTERS.DUMMY, true)
GlassicAPI.MergeTranslationFromPO(MODROOT .. "languages")

-- Wait for DST Fixed
scheduler:ExecuteInTime(0, function()
	local STRCODE_TALKER = rawget(_G, "STRCODE_TALKER")
	if STRCODE_TALKER then
		STRCODE_TALKER[STRINGS.ANNOUNCE_GLASSIC_BROKE] = "ANNOUNCE_GLASSIC_BROKE"
	end
end)

local function MergeCharacterSpeech(char, source)
	local file, errormsg = io.open(MODROOT .. "scripts/speech_" .. char .. ".lua", "w")
	if not file then
		print("Can't update " .. MODROOT .. "scripts/speech_" .. char .. ".lua" .. "\n" .. tostring(errormsg))
		return
	end
	GlassicAPI.MergeSpeechFile(SPEECHES[char], file, source)
end

function UpdateNsStrings(update_speech)
	if update_speech then
		MergeCharacterSpeech("miotan", "speech_wortox")
		MergeCharacterSpeech("dummy", "speech_wendy")
		MergeCharacterSpeech("civi")
	end
	local file, errormsg = io.open(MODROOT .. "languages/strings.pot", "w")
	if not file then
		print("Can't generate " .. MODROOT .. "languages/strings.pot" .. "\n" .. tostring(errormsg))
		return
	end
	GlassicAPI.MakePOTFromStrings(file, strings)
end
