import board
import source_effects
import terrain_rules
import attack_declarations
import factions.custodes.types
import factions.custodes.effects
import factions.custodes.enhancements

# What the detachments of the Custodes change by being chosen, what their
# enhancements change for the unit or the model that has them, and what the
# effects of their stratagems change while they last.
# https://wahapedia.ru/wh40k11ed/factions/adeptus-custodes/

# A unit that lost models, or a single model that lost wounds (core 01.03).
fun custodes_below_starting_strength(Unit unit) -> Bool:
    if unit.starting_strenght.value == 1 and !unit.models.empty():
        return unit[0].suffered_wounds > 0
    return live_attachment_strength(unit) < unit.starting_strenght.value

# Penalties are stored as an addition of a negative number or as a
# subtraction. A player who can ignore modifiers ignores these.
fun drop_worsening_modifiers(RuleModifiers modifiers):
    let index = modifiers.size()
    while index > 0:
        index = index - 1
        ref modifier = modifiers[index]
        if (modifier.operation.value == ModifierOperation::add.value and modifier.negative) or (modifier.operation.value == ModifierOperation::subtract.value and !modifier.negative):
            modifiers.erase(index)

# Whether an effect on a unit names another unit, as those that last until
# "that enemy unit" has attacked do.
fun unit_effect_names(Unit unit, RuleEffectKind kind, EntityIdentity named) -> Bool:
    for index in range(unit.models.size()):
        for effect in range(unit[index].rule_effects.size()):
            if unit[index].rule_effects[effect].kind.value == kind.value and unit[index].rule_effects[effect].associated_unit == named:
                return true
    return false

fun custodes_character_monster_or_vehicle(Unit unit) -> Bool:
    return monster_or_vehicle(unit) or unit.has_keyword(Keyword::character)

fun psyker_or_shocked(Unit unit) -> Bool:
    return unit.battle_socked or unit.has_keyword(Keyword::psyker)

# ---- weapons

# [LETHAL HITS: CHARACTER/MONSTER], of Grim Responsibility.
fun character_monster_weapon_rule(WeaponRuleKind kind) -> WeaponRule:
    let rule = weapon_rule(kind, 0)
    let keyword : Keyword
    assert(rule.target_condition.append(KeywordClause::any, Keyword::character.value, max(keyword)), "keyword capacity")
    assert(rule.target_condition.append(KeywordClause::any, Keyword::monster.value, max(keyword)), "keyword capacity")
    return rule

# Abilities of weapons given by an enhancement of the bearer, or by an effect
# on its unit.
fun append_custodes_detachment_weapon_rules(Unit unit, Model bearer, Weapon profile, WeaponAbilitySet rules):
    if profile.range() > 0:
        if unit_shows_effect(unit, RuleEffectKind::unlimited_endurance):
            rules.append(weapon_rule(WeaponRuleKind::assault))
        return
    if model_has_custodes_enhancement(bearer, CustodesEnhancement::flawless_bladework) or unit_shows_effect(unit, RuleEffectKind::custodes_sustained):
        rules.append(weapon_rule(WeaponRuleKind::sustained_hit, 1))
    if unit_shows_effect(unit, RuleEffectKind::custodes_lethal):
        rules.append(weapon_rule(WeaponRuleKind::letal_hits))
    if model_has_custodes_enhancement(bearer, CustodesEnhancement::auric_exemplar):
        rules.append(weapon_rule(WeaponRuleKind::cleave, 1))
    if model_has_custodes_enhancement(bearer, CustodesEnhancement::from_the_hall_of_armouries):
        rules.append(weapon_rule(WeaponRuleKind::devastating_wounds))
    if unit_shows_effect(unit, RuleEffectKind::grim_responsibility):
        rules.append(character_monster_weapon_rule(WeaponRuleKind::letal_hits))

# Characteristics of weapons.
fun append_custodes_detachment_weapon_modifiers(Board board, UnitID source, DeclaredWeapon declaration, ModifiedCharacteristic kind, RuleModifiers modifiers):
    ref unit = board[source]
    let bearer = declared_model_index(board, source, declaration)
    if bearer < 0:
        return
    if declaration.weapon.range() > 0:
        # Not a Shell Wasted, and what the Aquilan Shield adds to Salvus.
        if kind.value == ModifiedCharacteristic::attacks.value and unit_has_custodes_enhancement(unit, CustodesEnhancement::not_a_shell_wasted):
            modifiers.append(rule_modifier(ModifierOperation::add, 1))
        if kind.value == ModifiedCharacteristic::range.value and unit_shows_effect(unit, RuleEffectKind::katah_salvus) and custodes_unit_in(board, unit, CustodesDetachment::aquilan_shield):
            modifiers.append(rule_modifier(ModifierOperation::add, 6))
        return
    # Memento Moritoi and Avenge the Fallen.
    if model_has_custodes_enhancement(unit[bearer], CustodesEnhancement::memento_moritoi) and (kind.value == ModifiedCharacteristic::attacks.value or kind.value == ModifiedCharacteristic::strength.value or kind.value == ModifiedCharacteristic::damage.value):
        modifiers.append(rule_modifier(ModifierOperation::add, 1))
    if kind.value == ModifiedCharacteristic::attacks.value and !unit[bearer].has_keyword(Keyword::character) and unit_shows_effect(unit, RuleEffectKind::avenging):
        modifiers.append(rule_modifier(ModifierOperation::add, 2))

# Purgation Sweep: more attacks for Torrent weapons, by target.
fun custodes_extra_attacks(Board board, UnitID source, UnitID target, DeclaredWeapon declaration) -> Int:
    if !unit_shows_effect(board[source], RuleEffectKind::purgation_sweep) or !chosen_weapon_has_rule(board, target, declaration.current_target_rules, WeaponRuleKind::torrent):
        return 0
    return 1 + int(psyker_or_shocked(board[target]))

# Tip of the Talon: a stronger ranged attack on a unit within 9".
fun custodes_target_strength(Board board, UnitID source, UnitID target, DeclaredWeapon declaration) -> Int:
    return int(declaration.weapon.range() > 0 and unit_shows_effect(board[source], RuleEffectKind::talon_tip) and live_unit_distance(board[source], board[target]) <= 9.0)

# ---- attacks

# Honoured Interred is an aura of 6" of the dreadnought it was used on.
fun near_honoured_interred(Board board, Unit unit) -> Bool:
    if !unit.has_keyword(Keyword::adeptus_custodes):
        return false
    for index in range(board.units.size()):
        ref other = board[index]
        if other.owned_by_player1 == unit.owned_by_player1 and !other.off_battlefield and has_live_model(other) and unit_shows_effect(other, RuleEffectKind::honoured_interred) and live_unit_distance(unit, other) <= 6.0:
            return true
    return false

# Shield of Honour: an enemy model engaged with the unit is worse at every
# attack, unless all of them go to the unit.
fun shield_of_honour_ignored(Board board, UnitID source, Int bearer, UnitID target, Bool splits_targets) -> Bool:
    for index in range(board.units.size()):
        ref guard = board[index]
        if guard.owned_by_player1 == board[source].owned_by_player1 or guard.off_battlefield or !unit_shows_effect(guard, RuleEffectKind::shield_of_honour):
            continue
        if target.get() == index and !splits_targets:
            continue
        for member in range(guard.models.size()):
            if guard[member].is_alive() and board[source][bearer].is_engaged_with(guard[member]):
                return true
    return false

fun append_custodes_detachment_attack_effects(Board board, UnitID source, UnitID target, DeclaredWeapon weapon, AttackSequenceInfo info):
    ref unit = board[source]
    ref victim = board[target]
    let bearer = declared_model_index(board, source, weapon)
    let ranged = info.source.range() > 0
    let add_one = rule_modifier(ModifierOperation::add, 1)
    let take_one = rule_modifier(ModifierOperation::add, -1)
    # ---- the attacker: detachments
    if custodes_unit_in(board, unit, CustodesDetachment::emperors_chosen):
        info.reroll_one_hit = true
        info.reroll_one_wound = true
    if custodes_detachment_active(board, unit, CustodesDetachment::honoured_companions) and unit.has_keyword(Keyword::trusted_sentinel) and unit_in_any_objective_range(board, unit):
        info.reroll1_wounds = true
    if custodes_unit_in(board, unit, CustodesDetachment::might_of_the_moritoi) and unit.has_keyword(Keyword::dreadnought):
        info.reroll1_hits = info.reroll1_hits or custodes_below_starting_strength(unit)
        info.reroll1_wounds = info.reroll1_wounds or unit.is_below_half_strenght()
    if unit[bearer].has_keyword(Keyword::character) and unit[bearer].has_keyword(Keyword::adeptus_custodes) and unit_shows_effect(victim, RuleEffectKind::dreadful_foe):
        info.attack_wound_modifiers.append(add_one)
    # ---- the attacker: enhancements
    if model_has_custodes_enhancement(unit[bearer], CustodesEnhancement::bane_of_abominations) and custodes_character_monster_or_vehicle(victim):
        info.attack_wound_modifiers.append(add_one)
    if unit.has_charged and model_has_custodes_enhancement(unit[bearer], CustodesEnhancement::edge_of_the_blade):
        info.reroll1_hits = true
        info.reroll1_wounds = true
    if unit_has_custodes_enhancement(unit, CustodesEnhancement::oblivion_knight):
        info.attack_hit_modifiers.append(add_one)
        if psyker_or_shocked(victim):
            info.attack_wound_modifiers.append(add_one)
    # ---- the attacker: stratagems
    if ranged and unit_shows_effect(unit, RuleEffectKind::prime_target):
        info.reroll_one_hit = true
        info.reroll_one_wound = true
        info.reroll_one_damage = true
    if !ranged and unit_shows_effect(unit, RuleEffectKind::slayer_of_nightmares) and info.target_toughness.value > unit.get_unit_toughtness():
        info.attack_wound_modifiers.append(add_one)
    if near_honoured_interred(board, unit):
        info.reroll1_hits = true
    # ---- the target
    if !monster_or_vehicle(victim) and info.attack_strength() > victim.get_unit_toughtness() and unit_in_any_objective_range(board, victim):
        if (ranged and custodes_unit_in(board, victim, CustodesDetachment::aquilan_shield)) or (!ranged and custodes_unit_in(board, victim, CustodesDetachment::shadowkeepers)):
            info.attack_wound_modifiers.append(take_one)
    if unit_has_custodes_enhancement(victim, CustodesEnhancement::radiant_mantle):
        info.attack_hit_modifiers.append(take_one)
    if unit_shows_effect(victim, RuleEffectKind::golden_light):
        info.attack_hit_modifiers.append(take_one)
    if unit_effect_names(victim, RuleEffectKind::auramite_clad, unit.identity):
        info.ap_modifiers.append(add_one)
    if unit_effect_names(victim, RuleEffectKind::vigil_unending, unit.identity):
        info.damage_modifiers.append(rule_modifier(ModifierOperation::subtract, 1))
    if unit_shows_effect(victim, RuleEffectKind::psychaff):
        info.ap_modifiers.append(take_one)
    if !ranged and shield_of_honour_ignored(board, source, bearer, target, weapon.splits_targets):
        info.attack_hit_modifiers.append(take_one)
        info.attack_wound_modifiers.append(take_one)

# Flare Shields count against ranged attacks alone.
fun append_custodes_allocation_effects(Model model, AttackSequenceInfo attack, InvulnerableSavePermission permission):
    if attack.source.range() <= 0:
        return
    for effect in range(model.rule_effects.size()):
        if model.rule_effects[effect].kind.value == RuleEffectKind::flare_shields.value:
            permission.target = min(permission.target.value, 4)

# Genalchemic Warding and Augury Uplink are for their bearer alone.
fun custodes_model_feel_no_pain(Model model) -> Int:
    if model_has_custodes_enhancement(model, CustodesEnhancement::genalchemic_warding) or model_has_custodes_enhancement(model, CustodesEnhancement::augury_uplink):
        return 5
    return 7

# Duty unto Death: 3+ to stay until the unit has fought, 2+ for characters.
fun custodes_fight_death_threshold(Board board, Unit unit, Model model) -> Int:
    if unit.has_fought or model.state == ModelState::fight_on_death or !(board.timing.phase == BattlePhase::fight) or !unit_shows_effect(unit, RuleEffectKind::duty_unto_death):
        return 0
    return 3 - int(model.has_keyword(Keyword::character))

# ---- characteristics and objectives

# Inexorable ignores what slows the unit.
fun append_custodes_detachment_model_modifiers(Model model, ModifiedCharacteristic kind, RuleModifiers modifiers):
    if kind.value != ModifiedCharacteristic::movement.value:
        return
    for effect in range(model.rule_effects.size()):
        if model.rule_effects[effect].kind.value == RuleEffectKind::inexorable.value:
            drop_worsening_modifiers(modifiers)
            return

# Moritoi Ancients: +2 OC at starting strength.
fun custodes_objective_bonus(Board board, Model carrier, Bool player) -> Int:
    if !board.armies[int(player)].has_detachment(CustodesDetachment::might_of_the_moritoi) or !carrier.has_keyword(Keyword::adeptus_custodes) or !carrier.has_keyword(Keyword::dreadnought):
        return 0
    return 2 * int(carrier.is_alive() and carrier.suffered_wounds == 0)

# Rules of a detachment that are abilities or saves of its units, which the
# core reads without the battlefield: they are registered as passive rules.
fun register_custodes_detachment_passives(Board board, Unit unit):
    if unit.models.empty() or !unit.has_keyword(Keyword::adeptus_custodes):
        return
    if custodes_detachment_active(board, unit, CustodesDetachment::emissaries_imperatus):
        register_custodes_unit_effect(board, unit, CUSTODES_FIRST_RULE, RuleEffectKind::fights_first)
    if unit.has_keyword(Keyword::grav_assault) and custodes_detachment_active(board, unit, CustodesDetachment::grav_assault_force):
        register_custodes_unit_effect(board, unit, CUSTODES_FLARE_RULE, RuleEffectKind::flare_shields)

# Each component of an attached unit supplies the rule for as long as it lives.
fun register_custodes_unit_effect(Board board, Unit unit, Int rule, RuleEffectKind kind):
    for member in range(unit.models.size()):
        let instance : SourceInstance
        instance.rule = rule
        instance.label.value = SourceLabel::custodes_ability
        instance.source_unit = unit[member].original_unit
        if instance.source_unit.value == 0:
            instance.source_unit = unit.identity
        instance.owner = unit.owned_by_player1
        instance.own_unit_passive = true
        instance.offboard_allowed = true
        instance.requires_live_source = true
        instance.duration = SourceDuration::battle
        let grant : RuleEffectGrant
        grant.kind = kind
        grant.amount = 1
        instance.grant = grant
        if unit[member].is_alive() and !source_instance_registered(board, instance):
            register_source_instance(board, instance)

# ---- moving and charging

fun append_custodes_charge_effects(Board board, Unit unit, ChargeRollEffects effects):
    if custodes_unit_in(board, unit, CustodesDetachment::dread_host) or unit_shows_effect(unit, RuleEffectKind::combat_deployment):
        effects.reroll = true
    if unit_has_custodes_enhancement(unit, CustodesEnhancement::auric_eagle):
        effects.modifiers.append(rule_modifier(ModifierOperation::add, 1))
    if unit_shows_effect(unit, RuleEffectKind::emperors_fury):
        effects.modifiers.append(rule_modifier(ModifierOperation::add, 2))
    if unit_shows_effect(unit, RuleEffectKind::gravimetric):
        effects.modifiers.append(rule_modifier(ModifierOperation::subtract, 1))
    if unit_shows_effect(unit, RuleEffectKind::inexorable):
        drop_worsening_modifiers(effects.modifiers)

fun append_custodes_advance_effects(Unit unit, AdvanceRollEffects effects):
    if unit_has_custodes_enhancement(unit, CustodesEnhancement::auric_eagle):
        effects.modifiers.append(rule_modifier(ModifierOperation::add, 1))
    if unit_shows_effect(unit, RuleEffectKind::inexorable):
        drop_worsening_modifiers(effects.modifiers)

# What a fall-back or an advance does not prevent: Talon Sortie, Anti-gravitic
# Mobility, the stratagems for falling back, and Conservai for Emissaries.
fun append_custodes_move_permissions(Board board, Unit unit, MovementKind kind, SelectedMovePermissions permissions):
    let fallback = kind == MovementKind::ordered_retreat or kind == MovementKind::desperate_escape
    if fallback:
        permissions.charge = permissions.charge or custodes_unit_in(board, unit, CustodesDetachment::solar_watch) or unit_shows_effect(unit, RuleEffectKind::fall_back_charge)
        permissions.shoot = permissions.shoot or unit_has_custodes_enhancement(unit, CustodesEnhancement::anti_gravitic_mobility) or unit_shows_effect(unit, RuleEffectKind::fall_back_shoot)
    if (fallback or kind == MovementKind::advance) and unit_shows_effect(unit, RuleEffectKind::katah_conservai) and custodes_unit_in(board, unit, CustodesDetachment::emissaries_imperatus):
        permissions.start_action = true

# How far a unit moves when it piles in or consolidates: 3", 4" for the
# Unstoppable Destroyer, the roll of Lightning Wrath, and 2" less while it is
# engaged with a unit of the Dread Host that uses Dacatarai.
fun custodes_melee_move_limit(Board board, Unit unit, Bool consolidate) -> Int:
    let limit = 3
    if unit_has_custodes_enhancement(unit, CustodesEnhancement::unstoppable_destroyer):
        limit = 4
    if !consolidate:
        for index in range(unit.models.size()):
            for effect in range(unit[index].rule_effects.size()):
                if unit[index].rule_effects[effect].kind.value == RuleEffectKind::lightning_wrath.value:
                    limit = max(limit, unit[index].rule_effects[effect].amount.value)
    for enemy in range(board.units.size()):
        ref other = board[enemy]
        if other.owned_by_player1 != unit.owned_by_player1 and !other.off_battlefield and has_live_model(other) and unit_shows_effect(other, RuleEffectKind::katah_dacatarai) and custodes_unit_in(board, other, CustodesDetachment::dread_host) and other.is_engaged_with(unit):
            return max(0, limit - 2)
    return limit

# Consolidation modes open to a unit whatever its position: all of them for
# the Unstoppable Destroyer, the objective for Emperor's Domain.
fun custodes_free_consolidation(Unit unit, Bool objective) -> Bool:
    return unit_has_custodes_enhancement(unit, CustodesEnhancement::unstoppable_destroyer) or (objective and unit_shows_effect(unit, RuleEffectKind::emperors_domain))

# Golden Light of the Moiraides and Combat Deployment.
fun custodes_no_snap_shooting(Unit target) -> Bool:
    return unit_shows_effect(target, RuleEffectKind::golden_light) or unit_shows_effect(target, RuleEffectKind::combat_deployment)

# Arae-Shrike: enemies cannot arrive within 12" of the unit.
fun custodes_blocks_arrival(Board board, Unit candidate) -> Bool:
    for index in range(board.units.size()):
        ref guard = board[index]
        if guard.owned_by_player1 != candidate.owned_by_player1 and !guard.off_battlefield and unit_has_custodes_enhancement(guard, CustodesEnhancement::arae_shrike) and live_unit_distance(guard, candidate) <= 12.0:
            return true
    return false

# Lightning Descent: an ingress in the first Movement phase of the player.
fun custodes_first_round_ingress(Board board, Unit unit) -> Bool:
    return unit.owned_by_player1 == board.current_player and board.timing.phase == BattlePhase::movement and unit_has_custodes_enhancement(unit, CustodesEnhancement::lightning_descent)

# Creeping Dread: in the Battle-shock step of their player, enemies within 12"
# of a unit of sisters that are psykers or below starting strength.
fun creeping_dread(Board board, Unit unit) -> Bool:
    if unit.off_battlefield or !has_live_model(unit) or !(unit.has_keyword(Keyword::psyker) or custodes_below_starting_strength(unit)) or !board.armies[int(!unit.owned_by_player1)].has_detachment(CustodesDetachment::null_maiden_vigil):
        return false
    for index in range(board.units.size()):
        ref sisters = board[index]
        if sisters.owned_by_player1 != unit.owned_by_player1 and !sisters.off_battlefield and has_live_model(sisters) and sisters.has_keyword(Keyword::anathema_psykana) and live_unit_distance(sisters, unit) <= 12.0:
            return true
    return false
