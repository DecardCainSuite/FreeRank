-- FreeRank - rank 14 gear: items by class and side (item numbers, and the icons to show until the game has loaded the item).
-- Facts of the game client; the name, the icon and the tooltip come from the game through the item number.

local ADDON, ns = ...

-- slot, Honor of the rare piece, mark (a key of ns.MAPS), marks, Honor of the upgrade, rank of the upgrade
ns.SLOTS = {
    { "Head", 9000, "v", 15, 2650, 13 },
    { "Shoulders", 6350, "a", 10, 2250, 12 },
    { "Chest", 9350, "a", 15, 2650, 13 },
    { "Hands", 7500, "w", 10, 2250, 10 },
    { "Legs", 9000, "w", 15, 2650, 12 },
    { "Feet", 7500, "d", 10, 1500, 9 },
    { "Waist", 6000, "a", 10, 1500, 8 },
    { "Wrist", 4500, "w", 10, 1200, 8 },
}

-- class = { { side, specialisation or nil, name of the set, rare1, epic1, rare2, epic2, ... }, ... } in the order of ns.SLOTS
-- icons: the same order, "rare,epic" file names without "INV_"
ns.SETS = {
    WARRIOR = {
        { "A", nil, "Plate", 272738, 272787, 272741, 272789, 272739, 272786, 272717, 272793, 272740, 272788, 272716, 272792, 273325, 272791, 272828, 272790,
          icons = "helmet_05,helmet_05 shoulder_20,shoulder_20 chest_plate16,chest_plate03 gauntlets_23,gauntlets_29 pants_04,pants_04 boots_plate_09,boots_plate_09 belt_27,belt_27 bracer_18,bracer_18" },
        { "H", nil, "Mortarplate", 272480, 272507, 272637, 272509, 272479, 272506, 272478, 272513, 272481, 272508, 272477, 272510, 273324, 272512, 272579, 272511,
          icons = "helmet_09,helmet_09 shoulder_11,shoulder_11 chest_plate16,chest_plate16 gauntlets_26,gauntlets_10 pants_06,pants_04 boots_plate_09,boots_plate_04 belt_09,belt_09 bracer_19,bracer_19" },
    },
    PALADIN = {
        { "A", "Holy", "Luminous", 272854, 273332, 272855, 273334, 272852, 273331, 273363, 273329, 272853, 273333, 273365, 273330, 273366, 273328, 273364, 273327,
          icons = "helmet_05,helmet_05 shoulder_28,shoulder_20 chest_plate03,chest_plate03 gauntlets_29,gauntlets_29 pants_06,pants_04 boots_plate_03,boots_plate_09 belt_27,belt_27 bracer_18,bracer_18" },
        { "A", "Retribution", "Chevalier", 272743, 272783, 272745, 272785, 272742, 272782, 272719, 272780, 272744, 272784, 272718, 272781, 272720, 272779, 272721, 272778,
          icons = "helmet_05,helmet_05 shoulder_28,shoulder_20 chest_plate03,chest_plate03 gauntlets_29,gauntlets_29 pants_06,pants_04 boots_plate_03,boots_plate_09 belt_27,belt_27 bracer_18,bracer_18" },
        { "H", "Holy", "Lamellar", 274246, 274253, 274247, 274255, 274244, 274252, 274256, 274250, 274245, 274254, 274258, 274251, 274259, 274249, 274257, 274248,
          icons = "helmet_05,helmet_05 shoulder_28,shoulder_20 chest_plate03,chest_plate03 gauntlets_29,gauntlets_29 pants_06,pants_04 boots_plate_03,boots_plate_09 belt_27,belt_27 bracer_18,bracer_18" },
        { "H", "Retribution", "Scaled", 274231, 274239, 274233, 274241, 274230, 274238, 274227, 274236, 274232, 274240, 274226, 274237, 274228, 274235, 274229, 274234,
          icons = "helmet_05,helmet_05 shoulder_28,shoulder_20 chest_plate03,chest_plate03 gauntlets_29,gauntlets_29 pants_06,pants_04 boots_plate_03,boots_plate_09 belt_27,belt_27 bracer_18,bracer_18" },
    },
    HUNTER = {
        { "A", nil, "Chainmail", 272737, 272774, 272736, 272777, 272734, 272775, 272715, 272772, 272735, 272776, 272713, 272771, 272712, 272773, 272830, 272770,
          icons = "helmet_21,helmet_05 shoulder_18,shoulder_10 chest_chain_06,chest_chain_03 gauntlets_10,gauntlets_10 pants_10,pants_mail_17 boots_07,boots_plate_07 belt_28,belt_28 bracer_06,bracer_17" },
        { "H", nil, "Chain", 272491, 272531, 272640, 272533, 272490, 272530, 272495, 272536, 272492, 272532, 272496, 272534, 272494, 272537, 272483, 272535,
          icons = "helmet_03,helmet_09 shoulder_01,shoulder_29 chest_chain_04,chest_chain_11 gauntlets_17,gauntlets_11 pants_03,pants_mail_16 boots_05,boots_plate_06 belt_14,belt_14 bracer_16,bracer_16" },
    },
    ROGUE = {
        { "A", nil, "Leather", 272727, 272764, 272729, 272766, 272726, 272762, 272708, 272763, 272728, 272765, 272704, 272755, 272710, 272767, 272706, 272769,
          icons = "helmet_42,helmet_41 shoulder_25,shoulder_23 chest_leather_07,chest_cloth_07 gauntlets_15,gauntlets_21 pants_11,pants_06 boots_05,boots_08 belt_23,belt_23 bracer_02,bracer_02" },
        { "H", nil, "Shadowhide", 272474, 272526, 272475, 272527, 272473, 272528, 272467, 272525, 272476, 272529, 272608, 272523, 272468, 272522, 272465, 272524,
          icons = "helmet_09,helmet_09 shoulder_14,shoulder_07 chest_leather_05,chest_chain_16 gauntlets_15,gauntlets_25 pants_08,pants_06 boots_05,boots_08 belt_06,belt_06 bracer_07,bracer_03" },
    },
    PRIEST = {
        { "A", "Healing", "Mooncloth", 272677, 273421, 272678, 273423, 273448, 273424, 273445, 273427, 273447, 273422, 273443, 273426, 273449, 273428, 273444, 273425,
          icons = "helmet_17,helmet_24 shoulder_01,shoulder_02 chest_cloth_11,chest_cloth_02 gauntlets_30,gauntlets_14 pants_06,pants_06 boots_07,boots_07 belt_22,belt_22 bracer_09,bracer_09" },
        { "A", "Shadow", "Voidcloth", 272814, 272818, 272817, 272820, 272816, 272821, 272812, 272824, 272815, 272819, 272810, 272823, 272813, 272825, 272811, 272822,
          icons = "helmet_24,helmet_24 shoulder_02,shoulder_02 chest_cloth_11,chest_cloth_02 gauntlets_30,gauntlets_14 pants_06,pants_06 boots_07,boots_07 belt_22,belt_22 bracer_09,bracer_09" },
        { "H", "Healing", "Silken", 272649, 273434, 272650, 273433, 272634, 273435, 272619, 273431, 272663, 273436, 272611, 273429, 275437, 273432, 273450, 273430,
          icons = "helmet_17,helmet_08 shoulder_01,shoulder_19 chest_leather_01,chest_leather_01 gauntlets_17,gauntlets_27 pants_11,pants_07 boots_05,boots_05 belt_22,belt_13 bracer_09,bracer_07" },
        { "H", "Shadow", "Satin", 272562, 272575, 272565, 272574, 272564, 272576, 272569, 272572, 272563, 272577, 272568, 272570, 272566, 272573, 272567, 272571,
          icons = "helmet_17,helmet_08 shoulder_01,shoulder_19 chest_leather_01,chest_leather_01 gauntlets_17,gauntlets_27 pants_11,pants_07 boots_05,boots_05 belt_13,belt_13 bracer_07,bracer_07" },
    },
    MAGE = {
        { "A", nil, "Silk", 272725, 272750, 272724, 272753, 272722, 272752, 272703, 272749, 272723, 272751, 272701, 272746, 272700, 272748, 272702, 272747,
          icons = "helmet_24,helmet_24 shoulder_02,shoulder_23 chest_cloth_29,chest_cloth_12 gauntlets_17,gauntlets_14 pants_08,pants_08 boots_05,boots_cloth_03 belt_22,belt_22 bracer_09,bracer_09" },
        { "H", nil, "Magus", 272457, 272498, 272680, 272501, 272459, 272500, 272455, 272505, 272458, 272499, 272453, 272504, 272456, 272502, 272454, 272503,
          icons = "helmet_06,helmet_08 shoulder_02,shoulder_19 chest_cloth_28,chest_leather_01 gauntlets_06,gauntlets_19 pants_11,pants_07 boots_05,boots_05 belt_13,belt_13 bracer_07,bracer_07" },
    },
    WARLOCK = {
        { "A", nil, "Dreadweave", 272671, 272802, 272801, 272804, 272800, 272805, 272796, 272808, 272657, 272803, 272794, 272807, 272797, 272809, 272795, 272806,
          icons = "helmet_08,helmet_24 shoulder_23,shoulder_02 chest_cloth_25,chest_cloth_09 gauntlets_19,gauntlets_14 pants_06,pants_cloth_09 boots_02,boots_07 belt_22,belt_22 bracer_09,bracer_09" },
        { "H", nil, "Felweave", 272643, 272559, 272549, 272558, 272548, 272560, 272553, 272556, 272630, 272561, 272552, 272554, 272550, 272557, 272551, 272555,
          icons = "helmet_08,helmet_08 shoulder_01,shoulder_19 chest_leather_01,chest_leather_01 gauntlets_19,gauntlets_19 pants_06,pants_07 boots_05,boots_05 belt_13,belt_13 bracer_07,bracer_07" },
    },
    SHAMAN = {
        { "A", "Enhancement", "Flatmail", 274196, 274188, 274181, 274190, 274194, 274187, 274177, 274184, 274180, 274189, 274192, 274183, 274214, 274185, 274182, 274186,
          icons = "helmet_09,helmet_09 shoulder_04,shoulder_29 chest_chain_16,chest_chain_11 gauntlets_11,gauntlets_11 pants_09,pants_mail_15 boots_07,boots_plate_06 belt_14,belt_14 bracer_16,bracer_16" },
        { "A", "Elemental", "Scalemail", 274178, 274203, 274197, 274205, 274179, 274202, 274193, 274199, 274195, 274204, 274176, 274198, 274225, 274200, 274215, 274201,
          icons = "helmet_09,helmet_09 shoulder_04,shoulder_29 chest_chain_16,chest_chain_11 gauntlets_11,gauntlets_11 pants_09,pants_mail_15 boots_07,boots_plate_06 belt_14,belt_14 bracer_16,bracer_16" },
        { "A", "Restoration", "Linkmail", 274218, 274211, 274222, 274213, 274219, 274210, 274220, 274207, 274221, 274212, 274217, 274206, 274224, 274208, 274223, 274209,
          icons = "helmet_09,helmet_09 shoulder_04,shoulder_29 chest_chain_16,chest_chain_11 gauntlets_11,gauntlets_11 pants_09,pants_mail_15 boots_07,boots_plate_06 belt_14,belt_14 bracer_16,bracer_16" },
        { "H", "Enhancement", "Linked", 272647, 272543, 272489, 272545, 272625, 272542, 272485, 272539, 272488, 272544, 272609, 272538, 273352, 272540, 272497, 272541,
          icons = "helmet_09,helmet_09 shoulder_04,shoulder_29 chest_chain_16,chest_chain_11 gauntlets_11,gauntlets_11 pants_09,pants_mail_15 boots_07,boots_plate_06 belt_14,belt_14 bracer_16,bracer_16" },
        { "H", "Elemental", "Mail", 272486, 273341, 272648, 273343, 272487, 273340, 272617, 273337, 272636, 273342, 272484, 273336, 273372, 273338, 273353, 273339,
          icons = "helmet_09,helmet_09 shoulder_04,shoulder_29 chest_chain_16,chest_chain_11 gauntlets_11,gauntlets_11 pants_09,pants_mail_15 boots_07,boots_plate_06 belt_14,belt_14 bracer_16,bracer_16" },
        { "H", "Restoration", "Ringmail", 273356, 273349, 273360, 273351, 273357, 273348, 273358, 273345, 273359, 273350, 273355, 273344, 273362, 273346, 273361, 273347,
          icons = "helmet_09,helmet_09 shoulder_04,shoulder_29 chest_chain_16,chest_chain_11 gauntlets_11,gauntlets_11 pants_09,pants_mail_15 boots_07,boots_plate_06 belt_14,belt_14 bracer_16,bracer_16" },
    },
    DRUID = {
        { "A", "Restoration", "Dreamhide", 273374, 273402, 273375, 273400, 273380, 273403, 273377, 273399, 273373, 273401, 273379, 273404, 273378, 273398, 272834, 273397,
          icons = "helmet_09,helmet_41 shoulder_07,shoulder_23 chest_leather_10,chest_cloth_07 gauntlets_26,gauntlets_21 pants_06,pants_06 boots_07,boots_08 belt_23,belt_23 bracer_03,bracer_02" },
        { "A", "Feral", "Beasthide", 272733, 272760, 272732, 272758, 272730, 272761, 272709, 272757, 272731, 272759, 272705, 272768, 272711, 272756, 272707, 272754,
          icons = "helmet_41,helmet_41 shoulder_23,shoulder_23 chest_leather_10,chest_cloth_07 gauntlets_26,gauntlets_21 pants_06,pants_06 boots_07,boots_08 belt_23,belt_23 bracer_02,bracer_02" },
        { "A", "Balance", "Lunarhide", 272669, 273394, 272670, 273392, 273371, 273395, 273368, 273391, 272656, 273393, 273370, 273396, 273369, 273390, 272835, 273389,
          icons = "helmet_09,helmet_41 shoulder_07,shoulder_23 chest_leather_10,chest_cloth_07 gauntlets_26,gauntlets_21 pants_06,pants_06 boots_07,boots_08 belt_23,belt_23 bracer_03,bracer_02" },
        { "H", "Restoration", "Kodohide", 272641, 273414, 272642, 273415, 272626, 273413, 272464, 273419, 272627, 273416, 272606, 273418, 273367, 273420, 272461, 273417,
          icons = "helmet_09,helmet_09 shoulder_07,shoulder_07 chest_leather_07,chest_chain_16 gauntlets_25,gauntlets_25 pants_06,pants_06 boots_08,boots_08 belt_06,belt_06 bracer_03,bracer_03" },
        { "H", "Feral", "Dragonhide", 272471, 272515, 272469, 272516, 272472, 272514, 272614, 272520, 272470, 272517, 272462, 272519, 272463, 272521, 272582, 272518,
          icons = "helmet_09,helmet_09 shoulder_07,shoulder_07 chest_leather_07,chest_chain_16 gauntlets_25,gauntlets_25 pants_06,pants_06 boots_08,boots_08 belt_06,belt_06 bracer_03,bracer_03" },
        { "H", "Balance", "Wyrmhide", 273386, 273406, 273387, 273407, 273384, 273405, 273382, 273411, 273385, 273408, 273383, 273410, 273388, 273412, 273381, 273409,
          icons = "helmet_09,helmet_09 shoulder_07,shoulder_07 chest_leather_07,chest_chain_16 gauntlets_25,gauntlets_25 pants_06,pants_06 boots_08,boots_08 belt_06,belt_06 bracer_03,bracer_03" },
    },
}

-- rank 14 weapons: { kind, hands (2, 1, 0 = off hand), Alliance item, icon, Horde item, icon }
ns.WEAPONS = {
    { "sword", 1, 272693, "inv_sword_11", 272452, "inv_sword_11" },
    { "sword", 1, 272859, "inv_sword_05", 272684, "inv_sword_05" },
    { "axe", 1, 272839, "inv_axe_24", 272592, "inv_axe_02" },
    { "mace", 1, 272847, "inv_mace_13", 272600, "inv_hammer_20" },
    { "dagger", 1, 272843, "inv_weapon_shortblade_26", 272596, "inv_weapon_shortblade_13" },
    { "cdagger", 1, 272856, "inv_weapon_shortblade_26", 272683, "inv_weapon_shortblade_26" },
    { "cmace", 1, 272857, "inv_hammer_02", 272681, "inv_hammer_02" },
    { "fist", 1, 272844, "inv_weapon_shortblade_07", 272597, "inv_misc_monsterclaw_03" },
    { "fist", 1, 272845, "ability_rogue_rupture", 272598, "inv_misc_monsterclaw_04" },
    { "sword2", 2, 272851, "inv_sword_39", 272604, "inv_sword_48" },
    { "axe2", 2, 272840, "inv_axe_10", 272593, "inv_axe_21" },
    { "mace2", 2, 272848, "inv_hammer_03", 272601, "inv_hammer_10" },
    { "cmace2", 2, 272858, "inv_hammer_23", 272682, "inv_mace_09" },
    { "pole", 2, 272849, "inv_spear_08", 272602, "inv_spear_01" },
    { "staff", 2, 272850, "inv_staff_14", 272603, "inv_misc_bone_elfskull_01" },
    { "bow", 1, 272841, "inv_weapon_bow_12", 272594, "inv_weapon_bow_08" },
    { "xbow", 1, 272842, "inv_weapon_crossbow_04", 272595, "inv_weapon_crossbow_10" },
    { "gun", 1, 272846, "inv_weapon_rifle_08", 272599, "inv_weapon_rifle_06" },
    { "shield", 0, 272838, "inv_shield_05", 272591, "inv_shield_19" },
    { "cshield", 0, 278468, "inv_shield_05", 278469, "inv_shield_19" },
    { "tomep", 0, 278158, "inv_misc_book_12", 272685, "inv_misc_book_15" },
    { "tomer", 0, 278157, "inv_misc_book_13", 272686, "inv_misc_book_14" },
}
-- Honor and marks of a weapon, by hands
ns.WEAPON_COST = { [0] = { 10500, "d", 10 }, [1] = { 12000, "d", 10 }, [2] = { 22500, "v", 20 } }
-- what each class can use (Classic rules)
ns.USE = {
    WARRIOR = "sword axe mace fist dagger sword2 axe2 mace2 pole bow xbow gun shield",
    PALADIN = "sword axe mace cmace sword2 axe2 mace2 cmace2 pole shield cshield",
    HUNTER = "sword axe dagger fist sword2 axe2 pole bow xbow gun",
    ROGUE = "sword axe mace dagger fist bow xbow gun",
    PRIEST = "cdagger cmace staff tomep tomer",
    MAGE = "cdagger staff tomep",
    WARLOCK = "cdagger staff tomep",
    SHAMAN = "axe mace fist cdagger cmace axe2 mace2 cmace2 staff shield cshield",
    DRUID = "mace fist cdagger cmace mace2 cmace2 staff tomep tomer",
}

-- { Alliance item, icon, Horde item, icon, Honor, mark, marks, rank }
ns.ACCESSORIES = {
    { 274445, "inv_jewelry_trinketpvp_01", 274444, "inv_jewelry_trinketpvp_02", 5250, nil, 0, 2 },
    { 272589, "inv_misc_cape_21", 272578, "inv_misc_cape_07", 4500, "a", 10, 3 },
    { 274969, "inv_misc_monsterscales_09", 274968, "inv_misc_monsterscales_15", 7500, "d", 10, 4 },
}

-- what each rank opens: { Alliance icon, Horde icon, Alliance name, Horde name }
ns.REWARDS = {
    { "inv_misc_tabardpvp_01", "inv_misc_tabardpvp_02", "Private's Tabard", "Scout's Tabard" },
    { "inv_jewelry_trinketpvp_01", "inv_jewelry_trinketpvp_02", "Greater Insignia" },
    { "inv_misc_cape_21", "inv_misc_cape_07", "Premier cloak" },
    { "inv_misc_monsterscales_09", "inv_misc_monsterscales_15", "Premier necklace" },
    { "inv_potion_39", "inv_potion_39", "Combat potions" },
    { "inv_misc_tabardpvp_03", "inv_misc_tabardpvp_04", "Knight's Colors", "Stone Guard's Herald" },
    { "inv_bannerpvp_02", "inv_bannerpvp_01", "Battle Standard" },
    { "inv_belt_27", "inv_belt_27", "Epic belt and bracers" },
    { "inv_boots_mail_12", "inv_boots_mail_12", "Epic boots" },
    { "inv_misc_desecrated_plategloves", "inv_misc_desecrated_plategloves", "Epic gloves" },
    { "ability_mount_nightmarehorse", "ability_mount_blackdirewolf", "War mounts" },
    { "inv_pants_plate_16", "inv_pants_plate_16", "Epic legs and shoulders" },
    { "inv_chest_cloth_50", "inv_chest_cloth_50", "Epic chest and helm" },
    { "inv_sword_39", "inv_sword_48", "Epic weapons" },
}
