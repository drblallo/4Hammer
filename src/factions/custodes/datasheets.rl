import attachment_rules
import modifiers
import factions.custodes.types

# Every datasheet of the Adeptus Custodes that is not Forge World, with its
# printed equipment, keywords and attachments. Legends are included.
# https://wahapedia.ru/wh40k11ed/factions/adeptus-custodes/

# How a unit is mustered: its size, the alternative weapon of each model, and
# the optional wargear. Only units of at most three models have alternatives.
cls CustodesDraft:
    CustodesDatasheet sheet
    LinearlyDistributedInt<1, 11> count
    LinearlyDistributedInt<0, 4>[3] mains
    Bool[2] extras

# The sisters answer to the ANATHEMA PSYKANA faction, everyone else to the
# ADEPTUS CUSTODES. https://wahapedia.ru/wh40k11ed/factions/adeptus-custodes/#Daughters-of-the-Abyss
fun custodes_sheet_is_anathema(CustodesDatasheet sheet) -> Bool:
    return sheet == CustodesDatasheet::aleya or sheet == CustodesDatasheet::anathema_psykana_rhino or sheet == CustodesDatasheet::knight_centura or sheet == CustodesDatasheet::prosecutor_squad or sheet == CustodesDatasheet::vigilator_squad or sheet == CustodesDatasheet::witchseeker_squad

# What every model of a datasheet shares. Sisters cannot be the Warlord, by
# their army rule.
fun make_custodes_model(Profile profile, CustodesDatasheet sheet) -> Model:
    let model : Model
    model.profile = profile
    set_model_datasheet(model, sheet)
    model.keywords.append(Keyword::imperium)
    if custodes_sheet_is_anathema(sheet):
        model.keywords.append(Keyword::anathema_psykana)
        model.abilities.append(AbilityKind::daughters_of_the_abyss)
        model.cannot_be_warlord = true
    else:
        model.keywords.append(Keyword::adeptus_custodes)
        model.abilities.append(AbilityKind::aegis_of_the_emperor)
    return model

# Sizes from the unit composition of each datasheet.
fun custodes_min_models(CustodesDatasheet sheet) -> Int:
    if sheet == CustodesDatasheet::allarus_custodians or sheet == CustodesDatasheet::custodian_wardens or sheet == CustodesDatasheet::gyrfalcon_jetbike_sodality or sheet == CustodesDatasheet::vertus_praetors:
        return 2
    if sheet == CustodesDatasheet::aquilon_terminators_with_solarite_power_gauntlets or sheet == CustodesDatasheet::aquilon_terminators_with_solarite_power_talons or sheet == CustodesDatasheet::custodian_guard_sodality_with_adrasite_spears or sheet == CustodesDatasheet::custodian_guard_sodality_with_pyrithite_spears or sheet == CustodesDatasheet::custodian_guard_sodality or sheet == CustodesDatasheet::sagittarum_custodians_sodality or sheet == CustodesDatasheet::sentinel_guard_sodality or sheet == CustodesDatasheet::venatari_with_kinetic_destroyers or sheet == CustodesDatasheet::venatari_with_verutum_lances:
        return 3
    if sheet == CustodesDatasheet::prosecutor_squad or sheet == CustodesDatasheet::vigilator_squad or sheet == CustodesDatasheet::witchseeker_squad:
        return 4
    return 1

# Sizes from the unit composition of each datasheet.
fun custodes_max_models(CustodesDatasheet sheet) -> Int:
    if sheet == CustodesDatasheet::gyrfalcon_jetbike_sodality:
        return 2
    if sheet == CustodesDatasheet::allarus_custodians or sheet == CustodesDatasheet::aquilon_terminators_with_solarite_power_gauntlets or sheet == CustodesDatasheet::aquilon_terminators_with_solarite_power_talons or sheet == CustodesDatasheet::custodian_guard_sodality_with_adrasite_spears or sheet == CustodesDatasheet::custodian_guard_sodality_with_pyrithite_spears or sheet == CustodesDatasheet::custodian_guard_sodality or sheet == CustodesDatasheet::custodian_wardens or sheet == CustodesDatasheet::sagittarum_custodians_sodality or sheet == CustodesDatasheet::sentinel_guard_sodality or sheet == CustodesDatasheet::venatari_with_kinetic_destroyers or sheet == CustodesDatasheet::venatari_with_verutum_lances or sheet == CustodesDatasheet::vertus_praetors:
        return 3
    if sheet == CustodesDatasheet::prosecutor_squad or sheet == CustodesDatasheet::vigilator_squad or sheet == CustodesDatasheet::witchseeker_squad:
        return 10
    return 1

# Who can use the ka'tahs: every Custodian on foot, on a jetbike or in a
# dreadnought, no tank. https://wahapedia.ru/wh40k11ed/factions/adeptus-custodes/#Martial-Ka-tah
fun custodes_sheet_has_katahs(CustodesDatasheet sheet) -> Bool:
    return !custodes_sheet_is_anathema(sheet) and sheet != CustodesDatasheet::caladius_annihilator_grav_tank and sheet != CustodesDatasheet::caladius_grav_tank and sheet != CustodesDatasheet::coronus_grav_carrier and sheet != CustodesDatasheet::pallas_grav_attack and sheet != CustodesDatasheet::venerable_land_raider

# Leader and Support permissions of each datasheet (core 19.01).
fun configure_custodes_attachment(Unit unit, CustodesDatasheet sheet):
    unit.roster_datasheet = sheet.code()
    unit.permitted_bodyguards.clear()
    unit.attachment_role = AttachmentRole::bodyguard
    if sheet == CustodesDatasheet::aleya:
        unit.attachment_role = AttachmentRole::leader
        custodes_bodyguard_permission(unit.permitted_bodyguards, CustodesDatasheet::prosecutor_squad)
        custodes_bodyguard_permission(unit.permitted_bodyguards, CustodesDatasheet::vigilator_squad)
        custodes_bodyguard_permission(unit.permitted_bodyguards, CustodesDatasheet::witchseeker_squad)
    if sheet == CustodesDatasheet::blade_champion:
        unit.attachment_role = AttachmentRole::leader
        custodes_bodyguard_permission(unit.permitted_bodyguards, CustodesDatasheet::custodian_guard_sodality)
        custodes_bodyguard_permission(unit.permitted_bodyguards, CustodesDatasheet::custodian_guard_sodality_with_adrasite_spears)
        custodes_bodyguard_permission(unit.permitted_bodyguards, CustodesDatasheet::custodian_guard_sodality_with_pyrithite_spears)
        custodes_bodyguard_permission(unit.permitted_bodyguards, CustodesDatasheet::custodian_wardens)
        custodes_bodyguard_permission(unit.permitted_bodyguards, CustodesDatasheet::sentinel_guard_sodality)
    if sheet == CustodesDatasheet::shield_captain or sheet == CustodesDatasheet::valerian:
        unit.attachment_role = AttachmentRole::leader
        custodes_bodyguard_permission(unit.permitted_bodyguards, CustodesDatasheet::custodian_guard_sodality)
        custodes_bodyguard_permission(unit.permitted_bodyguards, CustodesDatasheet::custodian_guard_sodality_with_adrasite_spears)
        custodes_bodyguard_permission(unit.permitted_bodyguards, CustodesDatasheet::custodian_guard_sodality_with_pyrithite_spears)
        custodes_bodyguard_permission(unit.permitted_bodyguards, CustodesDatasheet::custodian_wardens)
        custodes_bodyguard_permission(unit.permitted_bodyguards, CustodesDatasheet::sentinel_guard_sodality)
        custodes_bodyguard_permission(unit.permitted_bodyguards, CustodesDatasheet::sagittarum_custodians_sodality)
    if sheet == CustodesDatasheet::trajann_valoris:
        unit.attachment_role = AttachmentRole::leader
        custodes_bodyguard_permission(unit.permitted_bodyguards, CustodesDatasheet::custodian_guard_sodality)
        custodes_bodyguard_permission(unit.permitted_bodyguards, CustodesDatasheet::custodian_guard_sodality_with_adrasite_spears)
        custodes_bodyguard_permission(unit.permitted_bodyguards, CustodesDatasheet::custodian_guard_sodality_with_pyrithite_spears)
        custodes_bodyguard_permission(unit.permitted_bodyguards, CustodesDatasheet::custodian_wardens)
        custodes_bodyguard_permission(unit.permitted_bodyguards, CustodesDatasheet::sentinel_guard_sodality)
        custodes_bodyguard_permission(unit.permitted_bodyguards, CustodesDatasheet::sagittarum_custodians_sodality)
        custodes_bodyguard_permission(unit.permitted_bodyguards, CustodesDatasheet::allarus_custodians)
        custodes_bodyguard_permission(unit.permitted_bodyguards, CustodesDatasheet::aquilon_terminators_with_solarite_power_gauntlets)
        custodes_bodyguard_permission(unit.permitted_bodyguards, CustodesDatasheet::aquilon_terminators_with_solarite_power_talons)
    if sheet == CustodesDatasheet::shield_captain_in_allarus_terminator_armour:
        unit.attachment_role = AttachmentRole::leader
        custodes_bodyguard_permission(unit.permitted_bodyguards, CustodesDatasheet::allarus_custodians)
        custodes_bodyguard_permission(unit.permitted_bodyguards, CustodesDatasheet::aquilon_terminators_with_solarite_power_gauntlets)
        custodes_bodyguard_permission(unit.permitted_bodyguards, CustodesDatasheet::aquilon_terminators_with_solarite_power_talons)
    if sheet == CustodesDatasheet::shield_captain_on_dawneagle_jetbike:
        unit.attachment_role = AttachmentRole::leader
        custodes_bodyguard_permission(unit.permitted_bodyguards, CustodesDatasheet::gyrfalcon_jetbike_sodality)
        custodes_bodyguard_permission(unit.permitted_bodyguards, CustodesDatasheet::vertus_praetors)
    if sheet == CustodesDatasheet::knight_centura:
        unit.attachment_role = AttachmentRole::support
        custodes_bodyguard_permission(unit.permitted_bodyguards, CustodesDatasheet::prosecutor_squad)
        custodes_bodyguard_permission(unit.permitted_bodyguards, CustodesDatasheet::vigilator_squad)
        custodes_bodyguard_permission(unit.permitted_bodyguards, CustodesDatasheet::witchseeker_squad)

# Adds one datasheet to the list a Leader or Support may join (core 19.01).
fun custodes_bodyguard_permission(BodyguardPermissions permissions, CustodesDatasheet sheet):
    let code : DatasheetCode
    code = sheet.code()
    permissions.append(code)

# A draft with the printed equipment and the smallest size.
fun custodes_draft(CustodesDatasheet sheet) -> CustodesDraft:
    let draft : CustodesDraft
    draft.sheet = sheet
    draft.count = custodes_min_models(sheet)
    return draft

# https://wahapedia.ru/wh40k11ed/factions/adeptus-custodes/Aleya
fun make_custodes_aleya(CustodesDraft draft) -> Unit:
    let unit : Unit
    unit.name = "Aleya"s
    for index in range(draft.count.value):
        let model = make_custodes_model(Profile::custodes_aleya, CustodesDatasheet::aleya)
        model.keywords.append(Keyword::infantry)
        model.keywords.append(Keyword::character)
        model.keywords.append(Keyword::epic_hero)
        model.abilities.append(AbilityKind::tactical_perception)
        model.abilities.append(AbilityKind::tenacious_spirit)
        let scouts : FixedStat
        scouts = 6
        model.scout_distances.append(scouts)
        equip_weapon(model, Weapon::custodes_somnus, 0)
        unit.models.append(model)
    configure_custodes_attachment(unit, CustodesDatasheet::aleya)
    unit.capture_starting_strength()
    return unit

# https://wahapedia.ru/wh40k11ed/factions/adeptus-custodes/Allarus-Custodians
fun make_custodes_allarus_custodians(CustodesDraft draft) -> Unit:
    let unit : Unit
    unit.name = "Allarus Custodians"s
    for index in range(draft.count.value):
        let model = make_custodes_model(Profile::custodes_allarus_custodians, CustodesDatasheet::allarus_custodians)
        model.keywords.append(Keyword::infantry)
        model.keywords.append(Keyword::terminator)
        model.abilities.append(AbilityKind::martial_katah)
        model.abilities.append(AbilityKind::deep_strike)
        model.abilities.append(AbilityKind::slayer_of_tyrants)
        let main = draft.mains[index].value
        if index == 0 and draft.extras[0]:
            model.abilities.append(AbilityKind::vexilla)
        equip_weapon(model, Weapon::custodes_balistus_grenade_launcher, 0)
        if main == 0:
            equip_weapon(model, Weapon::custodes_guardian_spear_ranged, 0)
            equip_weapon(model, Weapon::custodes_guardian_spear_melee, 0)
        if main == 1:
            equip_weapon(model, Weapon::custodes_castellan_axe_ranged, 0)
            equip_weapon(model, Weapon::custodes_castellan_axe_melee, 0)
        unit.models.append(model)
    configure_custodes_attachment(unit, CustodesDatasheet::allarus_custodians)
    unit.capture_starting_strength()
    return unit

# https://wahapedia.ru/wh40k11ed/factions/adeptus-custodes/Anathema-Psykana-Rhino
fun make_custodes_anathema_psykana_rhino(CustodesDraft draft) -> Unit:
    let unit : Unit
    unit.name = "Anathema Psykana Rhino"s
    for index in range(draft.count.value):
        let model = make_custodes_model(Profile::custodes_anathema_psykana_rhino, CustodesDatasheet::anathema_psykana_rhino)
        model.keywords.append(Keyword::vehicle)
        model.keywords.append(Keyword::dedicated_transport)
        model.keywords.append(Keyword::frame)
        model.keywords.append(Keyword::smoke)
        model.keywords.append(Keyword::transport)
        model.abilities.append(AbilityKind::assault_vehicle)
        model.has_deadly_demise = true
        model.deadly_demise = dice_stat(3)
        # The site says "Use model": a circle stands for the hull.
        model.geometry.proxy_diameter_mm = 140
        model.firing_deck = 2
        model.transport_permissions_known = true
        model.transport_capacity = 12
        model.permitted_passenger_keywords.append(Keyword::infantry)
        model.required_passenger_keywords.append(Keyword::anathema_psykana)
        model.required_passenger_keywords.append(Keyword::infantry)
        equip_weapon(model, Weapon::custodes_storm_bolter, 0)
        equip_weapon(model, Weapon::custodes_armoured_tracks, 0)
        if draft.extras[0]:
            equip_weapon(model, Weapon::custodes_hunter_killer_missile, 0)
        unit.models.append(model)
    configure_custodes_attachment(unit, CustodesDatasheet::anathema_psykana_rhino)
    unit.capture_starting_strength()
    return unit

# https://wahapedia.ru/wh40k11ed/factions/adeptus-custodes/Aquilon-Terminators-with-Solarite-Power-Gauntlets
fun make_custodes_aquilon_terminators_with_solarite_power_gauntlets(CustodesDraft draft) -> Unit:
    let unit : Unit
    unit.name = "Aquilon Terminators with Solarite Power Gauntlets"s
    for index in range(draft.count.value):
        let model = make_custodes_model(Profile::custodes_aquilon_terminators_with_solarite_power_gauntlets, CustodesDatasheet::aquilon_terminators_with_solarite_power_gauntlets)
        model.keywords.append(Keyword::infantry)
        model.keywords.append(Keyword::terminator)
        model.abilities.append(AbilityKind::martial_katah)
        model.abilities.append(AbilityKind::deep_strike)
        model.abilities.append(AbilityKind::dread_foe)
        equip_weapon(model, Weapon::custodes_adrathic_combi_destructor, 0)
        equip_weapon(model, Weapon::custodes_solarite_power_gauntlet, 0)
        unit.models.append(model)
    configure_custodes_attachment(unit, CustodesDatasheet::aquilon_terminators_with_solarite_power_gauntlets)
    unit.capture_starting_strength()
    return unit

# https://wahapedia.ru/wh40k11ed/factions/adeptus-custodes/Aquilon-Terminators-with-Solarite-Power-Talons
fun make_custodes_aquilon_terminators_with_solarite_power_talons(CustodesDraft draft) -> Unit:
    let unit : Unit
    unit.name = "Aquilon Terminators with Solarite Power Talons"s
    for index in range(draft.count.value):
        let model = make_custodes_model(Profile::custodes_aquilon_terminators_with_solarite_power_talons, CustodesDatasheet::aquilon_terminators_with_solarite_power_talons)
        model.keywords.append(Keyword::infantry)
        model.keywords.append(Keyword::terminator)
        model.abilities.append(AbilityKind::martial_katah)
        model.abilities.append(AbilityKind::deep_strike)
        model.abilities.append(AbilityKind::reap_a_terrible_tally)
        let main = draft.mains[index].value
        if main == 0:
            equip_weapon(model, Weapon::custodes_lastrum_storm_bolter, 0)
        if main == 1:
            equip_weapon(model, Weapon::custodes_infernus_firepike, 0)
        equip_weapon(model, Weapon::custodes_solarite_power_talon, 0)
        unit.models.append(model)
    configure_custodes_attachment(unit, CustodesDatasheet::aquilon_terminators_with_solarite_power_talons)
    unit.capture_starting_strength()
    return unit

# https://wahapedia.ru/wh40k11ed/factions/adeptus-custodes/Blade-Champion
fun make_custodes_blade_champion(CustodesDraft draft) -> Unit:
    let unit : Unit
    unit.name = "Blade Champion"s
    for index in range(draft.count.value):
        let model = make_custodes_model(Profile::custodes_blade_champion, CustodesDatasheet::blade_champion)
        model.keywords.append(Keyword::infantry)
        model.keywords.append(Keyword::character)
        model.abilities.append(AbilityKind::martial_katah)
        model.abilities.append(AbilityKind::deep_strike)
        model.abilities.append(AbilityKind::swift_onslaught)
        model.abilities.append(AbilityKind::sword_of_the_throne)
        let vaultswords = model.weapons.size() + 1
        equip_weapon(model, Weapon::custodes_vaultswords_behemor, 0)
        equip_weapon(model, Weapon::custodes_vaultswords_hurricanis, vaultswords)
        equip_weapon(model, Weapon::custodes_vaultswords_victus, vaultswords)
        unit.models.append(model)
    configure_custodes_attachment(unit, CustodesDatasheet::blade_champion)
    unit.capture_starting_strength()
    return unit

# https://wahapedia.ru/wh40k11ed/factions/adeptus-custodes/Caladius-Annihilator-Grav-Tank
fun make_custodes_caladius_annihilator_grav_tank(CustodesDraft draft) -> Unit:
    let unit : Unit
    unit.name = "Caladius Annihilator Grav-tank"s
    for index in range(draft.count.value):
        let model = make_custodes_model(Profile::custodes_caladius_annihilator_grav_tank, CustodesDatasheet::caladius_annihilator_grav_tank)
        model.keywords.append(Keyword::vehicle)
        model.keywords.append(Keyword::caladius)
        model.keywords.append(Keyword::fly)
        model.keywords.append(Keyword::frame)
        model.keywords.append(Keyword::grav_assault)
        model.abilities.append(AbilityKind::deep_strike)
        model.abilities.append(AbilityKind::advanced_firepower)
        let main = draft.mains[index].value
        model.has_deadly_demise = true
        model.deadly_demise = dice_stat(3)
        model.has_damaged = true
        model.damaged_threshold = 5
        equip_weapon(model, Weapon::custodes_arachnus_blaze_carronade, 0)
        equip_weapon(model, Weapon::custodes_armoured_hull, 0)
        if main == 0:
            equip_weapon(model, Weapon::custodes_twin_lastrum_bolt_cannon, 0)
        if main == 1:
            equip_weapon(model, Weapon::custodes_twin_neutronium_cascade_projectors, 0)
        unit.models.append(model)
    configure_custodes_attachment(unit, CustodesDatasheet::caladius_annihilator_grav_tank)
    unit.capture_starting_strength()
    return unit

# https://wahapedia.ru/wh40k11ed/factions/adeptus-custodes/Caladius-Grav-Tank
fun make_custodes_caladius_grav_tank(CustodesDraft draft) -> Unit:
    let unit : Unit
    unit.name = "Caladius Grav-tank"s
    for index in range(draft.count.value):
        let model = make_custodes_model(Profile::custodes_caladius_grav_tank, CustodesDatasheet::caladius_grav_tank)
        model.keywords.append(Keyword::vehicle)
        model.keywords.append(Keyword::caladius)
        model.keywords.append(Keyword::fly)
        model.keywords.append(Keyword::frame)
        model.keywords.append(Keyword::grav_assault)
        model.abilities.append(AbilityKind::deep_strike)
        model.abilities.append(AbilityKind::destructor_optics)
        let main = draft.mains[index].value
        model.has_deadly_demise = true
        model.deadly_demise = dice_stat(3)
        model.has_damaged = true
        model.damaged_threshold = 5
        equip_weapon(model, Weapon::custodes_iliastus_accelerator_cannon, 0)
        equip_weapon(model, Weapon::custodes_armoured_hull, 0)
        if main == 0:
            equip_weapon(model, Weapon::custodes_twin_lastrum_bolt_cannon, 0)
        if main == 1:
            equip_weapon(model, Weapon::custodes_twin_neutronium_cascade_projectors, 0)
        unit.models.append(model)
    configure_custodes_attachment(unit, CustodesDatasheet::caladius_grav_tank)
    unit.capture_starting_strength()
    return unit

# https://wahapedia.ru/wh40k11ed/factions/adeptus-custodes/Contemptor-Achillus-Dreadnought
fun make_custodes_contemptor_achillus_dreadnought(CustodesDraft draft) -> Unit:
    let unit : Unit
    unit.name = "Contemptor-Achillus Dreadnought"s
    for index in range(draft.count.value):
        let model = make_custodes_model(Profile::custodes_contemptor_achillus_dreadnought, CustodesDatasheet::contemptor_achillus_dreadnought)
        model.keywords.append(Keyword::vehicle)
        model.keywords.append(Keyword::dreadnought)
        model.keywords.append(Keyword::walker)
        model.abilities.append(AbilityKind::martial_katah)
        model.abilities.append(AbilityKind::unyielding_ancient)
        let main = draft.mains[index].value
        model.has_deadly_demise = true
        model.deadly_demise = dice_stat(3)
        model.has_damaged = true
        model.damaged_threshold = 4
        equip_weapon(model, Weapon::custodes_dreadspear_ranged, 0)
        equip_weapon(model, Weapon::custodes_dreadspear_melee, 0)
        if main == 0:
            equip_weapon(model, Weapon::custodes_lastrum_storm_bolter, 0)
            equip_weapon(model, Weapon::custodes_lastrum_storm_bolter, 0)
        if main == 1:
            equip_weapon(model, Weapon::custodes_adrathic_combi_destructor, 0)
            equip_weapon(model, Weapon::custodes_adrathic_combi_destructor, 0)
        if main == 2:
            equip_weapon(model, Weapon::custodes_twin_infernus_incinerator, 0)
            equip_weapon(model, Weapon::custodes_twin_infernus_incinerator, 0)
        unit.models.append(model)
    configure_custodes_attachment(unit, CustodesDatasheet::contemptor_achillus_dreadnought)
    unit.capture_starting_strength()
    return unit

# https://wahapedia.ru/wh40k11ed/factions/adeptus-custodes/Contemptor-Galatus-Dreadnought
fun make_custodes_contemptor_galatus_dreadnought(CustodesDraft draft) -> Unit:
    let unit : Unit
    unit.name = "Contemptor-Galatus Dreadnought"s
    for index in range(draft.count.value):
        let model = make_custodes_model(Profile::custodes_contemptor_galatus_dreadnought, CustodesDatasheet::contemptor_galatus_dreadnought)
        model.keywords.append(Keyword::vehicle)
        model.keywords.append(Keyword::dreadnought)
        model.keywords.append(Keyword::walker)
        model.abilities.append(AbilityKind::martial_katah)
        model.abilities.append(AbilityKind::unyielding_ancient)
        model.has_deadly_demise = true
        model.deadly_demise = dice_stat(3)
        model.has_damaged = true
        model.damaged_threshold = 4
        equip_weapon(model, Weapon::custodes_warblade_ranged, 0)
        equip_weapon(model, Weapon::custodes_warblade_melee, 0)
        unit.models.append(model)
    configure_custodes_attachment(unit, CustodesDatasheet::contemptor_galatus_dreadnought)
    unit.capture_starting_strength()
    return unit

# https://wahapedia.ru/wh40k11ed/factions/adeptus-custodes/Coronus-Grav-Carrier
fun make_custodes_coronus_grav_carrier(CustodesDraft draft) -> Unit:
    let unit : Unit
    unit.name = "Coronus Grav-carrier"s
    for index in range(draft.count.value):
        let model = make_custodes_model(Profile::custodes_coronus_grav_carrier, CustodesDatasheet::coronus_grav_carrier)
        model.keywords.append(Keyword::vehicle)
        model.keywords.append(Keyword::fly)
        model.keywords.append(Keyword::frame)
        model.keywords.append(Keyword::grav_assault)
        model.keywords.append(Keyword::transport)
        model.abilities.append(AbilityKind::deep_strike)
        model.abilities.append(AbilityKind::repulsor_suspensors)
        model.abilities.append(AbilityKind::assault_vehicle)
        let main = draft.mains[index].value
        model.has_deadly_demise = true
        model.deadly_demise = dice_stat(6)
        model.has_damaged = true
        model.damaged_threshold = 6
        model.transport_permissions_known = true
        model.transport_capacity = 8
        model.permitted_passenger_keywords.append(Keyword::infantry)
        model.required_passenger_keywords.append(Keyword::adeptus_custodes)
        model.required_passenger_keywords.append(Keyword::infantry)
        model.forbidden_passenger_keywords.append(Keyword::jump_pack)
        equip_weapon(model, Weapon::custodes_twin_arachnus_blaze_cannon, 0)
        equip_weapon(model, Weapon::custodes_armoured_hull_coronus, 0)
        if main == 0:
            equip_weapon(model, Weapon::custodes_twin_lastrum_bolt_cannon, 0)
        if main == 1:
            equip_weapon(model, Weapon::custodes_twin_neutronium_cascade_projectors, 0)
        unit.models.append(model)
    configure_custodes_attachment(unit, CustodesDatasheet::coronus_grav_carrier)
    unit.capture_starting_strength()
    return unit

# https://wahapedia.ru/wh40k11ed/factions/adeptus-custodes/Custodian-Guard-Sodality-with-Adrasite-Spears
fun make_custodes_custodian_guard_sodality_with_adrasite_spears(CustodesDraft draft) -> Unit:
    let unit : Unit
    unit.name = "Custodian Guard Sodality with Adrasite Spears"s
    for index in range(draft.count.value):
        let model = make_custodes_model(Profile::custodes_custodian_guard_sodality_with_adrasite_spears, CustodesDatasheet::custodian_guard_sodality_with_adrasite_spears)
        model.keywords.append(Keyword::infantry)
        model.keywords.append(Keyword::trusted_sentinel)
        model.abilities.append(AbilityKind::martial_katah)
        model.abilities.append(AbilityKind::deep_strike)
        model.abilities.append(AbilityKind::stand_vigil)
        equip_weapon(model, Weapon::custodes_adrasite_spear_ranged, 0)
        equip_weapon(model, Weapon::custodes_adrasite_spear_melee, 0)
        unit.models.append(model)
    configure_custodes_attachment(unit, CustodesDatasheet::custodian_guard_sodality_with_adrasite_spears)
    unit.capture_starting_strength()
    return unit

# https://wahapedia.ru/wh40k11ed/factions/adeptus-custodes/Custodian-Guard-Sodality-with-Pyrithite-Spears
fun make_custodes_custodian_guard_sodality_with_pyrithite_spears(CustodesDraft draft) -> Unit:
    let unit : Unit
    unit.name = "Custodian Guard Sodality with Pyrithite Spears"s
    for index in range(draft.count.value):
        let model = make_custodes_model(Profile::custodes_custodian_guard_sodality_with_pyrithite_spears, CustodesDatasheet::custodian_guard_sodality_with_pyrithite_spears)
        model.keywords.append(Keyword::infantry)
        model.keywords.append(Keyword::trusted_sentinel)
        model.abilities.append(AbilityKind::martial_katah)
        model.abilities.append(AbilityKind::deep_strike)
        model.abilities.append(AbilityKind::no_foe_shall_stand)
        equip_weapon(model, Weapon::custodes_pyrithite_spear_ranged, 0)
        equip_weapon(model, Weapon::custodes_pyrithite_spear_melee, 0)
        unit.models.append(model)
    configure_custodes_attachment(unit, CustodesDatasheet::custodian_guard_sodality_with_pyrithite_spears)
    unit.capture_starting_strength()
    return unit

# https://wahapedia.ru/wh40k11ed/factions/adeptus-custodes/Custodian-Guard-Sodality
fun make_custodes_custodian_guard_sodality(CustodesDraft draft) -> Unit:
    let unit : Unit
    unit.name = "Custodian Guard Sodality"s
    for index in range(draft.count.value):
        let model = make_custodes_model(Profile::custodes_custodian_guard_sodality, CustodesDatasheet::custodian_guard_sodality)
        model.keywords.append(Keyword::infantry)
        model.keywords.append(Keyword::battleline)
        model.keywords.append(Keyword::trusted_sentinel)
        model.abilities.append(AbilityKind::martial_katah)
        model.abilities.append(AbilityKind::deep_strike)
        model.abilities.append(AbilityKind::impenetrable_defence)
        if index == 0 and draft.extras[0]:
            model.abilities.append(AbilityKind::vexilla)
        equip_weapon(model, Weapon::custodes_guardian_spear_ranged, 0)
        equip_weapon(model, Weapon::custodes_guardian_spear_melee, 0)
        unit.models.append(model)
    configure_custodes_attachment(unit, CustodesDatasheet::custodian_guard_sodality)
    unit.capture_starting_strength()
    return unit

# https://wahapedia.ru/wh40k11ed/factions/adeptus-custodes/Custodian-Wardens
fun make_custodes_custodian_wardens(CustodesDraft draft) -> Unit:
    let unit : Unit
    unit.name = "Custodian Wardens"s
    for index in range(draft.count.value):
        let model = make_custodes_model(Profile::custodes_custodian_wardens, CustodesDatasheet::custodian_wardens)
        model.keywords.append(Keyword::infantry)
        model.keywords.append(Keyword::trusted_sentinel)
        model.abilities.append(AbilityKind::martial_katah)
        model.abilities.append(AbilityKind::deep_strike)
        model.abilities.append(AbilityKind::living_fortress)
        let main = draft.mains[index].value
        if index == 0 and draft.extras[0]:
            model.abilities.append(AbilityKind::vexilla)
        if main == 0:
            equip_weapon(model, Weapon::custodes_guardian_spear_ranged, 0)
            equip_weapon(model, Weapon::custodes_guardian_spear_melee, 0)
        if main == 1:
            equip_weapon(model, Weapon::custodes_castellan_axe_ranged, 0)
            equip_weapon(model, Weapon::custodes_castellan_axe_melee, 0)
        unit.models.append(model)
    configure_custodes_attachment(unit, CustodesDatasheet::custodian_wardens)
    unit.capture_starting_strength()
    return unit

# https://wahapedia.ru/wh40k11ed/factions/adeptus-custodes/Gyrfalcon-Jetbike-Sodality
fun make_custodes_gyrfalcon_jetbike_sodality(CustodesDraft draft) -> Unit:
    let unit : Unit
    unit.name = "Gyrfalcon Jetbike Sodality"s
    for index in range(draft.count.value):
        let model = make_custodes_model(Profile::custodes_gyrfalcon_jetbike_sodality, CustodesDatasheet::gyrfalcon_jetbike_sodality)
        model.keywords.append(Keyword::mounted)
        model.keywords.append(Keyword::fly)
        model.abilities.append(AbilityKind::martial_katah)
        model.abilities.append(AbilityKind::deep_strike)
        model.abilities.append(AbilityKind::death_blow)
        let main = draft.mains[index].value
        if main == 0:
            equip_weapon(model, Weapon::custodes_lastrum_bolt_cannon, 0)
        if main == 1:
            equip_weapon(model, Weapon::custodes_adrathic_devastator, 0)
        if main == 2:
            equip_weapon(model, Weapon::custodes_arachnus_volley_cannon, 0)
        if main == 3:
            equip_weapon(model, Weapon::custodes_twin_corvae_las_pulser, 0)
        equip_weapon(model, Weapon::custodes_solarite_power_lance, 0)
        unit.models.append(model)
    configure_custodes_attachment(unit, CustodesDatasheet::gyrfalcon_jetbike_sodality)
    unit.capture_starting_strength()
    return unit

# https://wahapedia.ru/wh40k11ed/factions/adeptus-custodes/Knight-Centura
fun make_custodes_knight_centura(CustodesDraft draft) -> Unit:
    let unit : Unit
    unit.name = "Knight-Centura"s
    for index in range(draft.count.value):
        let model = make_custodes_model(Profile::custodes_knight_centura, CustodesDatasheet::knight_centura)
        model.keywords.append(Keyword::infantry)
        model.keywords.append(Keyword::character)
        model.abilities.append(AbilityKind::seekers_instincts)
        model.abilities.append(AbilityKind::corner_the_quarry)
        let main = draft.mains[index].value
        let scouts : FixedStat
        scouts = 7
        model.scout_distances.append(scouts)
        if main == 0:
            equip_weapon(model, Weapon::custodes_executioner_greatblade, 0)
        if main == 1:
            equip_weapon(model, Weapon::custodes_master_crafted_boltgun, 0)
            equip_weapon(model, Weapon::custodes_gun_stock, 0)
        if main == 2:
            equip_weapon(model, Weapon::custodes_master_crafted_flamer, 0)
            equip_weapon(model, Weapon::custodes_gun_stock, 0)
        unit.models.append(model)
    configure_custodes_attachment(unit, CustodesDatasheet::knight_centura)
    unit.capture_starting_strength()
    return unit

# https://wahapedia.ru/wh40k11ed/factions/adeptus-custodes/Pallas-Grav-Attack
fun make_custodes_pallas_grav_attack(CustodesDraft draft) -> Unit:
    let unit : Unit
    unit.name = "Pallas Grav-attack"s
    for index in range(draft.count.value):
        let model = make_custodes_model(Profile::custodes_pallas_grav_attack, CustodesDatasheet::pallas_grav_attack)
        model.keywords.append(Keyword::vehicle)
        model.keywords.append(Keyword::fly)
        model.keywords.append(Keyword::frame)
        model.keywords.append(Keyword::grav_assault)
        model.abilities.append(AbilityKind::deep_strike)
        model.abilities.append(AbilityKind::mobile_hunter)
        let main = draft.mains[index].value
        model.has_deadly_demise = true
        model.deadly_demise = raw_stat(1)
        if main == 0:
            equip_weapon(model, Weapon::custodes_twin_arachnus_blaze_cannon, 0)
        if main == 1:
            equip_weapon(model, Weapon::custodes_twin_iliastus_accelerator_fusil, 0)
        equip_weapon(model, Weapon::custodes_armoured_hull_pallas, 0)
        unit.models.append(model)
    configure_custodes_attachment(unit, CustodesDatasheet::pallas_grav_attack)
    unit.capture_starting_strength()
    return unit

# https://wahapedia.ru/wh40k11ed/factions/adeptus-custodes/Prosecutor-Squad
fun make_custodes_prosecutor_squad(CustodesDraft draft) -> Unit:
    let unit : Unit
    unit.name = "Prosecutor Squad"s
    for index in range(draft.count.value):
        let model = make_custodes_model(Profile::custodes_prosecutor_squad, CustodesDatasheet::prosecutor_squad)
        model.keywords.append(Keyword::infantry)
        model.abilities.append(AbilityKind::purity_of_execution)
        equip_weapon(model, Weapon::custodes_boltgun, 0)
        equip_weapon(model, Weapon::custodes_gun_stock_squad, 0)
        unit.models.append(model)
    configure_custodes_attachment(unit, CustodesDatasheet::prosecutor_squad)
    unit.capture_starting_strength()
    return unit

# https://wahapedia.ru/wh40k11ed/factions/adeptus-custodes/Sagittarum-Custodians-Sodality
fun make_custodes_sagittarum_custodians_sodality(CustodesDraft draft) -> Unit:
    let unit : Unit
    unit.name = "Sagittarum Custodians Sodality"s
    for index in range(draft.count.value):
        let model = make_custodes_model(Profile::custodes_sagittarum_custodians_sodality, CustodesDatasheet::sagittarum_custodians_sodality)
        model.keywords.append(Keyword::infantry)
        model.keywords.append(Keyword::trusted_sentinel)
        model.abilities.append(AbilityKind::martial_katah)
        model.abilities.append(AbilityKind::deep_strike)
        model.abilities.append(AbilityKind::disintegration_beams)
        model.abilities.append(AbilityKind::saturation_volleys)
        equip_weapon(model, Weapon::custodes_adrastus_bolt_caliver, 0)
        equip_weapon(model, Weapon::custodes_misericordia, 0)
        unit.models.append(model)
    configure_custodes_attachment(unit, CustodesDatasheet::sagittarum_custodians_sodality)
    unit.capture_starting_strength()
    return unit

# https://wahapedia.ru/wh40k11ed/factions/adeptus-custodes/Sentinel-Guard-Sodality
fun make_custodes_sentinel_guard_sodality(CustodesDraft draft) -> Unit:
    let unit : Unit
    unit.name = "Sentinel Guard Sodality"s
    for index in range(draft.count.value):
        let model = make_custodes_model(Profile::custodes_sentinel_guard_sodality, CustodesDatasheet::sentinel_guard_sodality)
        model.keywords.append(Keyword::infantry)
        model.keywords.append(Keyword::battleline)
        model.keywords.append(Keyword::trusted_sentinel)
        model.abilities.append(AbilityKind::martial_katah)
        model.abilities.append(AbilityKind::deep_strike)
        model.abilities.append(AbilityKind::sentinel_vigil)
        model.abilities.append(AbilityKind::unyielding_ancient)
        if index == 0 and draft.extras[0]:
            model.abilities.append(AbilityKind::vexilla)
        equip_weapon(model, Weapon::custodes_sentinel_blade_ranged, 0)
        equip_weapon(model, Weapon::custodes_sentinel_blade_melee, 0)
        unit.models.append(model)
    configure_custodes_attachment(unit, CustodesDatasheet::sentinel_guard_sodality)
    unit.capture_starting_strength()
    return unit

# https://wahapedia.ru/wh40k11ed/factions/adeptus-custodes/Shield-Captain-in-Allarus-Terminator-Armour
fun make_custodes_shield_captain_in_allarus_terminator_armour(CustodesDraft draft) -> Unit:
    let unit : Unit
    unit.name = "Shield-Captain in Allarus Terminator Armour"s
    for index in range(draft.count.value):
        let model = make_custodes_model(Profile::custodes_shield_captain_in_allarus_terminator_armour, CustodesDatasheet::shield_captain_in_allarus_terminator_armour)
        model.keywords.append(Keyword::infantry)
        model.keywords.append(Keyword::character)
        model.keywords.append(Keyword::shield_captain)
        model.keywords.append(Keyword::terminator)
        model.abilities.append(AbilityKind::martial_katah)
        model.abilities.append(AbilityKind::deep_strike)
        model.abilities.append(AbilityKind::aquila_commander)
        model.abilities.append(AbilityKind::master_of_katahs)
        model.abilities.append(AbilityKind::teleport_shunter)
        let main = draft.mains[index].value
        equip_weapon(model, Weapon::custodes_balistus_grenade_launcher, 0)
        if main == 0:
            equip_weapon(model, Weapon::custodes_guardian_spear_ranged, 0)
            equip_weapon(model, Weapon::custodes_guardian_spear_melee_captain, 0)
        if main == 1:
            equip_weapon(model, Weapon::custodes_castellan_axe_ranged, 0)
            equip_weapon(model, Weapon::custodes_castellan_axe_melee_captain, 0)
        unit.models.append(model)
    configure_custodes_attachment(unit, CustodesDatasheet::shield_captain_in_allarus_terminator_armour)
    unit.capture_starting_strength()
    return unit

# https://wahapedia.ru/wh40k11ed/factions/adeptus-custodes/Shield-Captain-on-Dawneagle-Jetbike
fun make_custodes_shield_captain_on_dawneagle_jetbike(CustodesDraft draft) -> Unit:
    let unit : Unit
    unit.name = "Shield-Captain on Dawneagle Jetbike"s
    for index in range(draft.count.value):
        let model = make_custodes_model(Profile::custodes_shield_captain_on_dawneagle_jetbike, CustodesDatasheet::shield_captain_on_dawneagle_jetbike)
        model.keywords.append(Keyword::mounted)
        model.keywords.append(Keyword::character)
        model.keywords.append(Keyword::fly)
        model.keywords.append(Keyword::shield_captain)
        model.abilities.append(AbilityKind::martial_katah)
        model.abilities.append(AbilityKind::deep_strike)
        model.abilities.append(AbilityKind::aquila_commander)
        model.abilities.append(AbilityKind::master_of_katahs)
        model.abilities.append(AbilityKind::sweeping_advance)
        let main = draft.mains[index].value
        if main == 0:
            equip_weapon(model, Weapon::custodes_salvo_launcher, 0)
        if main == 1:
            equip_weapon(model, Weapon::custodes_hurricane_bolter, 0)
        equip_weapon(model, Weapon::custodes_interceptor_lance, 0)
        unit.models.append(model)
    configure_custodes_attachment(unit, CustodesDatasheet::shield_captain_on_dawneagle_jetbike)
    unit.capture_starting_strength()
    return unit

# https://wahapedia.ru/wh40k11ed/factions/adeptus-custodes/Shield-Captain
fun make_custodes_shield_captain(CustodesDraft draft) -> Unit:
    let unit : Unit
    unit.name = "Shield-Captain"s
    for index in range(draft.count.value):
        let model = make_custodes_model(Profile::custodes_shield_captain, CustodesDatasheet::shield_captain)
        model.keywords.append(Keyword::infantry)
        model.keywords.append(Keyword::character)
        model.keywords.append(Keyword::shield_captain)
        model.abilities.append(AbilityKind::martial_katah)
        model.abilities.append(AbilityKind::deep_strike)
        model.abilities.append(AbilityKind::aquila_commander)
        model.abilities.append(AbilityKind::master_of_katahs)
        model.abilities.append(AbilityKind::vengeful_surge)
        let main = draft.mains[index].value
        # Only the spear and the paragon blade leave a hand for the shield.
        if main < 2:
            model.incoming_attack_modifiers.append(incoming_attack_modifier(ModifiedCharacteristic::damage, ModifierOperation::subtract, 1, IncomingAttackScope::any_attack))
        if main == 0:
            equip_weapon(model, Weapon::custodes_pyrithite_spear_ranged_captain, 0)
            equip_weapon(model, Weapon::custodes_pyrithite_spear_melee_captain, 0)
        if main == 1:
            equip_weapon(model, Weapon::custodes_eternity_pattern_paragon_blade, 0)
        if main == 2:
            equip_weapon(model, Weapon::custodes_castellan_axe_ranged, 0)
            equip_weapon(model, Weapon::custodes_castellan_axe_melee_captain, 0)
        if main == 3:
            equip_weapon(model, Weapon::custodes_guardian_spear_ranged, 0)
            equip_weapon(model, Weapon::custodes_guardian_spear_melee_captain, 0)
        unit.models.append(model)
    configure_custodes_attachment(unit, CustodesDatasheet::shield_captain)
    unit.capture_starting_strength()
    return unit

# https://wahapedia.ru/wh40k11ed/factions/adeptus-custodes/Telemon-Heavy-Dreadnought
fun make_custodes_telemon_heavy_dreadnought(CustodesDraft draft) -> Unit:
    let unit : Unit
    unit.name = "Telemon Heavy Dreadnought"s
    for index in range(draft.count.value):
        let model = make_custodes_model(Profile::custodes_telemon_heavy_dreadnought, CustodesDatasheet::telemon_heavy_dreadnought)
        model.keywords.append(Keyword::vehicle)
        model.keywords.append(Keyword::dreadnought)
        model.keywords.append(Keyword::walker)
        model.abilities.append(AbilityKind::martial_katah)
        model.abilities.append(AbilityKind::guardian_eternal)
        let main = draft.mains[index].value
        model.has_deadly_demise = true
        model.deadly_demise = dice_stat(3)
        model.has_damaged = true
        model.damaged_threshold = 5
        equip_weapon(model, Weapon::custodes_spiculus_bolt_launcher, 0)
        if main == 0:
            equip_weapon(model, Weapon::custodes_dual_caestus_fists, 0)
            equip_weapon(model, Weapon::custodes_twin_neutronium_cascade_projectors, 0)
            equip_weapon(model, Weapon::custodes_twin_neutronium_cascade_projectors, 0)
        if main == 1:
            equip_weapon(model, Weapon::custodes_caestus_fist, 0)
            equip_weapon(model, Weapon::custodes_adrathic_desolator, 0)
            equip_weapon(model, Weapon::custodes_twin_neutronium_cascade_projectors, 0)
        if main == 2:
            equip_weapon(model, Weapon::custodes_caestus_fist, 0)
            equip_weapon(model, Weapon::custodes_arachnus_storm_cannon, 0)
            equip_weapon(model, Weapon::custodes_twin_neutronium_cascade_projectors, 0)
        if main == 3:
            equip_weapon(model, Weapon::custodes_caestus_fist, 0)
            equip_weapon(model, Weapon::custodes_iliastus_accelerator_culverin, 0)
            equip_weapon(model, Weapon::custodes_twin_neutronium_cascade_projectors, 0)
        unit.models.append(model)
    configure_custodes_attachment(unit, CustodesDatasheet::telemon_heavy_dreadnought)
    unit.capture_starting_strength()
    return unit

# https://wahapedia.ru/wh40k11ed/factions/adeptus-custodes/Trajann-Valoris
fun make_custodes_trajann_valoris(CustodesDraft draft) -> Unit:
    let unit : Unit
    unit.name = "Trajann Valoris"s
    for index in range(draft.count.value):
        let model = make_custodes_model(Profile::custodes_trajann_valoris, CustodesDatasheet::trajann_valoris)
        model.keywords.append(Keyword::infantry)
        model.keywords.append(Keyword::character)
        model.keywords.append(Keyword::epic_hero)
        model.abilities.append(AbilityKind::martial_katah)
        model.abilities.append(AbilityKind::deep_strike)
        model.abilities.append(AbilityKind::aquila_commander)
        model.abilities.append(AbilityKind::captain_general)
        model.abilities.append(AbilityKind::moment_shackle)
        model.must_be_warlord = true
        equip_weapon(model, Weapon::custodes_eagles_scream, 0)
        equip_weapon(model, Weapon::custodes_watchers_axe, 0)
        unit.models.append(model)
    configure_custodes_attachment(unit, CustodesDatasheet::trajann_valoris)
    unit.capture_starting_strength()
    return unit

# https://wahapedia.ru/wh40k11ed/factions/adeptus-custodes/Valerian
fun make_custodes_valerian(CustodesDraft draft) -> Unit:
    let unit : Unit
    unit.name = "Valerian"s
    for index in range(draft.count.value):
        let model = make_custodes_model(Profile::custodes_valerian, CustodesDatasheet::valerian)
        model.keywords.append(Keyword::infantry)
        model.keywords.append(Keyword::character)
        model.keywords.append(Keyword::epic_hero)
        model.keywords.append(Keyword::shield_captain)
        model.abilities.append(AbilityKind::martial_katah)
        model.abilities.append(AbilityKind::deep_strike)
        model.abilities.append(AbilityKind::aquila_commander)
        model.abilities.append(AbilityKind::living_fortress)
        model.abilities.append(AbilityKind::hero_of_lions_gate)
        equip_weapon(model, Weapon::custodes_gnosis_ranged, 0)
        equip_weapon(model, Weapon::custodes_gnosis_melee, 0)
        unit.models.append(model)
    configure_custodes_attachment(unit, CustodesDatasheet::valerian)
    unit.capture_starting_strength()
    return unit

# https://wahapedia.ru/wh40k11ed/factions/adeptus-custodes/Venatari-with-Kinetic-Destroyers
fun make_custodes_venatari_with_kinetic_destroyers(CustodesDraft draft) -> Unit:
    let unit : Unit
    unit.name = "Venatari with Kinetic Destroyers"s
    for index in range(draft.count.value):
        let model = make_custodes_model(Profile::custodes_venatari_with_kinetic_destroyers, CustodesDatasheet::venatari_with_kinetic_destroyers)
        model.keywords.append(Keyword::infantry)
        model.keywords.append(Keyword::explosives)
        model.keywords.append(Keyword::fly)
        model.keywords.append(Keyword::jump_pack)
        model.abilities.append(AbilityKind::martial_katah)
        model.abilities.append(AbilityKind::deep_strike)
        model.abilities.append(AbilityKind::take_wing)
        model.abilities.append(AbilityKind::cascade_mine)
        model.abilities.append(AbilityKind::strike_from_the_skies)
        equip_weapon(model, Weapon::custodes_kinetic_destroyer, 0)
        equip_weapon(model, Weapon::custodes_tarsus_buckler, 0)
        unit.models.append(model)
    configure_custodes_attachment(unit, CustodesDatasheet::venatari_with_kinetic_destroyers)
    unit.capture_starting_strength()
    return unit

# https://wahapedia.ru/wh40k11ed/factions/adeptus-custodes/Venatari-with-Verutum-Lances
fun make_custodes_venatari_with_verutum_lances(CustodesDraft draft) -> Unit:
    let unit : Unit
    unit.name = "Venatari with Verutum Lances"s
    for index in range(draft.count.value):
        let model = make_custodes_model(Profile::custodes_venatari_with_verutum_lances, CustodesDatasheet::venatari_with_verutum_lances)
        model.keywords.append(Keyword::infantry)
        model.keywords.append(Keyword::explosives)
        model.keywords.append(Keyword::fly)
        model.keywords.append(Keyword::jump_pack)
        model.abilities.append(AbilityKind::martial_katah)
        model.abilities.append(AbilityKind::deep_strike)
        model.abilities.append(AbilityKind::take_wing)
        model.abilities.append(AbilityKind::cascade_mine)
        model.abilities.append(AbilityKind::swift_ruin)
        equip_weapon(model, Weapon::custodes_verutum_lance_ranged, 0)
        equip_weapon(model, Weapon::custodes_verutum_lance_melee, 0)
        unit.models.append(model)
    configure_custodes_attachment(unit, CustodesDatasheet::venatari_with_verutum_lances)
    unit.capture_starting_strength()
    return unit

# https://wahapedia.ru/wh40k11ed/factions/adeptus-custodes/Venerable-Contemptor-Dreadnought
fun make_custodes_venerable_contemptor_dreadnought(CustodesDraft draft) -> Unit:
    let unit : Unit
    unit.name = "Venerable Contemptor Dreadnought"s
    for index in range(draft.count.value):
        let model = make_custodes_model(Profile::custodes_venerable_contemptor_dreadnought, CustodesDatasheet::venerable_contemptor_dreadnought)
        model.keywords.append(Keyword::vehicle)
        model.keywords.append(Keyword::walker)
        model.abilities.append(AbilityKind::martial_katah)
        model.abilities.append(AbilityKind::ancient_revival)
        let main = draft.mains[index].value
        model.has_deadly_demise = true
        model.deadly_demise = dice_stat(3)
        model.has_damaged = true
        model.damaged_threshold = 4
        equip_weapon(model, Weapon::custodes_combi_bolter, 0)
        equip_weapon(model, Weapon::custodes_contemptor_fist, 0)
        if main == 0:
            equip_weapon(model, Weapon::custodes_multi_melta, 0)
        if main == 1:
            equip_weapon(model, Weapon::custodes_kheres_pattern_assault_cannon, 0)
        unit.models.append(model)
    configure_custodes_attachment(unit, CustodesDatasheet::venerable_contemptor_dreadnought)
    unit.capture_starting_strength()
    return unit

# https://wahapedia.ru/wh40k11ed/factions/adeptus-custodes/Venerable-Land-Raider
fun make_custodes_venerable_land_raider(CustodesDraft draft) -> Unit:
    let unit : Unit
    unit.name = "Venerable Land Raider"s
    for index in range(draft.count.value):
        let model = make_custodes_model(Profile::custodes_venerable_land_raider, CustodesDatasheet::venerable_land_raider)
        model.keywords.append(Keyword::vehicle)
        model.keywords.append(Keyword::frame)
        model.keywords.append(Keyword::smoke)
        model.keywords.append(Keyword::transport)
        model.abilities.append(AbilityKind::assault_ramp)
        model.has_deadly_demise = true
        model.deadly_demise = dice_stat(6)
        model.has_damaged = true
        model.damaged_threshold = 5
        # The site says "Use model": a circle stands for the hull.
        model.geometry.proxy_diameter_mm = 160
        model.transport_permissions_known = true
        model.transport_capacity = 6
        model.permitted_passenger_keywords.append(Keyword::infantry)
        model.required_passenger_keywords.append(Keyword::adeptus_custodes)
        model.required_passenger_keywords.append(Keyword::infantry)
        equip_weapon(model, Weapon::custodes_godhammer_lascannon, 0)
        equip_weapon(model, Weapon::custodes_godhammer_lascannon, 0)
        equip_weapon(model, Weapon::custodes_twin_heavy_bolter, 0)
        equip_weapon(model, Weapon::custodes_armoured_tracks_land_raider, 0)
        if draft.extras[0]:
            equip_weapon(model, Weapon::custodes_storm_bolter_land_raider, 0)
        if draft.extras[1]:
            equip_weapon(model, Weapon::custodes_hunter_killer_missile, 0)
        unit.models.append(model)
    configure_custodes_attachment(unit, CustodesDatasheet::venerable_land_raider)
    unit.capture_starting_strength()
    return unit

# https://wahapedia.ru/wh40k11ed/factions/adeptus-custodes/Vertus-Praetors
fun make_custodes_vertus_praetors(CustodesDraft draft) -> Unit:
    let unit : Unit
    unit.name = "Vertus Praetors"s
    for index in range(draft.count.value):
        let model = make_custodes_model(Profile::custodes_vertus_praetors, CustodesDatasheet::vertus_praetors)
        model.keywords.append(Keyword::mounted)
        model.keywords.append(Keyword::fly)
        model.abilities.append(AbilityKind::martial_katah)
        model.abilities.append(AbilityKind::deep_strike)
        model.abilities.append(AbilityKind::quicksilver_execution)
        let main = draft.mains[index].value
        if main == 0:
            equip_weapon(model, Weapon::custodes_salvo_launcher, 0)
        if main == 1:
            equip_weapon(model, Weapon::custodes_hurricane_bolter, 0)
        equip_weapon(model, Weapon::custodes_interceptor_lance_praetor, 0)
        unit.models.append(model)
    configure_custodes_attachment(unit, CustodesDatasheet::vertus_praetors)
    unit.capture_starting_strength()
    return unit

# https://wahapedia.ru/wh40k11ed/factions/adeptus-custodes/Vigilator-Squad
fun make_custodes_vigilator_squad(CustodesDraft draft) -> Unit:
    let unit : Unit
    unit.name = "Vigilator Squad"s
    for index in range(draft.count.value):
        let model = make_custodes_model(Profile::custodes_vigilator_squad, CustodesDatasheet::vigilator_squad)
        model.keywords.append(Keyword::infantry)
        model.abilities.append(AbilityKind::deft_parry)
        equip_weapon(model, Weapon::custodes_executioner_greatblade_vigilator, 0)
        unit.models.append(model)
    configure_custodes_attachment(unit, CustodesDatasheet::vigilator_squad)
    unit.capture_starting_strength()
    return unit

# https://wahapedia.ru/wh40k11ed/factions/adeptus-custodes/Witchseeker-Squad
fun make_custodes_witchseeker_squad(CustodesDraft draft) -> Unit:
    let unit : Unit
    unit.name = "Witchseeker Squad"s
    for index in range(draft.count.value):
        let model = make_custodes_model(Profile::custodes_witchseeker_squad, CustodesDatasheet::witchseeker_squad)
        model.keywords.append(Keyword::infantry)
        model.abilities.append(AbilityKind::sanctified_flames)
        let scouts : FixedStat
        scouts = 7
        model.scout_distances.append(scouts)
        equip_weapon(model, Weapon::custodes_flamer, 0)
        equip_weapon(model, Weapon::custodes_gun_stock_squad, 0)
        unit.models.append(model)
    configure_custodes_attachment(unit, CustodesDatasheet::witchseeker_squad)
    unit.capture_starting_strength()
    return unit

# The unit of a draft.
fun make_custodes_unit(CustodesDraft draft) -> Unit:
    if draft.sheet == CustodesDatasheet::aleya:
        return make_custodes_aleya(draft)
    if draft.sheet == CustodesDatasheet::allarus_custodians:
        return make_custodes_allarus_custodians(draft)
    if draft.sheet == CustodesDatasheet::anathema_psykana_rhino:
        return make_custodes_anathema_psykana_rhino(draft)
    if draft.sheet == CustodesDatasheet::aquilon_terminators_with_solarite_power_gauntlets:
        return make_custodes_aquilon_terminators_with_solarite_power_gauntlets(draft)
    if draft.sheet == CustodesDatasheet::aquilon_terminators_with_solarite_power_talons:
        return make_custodes_aquilon_terminators_with_solarite_power_talons(draft)
    if draft.sheet == CustodesDatasheet::blade_champion:
        return make_custodes_blade_champion(draft)
    if draft.sheet == CustodesDatasheet::caladius_annihilator_grav_tank:
        return make_custodes_caladius_annihilator_grav_tank(draft)
    if draft.sheet == CustodesDatasheet::caladius_grav_tank:
        return make_custodes_caladius_grav_tank(draft)
    if draft.sheet == CustodesDatasheet::contemptor_achillus_dreadnought:
        return make_custodes_contemptor_achillus_dreadnought(draft)
    if draft.sheet == CustodesDatasheet::contemptor_galatus_dreadnought:
        return make_custodes_contemptor_galatus_dreadnought(draft)
    if draft.sheet == CustodesDatasheet::coronus_grav_carrier:
        return make_custodes_coronus_grav_carrier(draft)
    if draft.sheet == CustodesDatasheet::custodian_guard_sodality_with_adrasite_spears:
        return make_custodes_custodian_guard_sodality_with_adrasite_spears(draft)
    if draft.sheet == CustodesDatasheet::custodian_guard_sodality_with_pyrithite_spears:
        return make_custodes_custodian_guard_sodality_with_pyrithite_spears(draft)
    if draft.sheet == CustodesDatasheet::custodian_guard_sodality:
        return make_custodes_custodian_guard_sodality(draft)
    if draft.sheet == CustodesDatasheet::custodian_wardens:
        return make_custodes_custodian_wardens(draft)
    if draft.sheet == CustodesDatasheet::gyrfalcon_jetbike_sodality:
        return make_custodes_gyrfalcon_jetbike_sodality(draft)
    if draft.sheet == CustodesDatasheet::knight_centura:
        return make_custodes_knight_centura(draft)
    if draft.sheet == CustodesDatasheet::pallas_grav_attack:
        return make_custodes_pallas_grav_attack(draft)
    if draft.sheet == CustodesDatasheet::prosecutor_squad:
        return make_custodes_prosecutor_squad(draft)
    if draft.sheet == CustodesDatasheet::sagittarum_custodians_sodality:
        return make_custodes_sagittarum_custodians_sodality(draft)
    if draft.sheet == CustodesDatasheet::sentinel_guard_sodality:
        return make_custodes_sentinel_guard_sodality(draft)
    if draft.sheet == CustodesDatasheet::shield_captain_in_allarus_terminator_armour:
        return make_custodes_shield_captain_in_allarus_terminator_armour(draft)
    if draft.sheet == CustodesDatasheet::shield_captain_on_dawneagle_jetbike:
        return make_custodes_shield_captain_on_dawneagle_jetbike(draft)
    if draft.sheet == CustodesDatasheet::shield_captain:
        return make_custodes_shield_captain(draft)
    if draft.sheet == CustodesDatasheet::telemon_heavy_dreadnought:
        return make_custodes_telemon_heavy_dreadnought(draft)
    if draft.sheet == CustodesDatasheet::trajann_valoris:
        return make_custodes_trajann_valoris(draft)
    if draft.sheet == CustodesDatasheet::valerian:
        return make_custodes_valerian(draft)
    if draft.sheet == CustodesDatasheet::venatari_with_kinetic_destroyers:
        return make_custodes_venatari_with_kinetic_destroyers(draft)
    if draft.sheet == CustodesDatasheet::venatari_with_verutum_lances:
        return make_custodes_venatari_with_verutum_lances(draft)
    if draft.sheet == CustodesDatasheet::venerable_contemptor_dreadnought:
        return make_custodes_venerable_contemptor_dreadnought(draft)
    if draft.sheet == CustodesDatasheet::venerable_land_raider:
        return make_custodes_venerable_land_raider(draft)
    if draft.sheet == CustodesDatasheet::vertus_praetors:
        return make_custodes_vertus_praetors(draft)
    if draft.sheet == CustodesDatasheet::vigilator_squad:
        return make_custodes_vigilator_squad(draft)
    return make_custodes_witchseeker_squad(draft)

# The unit with its printed equipment and smallest size.
fun make_custodes_unit(CustodesDatasheet sheet) -> Unit:
    return make_custodes_unit(custodes_draft(sheet))

# How many weapons the wargear options let each model choose from.
fun custodes_main_options(CustodesDatasheet sheet) -> Int:
    if sheet == CustodesDatasheet::allarus_custodians or sheet == CustodesDatasheet::aquilon_terminators_with_solarite_power_talons or sheet == CustodesDatasheet::caladius_annihilator_grav_tank or sheet == CustodesDatasheet::caladius_grav_tank or sheet == CustodesDatasheet::coronus_grav_carrier or sheet == CustodesDatasheet::custodian_wardens or sheet == CustodesDatasheet::pallas_grav_attack or sheet == CustodesDatasheet::shield_captain_in_allarus_terminator_armour or sheet == CustodesDatasheet::shield_captain_on_dawneagle_jetbike or sheet == CustodesDatasheet::venerable_contemptor_dreadnought or sheet == CustodesDatasheet::vertus_praetors:
        return 2
    if sheet == CustodesDatasheet::contemptor_achillus_dreadnought or sheet == CustodesDatasheet::knight_centura:
        return 3
    if sheet == CustodesDatasheet::gyrfalcon_jetbike_sodality or sheet == CustodesDatasheet::shield_captain or sheet == CustodesDatasheet::telemon_heavy_dreadnought:
        return 4
    return 1

# How many pieces of optional wargear the unit can add.
fun custodes_extra_options(CustodesDatasheet sheet) -> Int:
    if sheet == CustodesDatasheet::venerable_land_raider:
        return 2
    return int(sheet == CustodesDatasheet::allarus_custodians or sheet == CustodesDatasheet::anathema_psykana_rhino or sheet == CustodesDatasheet::custodian_guard_sodality or sheet == CustodesDatasheet::custodian_wardens or sheet == CustodesDatasheet::sentinel_guard_sodality)

# Wargear option labels, as printed.
fun custodes_main_label(CustodesDatasheet sheet, Int option) -> StringLiteral:
    if sheet == CustodesDatasheet::allarus_custodians or sheet == CustodesDatasheet::custodian_wardens or sheet == CustodesDatasheet::shield_captain_in_allarus_terminator_armour:
        if option == 1:
            return "Castellan Axe"
        return "Guardian Spear"
    if sheet == CustodesDatasheet::aquilon_terminators_with_solarite_power_talons:
        if option == 1:
            return "Infernus Firepike"
        return "Lastrum Storm Bolter"
    if sheet == CustodesDatasheet::caladius_annihilator_grav_tank or sheet == CustodesDatasheet::caladius_grav_tank or sheet == CustodesDatasheet::coronus_grav_carrier:
        if option == 1:
            return "Twin Neutronium Cascade Projectors"
        return "Twin Lastrum Bolt Cannon"
    if sheet == CustodesDatasheet::contemptor_achillus_dreadnought:
        if option == 1:
            return "2 Adrathic Combi-destructors"
        if option == 2:
            return "2 Twin Infernus Incinerators"
        return "2 Lastrum Storm Bolters"
    if sheet == CustodesDatasheet::gyrfalcon_jetbike_sodality:
        if option == 1:
            return "Adrathic Devastator"
        if option == 2:
            return "Arachnus Volley Cannon"
        if option == 3:
            return "Twin Corvae Las-pulser"
        return "Lastrum Bolt Cannon"
    if sheet == CustodesDatasheet::knight_centura:
        if option == 1:
            return "Master-crafted Boltgun"
        if option == 2:
            return "Master-crafted Flamer"
        return "Executioner Greatblade"
    if sheet == CustodesDatasheet::pallas_grav_attack:
        if option == 1:
            return "Twin Iliastus Accelerator Fusil"
        return "Twin Arachnus Blaze Cannon"
    if sheet == CustodesDatasheet::shield_captain_on_dawneagle_jetbike or sheet == CustodesDatasheet::vertus_praetors:
        if option == 1:
            return "Hurricane Bolter"
        return "Salvo Launcher"
    if sheet == CustodesDatasheet::shield_captain:
        if option == 1:
            return "Paragon Blade and shield"
        if option == 2:
            return "Castellan Axe"
        if option == 3:
            return "Guardian Spear"
        return "Pyrithite Spear and shield"
    if sheet == CustodesDatasheet::telemon_heavy_dreadnought:
        if option == 1:
            return "Adrathic Desolator"
        if option == 2:
            return "Arachnus Storm Cannon"
        if option == 3:
            return "Iliastus Accelerator Culverin"
        return "Dual Caestus Fists"
    if sheet == CustodesDatasheet::venerable_contemptor_dreadnought:
        if option == 1:
            return "Kheres-pattern Assault Cannon"
        return "Multi-melta"
    return "Printed weapons"

# Optional wargear labels, as printed.
fun custodes_extra_label(CustodesDatasheet sheet, Int option) -> StringLiteral:
    if sheet == CustodesDatasheet::venerable_land_raider and option == 0:
        return "Storm Bolter"
    if sheet == CustodesDatasheet::venerable_land_raider or sheet == CustodesDatasheet::anathema_psykana_rhino:
        return "Hunter-killer Missile"
    return "Vexilla"
