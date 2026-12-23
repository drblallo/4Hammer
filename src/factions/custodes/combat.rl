import attack_results
import board
import source_effects
import factions.custodes.types
import factions.custodes.effects
import factions.custodes.katahs
import factions.custodes.detachments
import factions.custodes.enhancements
import factions.custodes.stratagems

# What the Custodes change in an attack, on either side of it.
# https://wahapedia.ru/wh40k11ed/factions/adeptus-custodes/

# Weapon abilities granted for as long as an effect lasts, or since a charge.
# Those that depend on objectives need the target: they are added below.
fun append_custodes_weapon_rules(Board board, UnitID source, Int bearer, Weapon profile, WeaponAbilitySet rules):
    ref unit = board[source]
    append_custodes_detachment_weapon_rules(unit, unit[bearer], profile, rules)
    if profile.range() == 0:
        # Rendax: https://wahapedia.ru/wh40k11ed/factions/adeptus-custodes/#Martial-Ka-tah
        if unit_shows_effect(unit, RuleEffectKind::katah_rendax):
            rules.append(monster_vehicle_weapon_rule(WeaponRuleKind::letal_hits, 0))
        # Quicksilver Execution: .../adeptus-custodes/Vertus-Praetors
        if unit.has_charged and unit.has_ability(AbilityKind::quicksilver_execution):
            rules.append(weapon_rule(WeaponRuleKind::sustained_hit, 1))
        return
    # .../adeptus-custodes/Custodian-Guard-Sodality-With-Pyrithite-Spears
    if unit_shows_effect(unit, RuleEffectKind::no_foe_shall_stand):
        rules.append(weapon_rule(WeaponRuleKind::letal_hits))
        rules.append(weapon_rule(WeaponRuleKind::ignore_cover))
    # .../adeptus-custodes/Sagittarum-Custodians-Sodality
    if unit_shows_effect(unit, RuleEffectKind::disintegration_beams):
        rules.append(weapon_rule(WeaponRuleKind::devastating_wounds))

# Moment Shackle gives three more attacks to the Watcher's Axe.
# https://wahapedia.ru/wh40k11ed/factions/adeptus-custodes/Trajann-Valoris
fun append_custodes_weapon_modifiers(Board board, UnitID source, DeclaredWeapon declaration, ModifiedCharacteristic kind, RuleModifiers modifiers):
    if kind.value == ModifiedCharacteristic::attacks.value and declaration.weapon.value == Weapon::custodes_watchers_axe.value and unit_shows_effect(board[source], RuleEffectKind::shackle_attacks):
        modifiers.append(rule_modifier(ModifierOperation::add, 3))
    append_custodes_detachment_weapon_modifiers(board, source, declaration, kind, modifiers)

# The mark of a Blade Champion is an effect on the marked unit that names the
# champion. .../adeptus-custodes/Blade-Champion
fun custodes_marked_by(Board board, Unit unit, EntityIdentity champion) -> Bool:
    for member in range(unit.models.size()):
        for index in range(unit[member].rule_effects.size()):
            ref effect = unit[member].rule_effects[index]
            if effect.kind.value == RuleEffectKind::throne_mark.value and effect.associated_unit == champion and source_grant_active(board, effect.source_effect):
                return true
    return false

# Captain-General: within 6" of a living Trajann of the same player.
# .../adeptus-custodes/Trajann-Valoris
fun near_captain_general(Board board, Unit unit) -> Bool:
    if monster_or_vehicle(unit) or !unit.has_keyword(Keyword::adeptus_custodes):
        return false
    for index in range(board.units.size()):
        ref other = board[index]
        if other.owned_by_player1 != unit.owned_by_player1 or other.off_battlefield:
            continue
        for member in range(other.models.size()):
            if other[member].is_alive() and other[member].has_ability(AbilityKind::captain_general) and live_distance_to_model(unit, other[member]) <= 6.0:
                return true
    return false

# Modifiers and re-rolls of one group of attacks.
fun append_custodes_attack_effects(Board board, UnitID source, UnitID target, DeclaredWeapon weapon, AttackSequenceInfo info):
    ref unit = board[source]
    ref victim = board[target]
    let bearer = declared_model_index(board, source, weapon)
    let ranged = info.source.range() > 0
    let big = monster_or_vehicle(victim)
    # ---- the attacker
    if unit.has_ability(AbilityKind::tenacious_spirit):
        if live_attachment_strength(unit) < unit.starting_strenght.value or (unit.starting_strenght.value == 1 and unit[bearer].suffered_wounds > 0):
            info.attack_hit_modifiers.append(rule_modifier(ModifierOperation::add, 1))
        if unit.is_below_half_strenght():
            info.attack_wound_modifiers.append(rule_modifier(ModifierOperation::add, 1))
    if unit.has_ability(AbilityKind::reap_a_terrible_tally) and victim.has_keyword(Keyword::infantry):
        info.reroll1_hits = true
        info.reroll1_wounds = true
    if near_captain_general(board, unit):
        info.reroll1_hits = true
        info.reroll1_wounds = true
    if unit.has_ability(AbilityKind::stand_vigil):
        info.reroll1_wounds = true
        info.reroll_wounds = info.reroll_wounds or unit_in_any_objective_range(board, unit)
    if custodes_marked_by(board, victim, unit[bearer].identity):
        info.attack_wound_modifiers.append(rule_modifier(ModifierOperation::add, 1))
    if unit_rule_effect(board, unit, RuleEffectKind::suppressed) > 0:
        info.attack_hit_modifiers.append(rule_modifier(ModifierOperation::add, -1))
    if !big and (unit_in_any_objective_range(board, unit) or unit_in_any_objective_range(board, victim)):
        if unit.has_ability(AbilityKind::impenetrable_defence):
            info.temporary_weapon_abilities.append(non_monster_vehicle_weapon_rule(WeaponRuleKind::sustained_hit, 1))
        if unit.has_ability(AbilityKind::sentinel_vigil):
            info.temporary_weapon_abilities.append(non_monster_vehicle_weapon_rule(WeaponRuleKind::letal_hits, 0))
    if ranged:
        if unit.has_ability(AbilityKind::destructor_optics) and !big:
            info.ap_modifiers.append(rule_modifier(ModifierOperation::add, -1))
        if unit.has_ability(AbilityKind::advanced_firepower) and big:
            info.reroll_one_hit = true
            info.reroll_one_wound = true
            info.reroll_one_damage = true
        if unit.has_ability(AbilityKind::strike_from_the_skies) and board.timing.phase == BattlePhase::shooting and unit.owned_by_player1 == board.current_player and unit.history.ingress_turn == board.turn_serial.value + 1:
            info.reroll_hits = true
    else:
        if unit.has_ability(AbilityKind::slayer_of_tyrants) and info.target_toughness.value > unit.get_unit_toughtness():
            info.attack_wound_modifiers.append(rule_modifier(ModifierOperation::add, 1))
        if unit.has_ability(AbilityKind::dread_foe) and !big:
            info.ap_modifiers.append(rule_modifier(ModifierOperation::add, -1))
        if unit.has_ability(AbilityKind::death_blow) and unit.has_charged:
            info.ap_modifiers.append(rule_modifier(ModifierOperation::add, -1))
        if unit_shows_effect(unit, RuleEffectKind::katah_dacatarai) and !big:
            info.reroll1_hits = true
    # ---- the target
    if victim.has_ability(AbilityKind::living_fortress):
        info.ap_modifiers.append(rule_modifier(ModifierOperation::add, 1))
    if victim.has_ability(AbilityKind::unyielding_ancient) and info.attack_strength() > victim.get_unit_toughtness():
        info.attack_wound_modifiers.append(rule_modifier(ModifierOperation::add, -1))
    if ranged and victim.has_ability(AbilityKind::guardian_eternal):
        info.damage_modifiers.append(rule_modifier(ModifierOperation::subtract, 1))
    if !ranged:
        if victim.has_ability(AbilityKind::deft_parry):
            info.attack_hit_modifiers.append(rule_modifier(ModifierOperation::add, -1))
        if unit_shows_effect(victim, RuleEffectKind::katah_kaptaris):
            info.attack_hit_modifiers.append(rule_modifier(ModifierOperation::add, -1))
    append_custodes_detachment_attack_effects(board, source, target, weapon, info)
    # Last, the rules that let a unit ignore modifiers: Salvus, Inevitable
    # Annihilation and Bearers of His Light. The player chooses which modifiers
    # to skill and hit rolls to ignore; the engine has no such choice for wound
    # rolls, so those that hurt are dropped, which is what the player would
    # always choose.
    let salvus = ranged and unit_shows_effect(unit, RuleEffectKind::katah_salvus)
    let annihilation = ranged and unit_shows_effect(unit, RuleEffectKind::inevitable_annihilation)
    let light = !ranged and unit_shows_effect(unit, RuleEffectKind::sure_strikes)
    info.may_ignore_skill_modifiers = info.may_ignore_skill_modifiers or salvus or annihilation
    info.may_ignore_hit_modifiers = info.may_ignore_hit_modifiers or salvus or annihilation or light
    if salvus or light:
        info.wound_roll_malus = false
        drop_worsening_modifiers(info.attack_wound_modifiers)

# Tactical Perception gives Fights First to the unit.
# https://wahapedia.ru/wh40k11ed/factions/adeptus-custodes/Aleya
fun custodes_unit_grants_ability(Unit unit, AbilityKind kind) -> Bool:
    return kind == AbilityKind::fight_first and unit.has_ability(AbilityKind::tactical_perception)

# The bearer of a Vexilla ignores the modifiers that worsen its Leadership,
# and the unit tests on the best Leadership of its models.
fun append_custodes_model_modifiers(Model model, ModifiedCharacteristic kind, RuleModifiers modifiers):
    append_custodes_detachment_model_modifiers(model, kind, modifiers)
    if kind.value != ModifiedCharacteristic::leadership.value or !model.is_alive() or !model.has_ability(AbilityKind::vexilla):
        return
    let index = modifiers.size()
    while index > 0:
        index = index - 1
        if modifiers[index].operation.value == ModifierOperation::add.value and !modifiers[index].negative:
            modifiers.erase(index)

# Feel No Pain of the army rules, 7 when there is none: 5+ against mortal
# wounds (Aegis of the Emperor), 3+ against psychic attacks for the sisters,
# and 5+ against them within 6" of the sisters (Daughters of the Abyss).
# https://wahapedia.ru/wh40k11ed/factions/adeptus-custodes/#Aegis-of-the-Emperor
fun custodes_feel_no_pain(Board board, Unit unit, Bool mortal, Bool psychic) -> Int:
    let best = 7
    if mortal and unit.has_ability(AbilityKind::aegis_of_the_emperor):
        best = 5
    if !psychic:
        return best
    if unit.has_ability(AbilityKind::daughters_of_the_abyss):
        return 3
    if best == 5 or unit.off_battlefield or !unit.has_keyword(Keyword::adeptus_custodes):
        return best
    for index in range(board.units.size()):
        ref other = board[index]
        if other.owned_by_player1 == unit.owned_by_player1 and !other.off_battlefield and has_live_model(other) and other.has_ability(AbilityKind::daughters_of_the_abyss) and live_unit_distance(unit, other) <= 6.0:
            best = 5
    return best

# Hero of Lion's Gate: Valerian turns one of his rolls of the battle into an
# unmodified 6. Saves are rolled for a group of models, so his are only known
# when he is the only model left to roll for.
# https://wahapedia.ru/wh40k11ed/factions/adeptus-custodes/Valerian
fun custodes_six_available(Board board, Unit unit, Bool saves) -> Bool:
    if !unit.has_ability(AbilityKind::hero_of_lions_gate) or !custodes_unused_this_battle(board, unit, CUSTODES_HERO_RULE):
        return false
    if saves:
        return live_attachment_strength(unit) == 1
    return board.attack_info.source_profile == Profile::custodes_valerian

# Salvus, No Foe Shall Stand and Disintegration Beams start when the unit is
# selected to shoot in its own Shooting phase.
act custodes_shooting_selection(ctx Board board, frm UnitID source) -> CustodesShootingSelection:
    if board[source].owned_by_player1 != board.current_player or !(board.timing.phase == BattlePhase::shooting):
        return
    if can_use_katah(board, board[source]):
        act use_salvus(Bool salvus)
        if salvus:
            use_custodes_katah(board, board[source], CustodesKatah::salvus)
    if board[source].has_ability(AbilityKind::no_foe_shall_stand) and custodes_unused_this_battle(board, board[source], CUSTODES_PYRITHITE_RULE):
        act use_no_foe_shall_stand(Bool no_foe)
        if no_foe:
            spend_custodes_battle_use(board, board[source], CUSTODES_PYRITHITE_RULE)
            grant_custodes_effect(board, board[source], board[source], CUSTODES_PYRITHITE_RULE, RuleEffectKind::no_foe_shall_stand, 1, SourceDuration::phase)
    if board[source].has_ability(AbilityKind::disintegration_beams) and custodes_unused_this_battle(board, board[source], CUSTODES_BEAMS_RULE):
        act use_disintegration_beams(Bool beams)
        if beams:
            spend_custodes_battle_use(board, board[source], CUSTODES_BEAMS_RULE)
            grant_custodes_effect(board, board[source], board[source], CUSTODES_BEAMS_RULE, RuleEffectKind::disintegration_beams, 1, SourceDuration::phase)
    board.shared_actions.custodes_card_menu = custodes_card_menu(board, source, CustodesMoment::shot_selected, source)
    subaction*(board) board.shared_actions.custodes_card_menu

# What Rendax does besides for the Emperor's Chosen: one engaged enemy
# MONSTER/VEHICLE suffers mortal wounds.
fun rendax_target_valid(Board board, UnitID source, UnitID target) -> Bool:
    return custodes_on_table(board, target) and board[target].owned_by_player1 != board[source].owned_by_player1 and monster_or_vehicle(board[target]) and board[source].is_engaged_with(board[target])

fun rendax_target_present(Board board, UnitID source) -> Bool:
    let target : UnitID
    for index in range(board.units.size()):
        target = index
        if rendax_target_valid(board, source, target):
            return true
    return false

# Rendax is used when the unit is selected to fight, in either player's turn;
# the Guardians of the Throne then choose between two weapon abilities.
act custodes_fight_selection(ctx Board board, frm UnitID source) -> CustodesFightSelection:
    if can_use_katah(board, board[source]):
        act use_rendax(Bool rendax)
        if rendax:
            use_custodes_katah(board, board[source], CustodesKatah::rendax)
            if custodes_unit_in(board, board[source], CustodesDetachment::emperors_chosen) and rendax_target_present(board, source):
                actions:
                    act decline_rendax_wounds()
                    act choose_rendax_target(frm UnitID rendax_target) {rendax_target_valid(board, source, rendax_target)}
                        act roll(Dice rendax_roll)
                        frm rendax_wounds : CombatCounter
                        rendax_wounds = 1 + 2 * int(rendax_roll.value == 6)
                        if rendax_roll.value >= 3 and rendax_roll.value <= 5:
                            board.shared_actions.evaluate_random_stat = evaluate_random_stat(dice_stat(3), 0)
                            subaction* board.shared_actions.evaluate_random_stat
                            rendax_wounds = board.shared_actions.evaluate_random_stat.result.value
                        frm rendax_player = board.current_decision_maker
                        board.shared_actions.resolve_mortal_wounds = resolve_mortal_wounds(board, rendax_target, source, true, rendax_wounds)
                        subaction*(board) board.shared_actions.resolve_mortal_wounds
                        board.current_decision_maker = rendax_player
    if custodes_unit_in(board, board[source], CustodesDetachment::guardians_of_the_throne):
        act choose_martial_mastery(CustodesMastery mastery)
        grant_custodes_mastery(board, source, mastery, CUSTODES_MASTERY_RULE)
    board.shared_actions.custodes_card_menu = custodes_card_menu(board, source, CustodesMoment::fight_selected, source)
    subaction*(board) board.shared_actions.custodes_card_menu

# ---- after an enemy, or the unit itself, has shot

fun custodes_unit_was_hit(Board board, Unit unit) -> Bool:
    for record in range(board.attack_records.size()):
        if board.attack_records[record].target == unit.identity and board.attack_records[record].successful_hits.value > 0:
            return true
    return false

fun custodes_unit_lost_wounds(Board board, Unit unit) -> Bool:
    for record in range(board.attack_records.size()):
        if board.attack_records[record].target == unit.identity and board.attack_records[record].wounds_lost.value > 0:
            return true
    return false

# Saturation Volleys suppresses a unit hit that is no monster nor vehicle.
# .../adeptus-custodes/Sagittarum-Custodians-Sodality
fun saturation_target_valid(Board board, UnitID source, UnitID target) -> Bool:
    return board[source].has_ability(AbilityKind::saturation_volleys) and custodes_on_table(board, target) and board[target].owned_by_player1 != board[source].owned_by_player1 and !monster_or_vehicle(board[target]) and custodes_unit_was_hit(board, board[target])

# Sanctified Flames shocks a unit hit. .../adeptus-custodes/Witchseeker-Squad
fun sanctified_target_valid(Board board, UnitID source, UnitID target) -> Bool:
    return board[source].has_ability(AbilityKind::sanctified_flames) and custodes_on_table(board, target) and board[target].owned_by_player1 != board[source].owned_by_player1 and custodes_unit_was_hit(board, board[target])

fun saturation_available(Board board, UnitID source) -> Bool:
    let target : UnitID
    for index in range(board.units.size()):
        target = index
        if saturation_target_valid(board, source, target):
            return true
    return false

fun sanctified_available(Board board, UnitID source) -> Bool:
    let target : UnitID
    for index in range(board.units.size()):
        target = index
        if sanctified_target_valid(board, source, target):
            return true
    return false

fun blinding_light_valid(Board board, UnitID source, UnitID target) -> Bool:
    if !custodes_on_table(board, target) or board[target].owned_by_player1 == board[source].owned_by_player1:
        return false
    for record in range(board.attack_records.size()):
        if board.attack_records[record].target == board[target].identity and board.attack_records[record].tagged_hits[AttackHitTag::auriferous_orb.value].value > 0:
            return true
    return false

fun blinding_light_available(Board board, UnitID source) -> Bool:
    let target : UnitID
    for index in range(board.units.size()):
        target = index
        if blinding_light_valid(board, source, target):
            return true
    return false

# Psy-chaff Volley: one unit hit by the Prosecutors.
fun psychaff_valid(Board board, UnitID source, UnitID target) -> Bool:
    return custodes_card_payable(board, source, Stratagem::custodes_psychaff_volley) and custodes_on_table(board, target) and board[target].owned_by_player1 != board[source].owned_by_player1 and custodes_unit_was_hit(board, board[target])

fun psychaff_available(Board board, UnitID source) -> Bool:
    let target : UnitID
    for index in range(board.units.size()):
        target = index
        if psychaff_valid(board, source, target):
            return true
    return false

fun can_move_after_shooting(Board board, UnitID id) -> Bool:
    return custodes_on_table(board, id) and !board.is_in_melee(board[id]) and !board[id].history.ingress_locked

# Repulsor Suspensor Technology: once in each phase, D6" after losing a wound.
# .../adeptus-custodes/Coronus-Grav-carrier
fun repulsor_available(Board board, UnitID id) -> Bool:
    return can_move_after_shooting(board, id) and board[id].has_ability(AbilityKind::repulsor_suspensors) and custodes_unit_lost_wounds(board, board[id]) and custodes_unused_this_phase(board, board[id], CUSTODES_REPULSOR_RULE)

# Vengeful Surge: once per battle, D6+2" towards the enemy.
# .../adeptus-custodes/Shield-Captain
fun vengeful_surge_available(Board board, UnitID id) -> Bool:
    return can_move_after_shooting(board, id) and board[id].has_ability(AbilityKind::vengeful_surge) and custodes_unit_lost_wounds(board, board[id]) and custodes_unused_this_battle(board, board[id], CUSTODES_SURGE_RULE) and !board[id].battle_socked and board[id].history.last_move_phase != board.phase_serial.value + 1 and has_surge_target(board, id)

# Both answer an enemy that shot in its own Shooting phase.
fun custodes_reaction_valid(Board board, UnitID attacker, UnitID id) -> Bool:
    return id.get() < board.units.size() and board[id].owned_by_player1 != board[attacker].owned_by_player1 and (repulsor_available(board, id) or vengeful_surge_available(board, id))

fun custodes_reaction_available(Board board, UnitID attacker) -> Bool:
    let id : UnitID
    for index in range(board.units.size()):
        id = index
        if custodes_reaction_valid(board, attacker, id):
            return true
    return false

# Everything of the Custodes that happens when a unit has shot in the Shooting
# phase of its player.
act custodes_post_attack(ctx Board board, frm UnitID attacker, frm Bool melee) -> CustodesPostAttack:
    if melee or !(board.timing.phase == BattlePhase::shooting) or board[attacker].owned_by_player1 != board.current_player:
        return
    frm previous_owner = board.current_decision_maker
    board.current_decision_maker = board.current_player
    if has_live_model(board[attacker]):
        if saturation_available(board, attacker):
            actions:
                act decline_saturation_volleys()
                act suppress_unit(UnitID suppressed) {saturation_target_valid(board, attacker, suppressed)}
                    grant_custodes_effect(board, board[attacker], board[suppressed], CUSTODES_SUPPRESSED_RULE, RuleEffectKind::suppressed, 1, SourceDuration::next_own_turn)
        if sanctified_available(board, attacker):
            actions:
                act decline_sanctified_flames()
                act sanctify_unit(frm UnitID sanctified) {sanctified_target_valid(board, attacker, sanctified)}
                    frm sanctified_penalty : LinearlyDistributedInt<0, 8>
                    sanctified_penalty = int(board[sanctified].has_keyword(Keyword::psyker))
                    board.shared_actions.battle_shock_test = battle_shock_test(board, board[sanctified], false, false, sanctified_penalty)
                    subaction*(board, board[sanctified]) board.shared_actions.battle_shock_test
                    board.current_decision_maker = board.current_player
        # Blinding Light, of the Auriferous Orb: one of the units it hit.
        if blinding_light_available(board, attacker):
            act blind_unit(UnitID blinded) {blinding_light_valid(board, attacker, blinded)}
            grant_custodes_effect(board, board[attacker], board[blinded], CUSTODES_ENHANCEMENT_RULE + CustodesEnhancement::auriferous_orb.value, RuleEffectKind::suppressed, 1, SourceDuration::next_own_turn)
        if psychaff_available(board, attacker):
            actions:
                act decline_psychaff_volley()
                act prosecute_unit(UnitID prosecuted) {psychaff_valid(board, attacker, prosecuted)}
                    pay_custodes_card(board, attacker, Stratagem::custodes_psychaff_volley)
                    let no_one : EntityIdentity
                    grant_custodes_card(board, attacker, prosecuted, Stratagem::custodes_psychaff_volley, RuleEffectKind::psychaff, 1, SourceDuration::turn, no_one)
        # Mobile Hunter: .../adeptus-custodes/Pallas-Grav-attack
        if can_move_after_shooting(board, attacker) and board[attacker].has_ability(AbilityKind::mobile_hunter):
            act use_mobile_hunter(Bool move_again)
            if move_again:
                board[attacker].can_charge = false
                grant_custodes_effect(board, board[attacker], board[attacker], CUSTODES_NO_CHARGE_RULE, RuleEffectKind::no_charge, 1, SourceDuration::turn)
                act roll(Dice hunter_distance)
                frm hunter_limit : StatModifier
                hunter_limit = hunter_distance.value
                board.shared_actions.granted_move = reactive_move(board, attacker, hunter_limit, false)
                subaction*(board) board.shared_actions.granted_move
    board.current_decision_maker = !board.current_player
    while custodes_reaction_available(board, attacker):
        actions:
            act finish_custodes_reactions()
                break
            act use_custodes_reaction(frm UnitID reacting) {custodes_reaction_valid(board, attacker, reacting)}
                frm surges = !repulsor_available(board, reacting)
                if surges:
                    spend_custodes_battle_use(board, board[reacting], CUSTODES_SURGE_RULE)
                else:
                    spend_custodes_phase_use(board, board[reacting], CUSTODES_REPULSOR_RULE)
                act roll(Dice reaction_distance)
                frm reaction_limit : StatModifier
                reaction_limit = reaction_distance.value + 2 * int(surges)
                if surges:
                    board.shared_actions.granted_move = surge(board, reacting, reaction_limit, true)
                else:
                    board.shared_actions.granted_move = reactive_move(board, reacting, reaction_limit, false)
                subaction*(board) board.shared_actions.granted_move
                board.current_decision_maker = !board.current_player
    board.current_decision_maker = previous_owner
