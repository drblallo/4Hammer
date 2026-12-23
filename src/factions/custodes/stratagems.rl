import board
import source_effects
import attack_results
import charge_rules
import shooting_rules
import fight_rules
import factions.custodes.types
import factions.custodes.effects
import factions.custodes.enhancements
import factions.custodes.detachments

# The stratagems of the Custodes: who can use them, on which units, and when.
# Payment and the common limits are those of every stratagem (core p54).
# https://wahapedia.ru/wh40k11ed/factions/adeptus-custodes/

# ---- detachments and targets

# Three cards are printed in two detachments.
fun custodes_card_in(Stratagem card, CustodesDetachment detachment) -> Bool:
    if detachment == CustodesDetachment::guardians_of_the_throne:
        return card == Stratagem::custodes_shield_of_honour or card == Stratagem::custodes_superhuman_focus or card == Stratagem::custodes_in_auramite_clad or card == Stratagem::custodes_prime_target or card == Stratagem::custodes_unlimited_endurance or card == Stratagem::custodes_swift_as_the_eagle
    if detachment == CustodesDetachment::aquilan_shield:
        return card == Stratagem::custodes_manoeuvre_and_fire or card == Stratagem::custodes_tip_of_the_talon or card == Stratagem::custodes_rapid_reactions
    if detachment == CustodesDetachment::dread_host:
        return card == Stratagem::custodes_lightning_wrath or card == Stratagem::custodes_golden_light or card == Stratagem::custodes_preternatural_rapidity
    if detachment == CustodesDetachment::emperors_chosen:
        return card == Stratagem::custodes_in_auramite_clad or card == Stratagem::custodes_superhuman_focus or card == Stratagem::custodes_impenetrable_bastion
    if detachment == CustodesDetachment::emissaries_imperatus:
        return card == Stratagem::custodes_bearers_of_his_light or card == Stratagem::custodes_slayers_of_nightmares or card == Stratagem::custodes_selfless_service
    if detachment == CustodesDetachment::shadowkeepers:
        return card == Stratagem::custodes_grim_responsibility or card == Stratagem::custodes_no_escape or card == Stratagem::custodes_indomitable_guardians
    if detachment == CustodesDetachment::solar_watch:
        return card == Stratagem::custodes_inexorable or card == Stratagem::custodes_at_spears_length or card == Stratagem::custodes_gravimetric_grenade
    if detachment == CustodesDetachment::honoured_companions:
        return card == Stratagem::custodes_emperors_domain or card == Stratagem::custodes_avenge_the_fallen or card == Stratagem::custodes_swift_as_the_eagle
    if detachment == CustodesDetachment::auric_champions:
        return card == Stratagem::custodes_gilded_champion or card == Stratagem::custodes_duty_unto_death
    if detachment == CustodesDetachment::lions_of_the_emperor:
        return card == Stratagem::custodes_vigil_unending or card == Stratagem::custodes_unleash_the_lions or card == Stratagem::custodes_fury_of_the_emperor
    if detachment == CustodesDetachment::might_of_the_moritoi:
        return card == Stratagem::custodes_honoured_interred or card == Stratagem::custodes_unceasing_onslaught or card == Stratagem::custodes_unstoppable_momentum
    if detachment == CustodesDetachment::grav_assault_force:
        return card == Stratagem::custodes_victory_before_death or card == Stratagem::custodes_advanced_stabilisers or card == Stratagem::custodes_inevitable_annihilation
    if detachment == CustodesDetachment::null_maiden_vigil:
        return card == Stratagem::custodes_anathema_blademastery or card == Stratagem::custodes_psychaff_volley or card == Stratagem::custodes_purgation_sweep
    return false

fun custodes_stratagem_selected(Board board, Bool player, Stratagem card) -> Bool:
    if !card.is_custodes_card():
        return true
    ref army = board.armies[int(player)]
    if army.faction != ArmyFaction::adeptus_custodes:
        return false
    for index in range(army.custodes_detachments.size()):
        if custodes_card_in(card, army.custodes_detachments[index]):
            return true
    return false

# The "TARGET" of each card, which is always a unit of its player.
fun custodes_stratagem_target_allowed(Bool player, Stratagem card, Unit target) -> Bool:
    if !card.is_custodes_card():
        return true
    if target.owned_by_player1 != player:
        return false
    if card == Stratagem::custodes_anathema_blademastery:
        return unit_matches_datasheet(target, CustodesDatasheet::vigilator_squad)
    if card == Stratagem::custodes_psychaff_volley:
        return unit_matches_datasheet(target, CustodesDatasheet::prosecutor_squad)
    if card == Stratagem::custodes_purgation_sweep:
        return unit_matches_datasheet(target, CustodesDatasheet::witchseeker_squad)
    if card == Stratagem::custodes_swift_as_the_eagle or card == Stratagem::custodes_emperors_domain or card == Stratagem::custodes_avenge_the_fallen:
        return target.has_keyword(Keyword::trusted_sentinel)
    if card == Stratagem::custodes_advanced_stabilisers or card == Stratagem::custodes_inevitable_annihilation or card == Stratagem::custodes_victory_before_death:
        return target.has_keyword(Keyword::grav_assault)
    if !target.has_keyword(Keyword::adeptus_custodes):
        return false
    if card == Stratagem::custodes_honoured_interred or card == Stratagem::custodes_unceasing_onslaught or card == Stratagem::custodes_unstoppable_momentum:
        return target.has_keyword(Keyword::dreadnought)
    if card == Stratagem::custodes_vigil_unending or card == Stratagem::custodes_unleash_the_lions or card == Stratagem::custodes_fury_of_the_emperor:
        return target.has_keyword(Keyword::terminator)
    if card == Stratagem::custodes_rapid_reactions or card == Stratagem::custodes_grim_responsibility or card == Stratagem::custodes_no_escape:
        return target.has_keyword(Keyword::infantry)
    if card == Stratagem::custodes_shield_of_honour:
        return target.has_keyword(Keyword::infantry) or target.has_keyword(Keyword::mounted)
    if card == Stratagem::custodes_gilded_champion:
        return target.has_keyword(Keyword::character)
    if card == Stratagem::custodes_in_auramite_clad:
        return !unit_matches_datasheet(target, CustodesDatasheet::custodian_wardens)
    if card == Stratagem::custodes_impenetrable_bastion:
        return !monster_or_vehicle(target)
    return true

# Whether the player of a unit can pay for a card on it now.
fun custodes_card_payable(Board board, UnitID source, Stratagem card) -> Bool:
    return card.is_custodes_card() and custodes_on_table(board, source) and board.can_target_strat(board[source].owned_by_player1, card, board[source])

fun pay_custodes_card(Board board, UnitID source, Stratagem card):
    board.commit_stratagem(board[source].owned_by_player1, card, board[source])

# ---- cards used on a unit at one of its steps

# `other` is the attacker when the unit is targeted.
fun custodes_card_valid(Board board, UnitID source, Stratagem card, CustodesMoment moment, UnitID other) -> Bool:
    if !custodes_card_payable(board, source, card):
        return false
    ref unit = board[source]
    let own = unit.owned_by_player1 == board.current_player
    let own_move = own and board.timing.phase == BattlePhase::movement
    let own_shooting = own and board.timing.phase == BattlePhase::shooting
    let fighting = board.timing.phase == BattlePhase::fight
    if moment == CustodesMoment::move_selected:
        return own_move and (card == Stratagem::custodes_inexorable or card == Stratagem::custodes_unstoppable_momentum)
    if moment == CustodesMoment::fall_back_selected:
        return own_move and (card == Stratagem::custodes_manoeuvre_and_fire or card == Stratagem::custodes_at_spears_length)
    if moment == CustodesMoment::advance_ended:
        return own_move and (card == Stratagem::custodes_unlimited_endurance or card == Stratagem::custodes_preternatural_rapidity or card == Stratagem::custodes_unceasing_onslaught)
    if moment == CustodesMoment::arrived:
        return own_move and card == Stratagem::custodes_golden_light
    if moment == CustodesMoment::charge_declared:
        if !own or !(board.timing.phase == BattlePhase::charge):
            return false
        return card == Stratagem::custodes_unstoppable_momentum or (card == Stratagem::custodes_fury_of_the_emperor and unit.history.ingress_turn == board.turn_serial.value + 1)
    if moment == CustodesMoment::shot_selected:
        # A unit is the target of one card in a phase: one that needs Advanced
        # Stabilisers to shoot cannot spend it on another.
        if !(card == Stratagem::custodes_advanced_stabilisers) and !can_shoot_without_cards(board, source):
            return false
        return own_shooting and (card == Stratagem::custodes_prime_target or card == Stratagem::custodes_tip_of_the_talon or card == Stratagem::custodes_purgation_sweep or card == Stratagem::custodes_advanced_stabilisers or card == Stratagem::custodes_inevitable_annihilation)
    if moment == CustodesMoment::fight_selected:
        if card == Stratagem::custodes_avenge_the_fallen:
            return fighting and custodes_below_starting_strength(unit)
        return fighting and (card == Stratagem::custodes_bearers_of_his_light or card == Stratagem::custodes_slayers_of_nightmares or card == Stratagem::custodes_grim_responsibility or card == Stratagem::custodes_anathema_blademastery)
    if moment == CustodesMoment::pile_in_selected:
        return fighting and card == Stratagem::custodes_lightning_wrath
    if moment == CustodesMoment::consolidation_selected:
        return fighting and card == Stratagem::custodes_emperors_domain
    if other.get() >= board.units.size() or board[other].owned_by_player1 == unit.owned_by_player1:
        return false
    if card == Stratagem::custodes_duty_unto_death:
        return fighting
    return (fighting or (!own and board.timing.phase == BattlePhase::shooting)) and (card == Stratagem::custodes_in_auramite_clad or card == Stratagem::custodes_vigil_unending)

fun custodes_card_available(Board board, UnitID source, CustodesMoment moment, UnitID other) -> Bool:
    if source.get() >= board.units.size() or board.armies[int(board[source].owned_by_player1)].faction != ArmyFaction::adeptus_custodes:
        return false
    let card : Stratagem
    for index in range(max(card) + 1):
        card.value = index
        if card.is_custodes_card() and custodes_card_valid(board, source, card, moment, other):
            return true
    return false

# A unit that advanced can be selected to shoot for the sake of Advanced
# Stabilisers, which it then has to use.
fun custodes_stabilisers_open(Board board, UnitID source) -> Bool:
    let no_other : UnitID
    return custodes_card_valid(board, source, Stratagem::custodes_advanced_stabilisers, CustodesMoment::shot_selected, no_other)

fun can_shoot_without_cards(Board board, UnitID source) -> Bool:
    let kind : ShootingKind
    for index in range(max(kind) + 1):
        kind.value = index
        if shooting_kind_valid(board, source, kind):
            return true
    return false

fun custodes_may_finish_cards(Board board, UnitID source, CustodesMoment moment) -> Bool:
    return !(moment == CustodesMoment::shot_selected) or can_shoot_without_cards(board, source)

# Effects that last until a given enemy has attacked name that enemy.
fun grant_custodes_card(Board board, UnitID source, UnitID target, Stratagem card, RuleEffectKind kind, Int amount, SourceDuration duration, EntityIdentity named):
    let grant : RuleEffectGrant
    grant.kind = kind
    grant.amount = amount
    grant.associated_unit = named
    let payload : SourceGrant
    payload = grant
    grant_custodes_payload(board, living_component(board[source]), board[source].owned_by_player1, board[target].identity, 300 + card.value, payload, duration)

# The effect of a card that only changes the unit it is used on.
fun apply_custodes_card(Board board, UnitID source, Stratagem card, UnitID other):
    let nobody : EntityIdentity
    let kind : RuleEffectKind
    let duration = SourceDuration::phase
    if card == Stratagem::custodes_preternatural_rapidity or card == Stratagem::custodes_unlimited_endurance or card == Stratagem::custodes_unceasing_onslaught:
        board[source].history.advance_allows_charge = true
        board[source].can_charge = true
        if card == Stratagem::custodes_preternatural_rapidity:
            return
        kind = RuleEffectKind::unlimited_endurance
        duration = SourceDuration::turn
    if card == Stratagem::custodes_advanced_stabilisers:
        kind = RuleEffectKind::unlimited_endurance
    if card == Stratagem::custodes_prime_target:
        kind = RuleEffectKind::prime_target
    if card == Stratagem::custodes_tip_of_the_talon:
        kind = RuleEffectKind::talon_tip
    if card == Stratagem::custodes_manoeuvre_and_fire:
        grant_custodes_card(board, source, source, card, RuleEffectKind::fall_back_charge, 1, duration, nobody)
        kind = RuleEffectKind::fall_back_shoot
    if card == Stratagem::custodes_at_spears_length:
        kind = RuleEffectKind::fall_back_shoot
    if card == Stratagem::custodes_golden_light:
        kind = RuleEffectKind::golden_light
        duration = SourceDuration::next_own_turn
    if card == Stratagem::custodes_bearers_of_his_light:
        kind = RuleEffectKind::sure_strikes
    if card == Stratagem::custodes_slayers_of_nightmares:
        kind = RuleEffectKind::slayer_of_nightmares
    if card == Stratagem::custodes_grim_responsibility:
        kind = RuleEffectKind::grim_responsibility
    if card == Stratagem::custodes_inexorable:
        kind = RuleEffectKind::inexorable
        duration = SourceDuration::turn
    if card == Stratagem::custodes_emperors_domain:
        kind = RuleEffectKind::emperors_domain
    if card == Stratagem::custodes_avenge_the_fallen:
        kind = RuleEffectKind::avenging
    if card == Stratagem::custodes_duty_unto_death:
        kind = RuleEffectKind::duty_unto_death
    if card == Stratagem::custodes_fury_of_the_emperor:
        kind = RuleEffectKind::emperors_fury
    if card == Stratagem::custodes_unstoppable_momentum:
        kind = RuleEffectKind::mobile
    if card == Stratagem::custodes_inevitable_annihilation:
        kind = RuleEffectKind::inevitable_annihilation
    if card == Stratagem::custodes_purgation_sweep:
        kind = RuleEffectKind::purgation_sweep
    if card == Stratagem::custodes_in_auramite_clad or card == Stratagem::custodes_vigil_unending:
        kind = RuleEffectKind::auramite_clad
        if card == Stratagem::custodes_vigil_unending:
            kind = RuleEffectKind::vigil_unending
        nobody = board[other].identity
    assert(kind.value > 0, "this stratagem has no effect on its unit")
    grant_custodes_card(board, source, source, card, kind, 1, duration, nobody)

# Asks the player of a unit which cards to use on it at this moment.
act custodes_card_menu(ctx Board board, frm UnitID card_source, frm CustodesMoment moment, frm UnitID card_other) -> CustodesCardMenu:
    frm menu_owner = board.current_decision_maker
    while custodes_card_available(board, card_source, moment, card_other):
        board.current_decision_maker = board[card_source].owned_by_player1
        actions:
            act finish_custodes_cards() {custodes_may_finish_cards(board, card_source, moment)}
                break
            act use_custodes_card(frm Stratagem custodes_card) {custodes_card_valid(board, card_source, custodes_card, moment, card_other)}
                pay_custodes_card(board, card_source, custodes_card)
                if custodes_card == Stratagem::custodes_lightning_wrath:
                    act roll(Dice wrath_roll)
                    let wrath_named : EntityIdentity
                    grant_custodes_card(board, card_source, card_source, custodes_card, RuleEffectKind::lightning_wrath, (wrath_roll.value + 1) / 2 + 3, SourceDuration::phase, wrath_named)
                else if custodes_card == Stratagem::custodes_anathema_blademastery:
                    act choose_martial_mastery(CustodesMastery mastery)
                    grant_custodes_mastery(board, card_source, mastery, 300 + custodes_card.value)
                else:
                    apply_custodes_card(board, card_source, custodes_card, card_other)
    board.current_decision_maker = menu_owner

# Martial Mastery and Anathema Blademastery, for the melee attacks of a fight.
fun grant_custodes_mastery(Board board, UnitID source, CustodesMastery mastery, Int rule):
    let kind = RuleEffectKind::custodes_sustained
    if mastery == CustodesMastery::lethal_hits:
        kind = RuleEffectKind::custodes_lethal
    grant_custodes_effect(board, board[source], board[source], rule, kind, 1, SourceDuration::phase)

# ---- answers to a move of an enemy, in the Movement phase of its player

fun custodes_answer_valid(Board board, UnitID mover, Stratagem card, UnitID id) -> Bool:
    if !(board.timing.phase == BattlePhase::movement) or !custodes_on_table(board, mover) or board[mover].owned_by_player1 != board.current_player or !custodes_card_payable(board, id, card) or board[id].owned_by_player1 == board.current_player or board.is_in_melee(board[id]):
        return false
    ref unit = board[id]
    ref moved = board[mover]
    if card == Stratagem::custodes_swift_as_the_eagle:
        return live_unit_distance(unit, moved) <= 8.0
    let kind = moved.history.move_kind
    if !(kind == MovementKind::ordered_retreat or kind == MovementKind::desperate_escape):
        return false
    if card == Stratagem::custodes_no_escape:
        return live_unit_distance(unit, moved) <= 6.0 and charge_source_valid(board, id, unit.owned_by_player1)
    if !(card == Stratagem::custodes_rapid_reactions) or !shooting_kind_valid(board, id, ShootingKind::normal):
        return false
    for index in range(unit.history.phase_start_engagements.size()):
        if unit.history.phase_start_engagements[index] == moved.identity:
            return true
    return false

fun custodes_answer_card_valid(Board board, UnitID mover, Stratagem card) -> Bool:
    if !card.is_custodes_card():
        return false
    let id : UnitID
    for index in range(board.units.size()):
        id = index
        if custodes_answer_valid(board, mover, card, id):
            return true
    return false

fun custodes_answer_available(Board board, UnitID mover) -> Bool:
    if board.armies[int(!board.current_player)].faction != ArmyFaction::adeptus_custodes:
        return false
    return custodes_answer_card_valid(board, mover, Stratagem::custodes_swift_as_the_eagle) or custodes_answer_card_valid(board, mover, Stratagem::custodes_rapid_reactions) or custodes_answer_card_valid(board, mover, Stratagem::custodes_no_escape)

act custodes_after_move(ctx Board board, frm UnitID mover) -> CustodesAfterMove:
    frm answering_owner = board.current_decision_maker
    if board[mover].history.move_kind == MovementKind::advance:
        board.shared_actions.custodes_card_menu = custodes_card_menu(board, mover, CustodesMoment::advance_ended, mover)
        subaction*(board) board.shared_actions.custodes_card_menu
    while custodes_answer_available(board, mover):
        board.current_decision_maker = !board.current_player
        actions:
            act finish_custodes_cards()
                break
            act answer_with_card(frm Stratagem custodes_card) {custodes_answer_card_valid(board, mover, custodes_card)}
                act choose_card_unit(frm UnitID card_unit) {custodes_answer_valid(board, mover, custodes_card, card_unit)}
                pay_custodes_card(board, card_unit, custodes_card)
                if custodes_card == Stratagem::custodes_swift_as_the_eagle:
                    act roll(Dice eagle_roll)
                    frm eagle_limit : StatModifier
                    eagle_limit = (eagle_roll.value + 1) / 2 + 3
                    board.shared_actions.granted_move = reactive_move(board, card_unit, eagle_limit, false)
                    subaction*(board) board.shared_actions.granted_move
                else if custodes_card == Stratagem::custodes_no_escape:
                    board.shared_actions.charge = charge(board, card_unit, ChargeKind::fleeing_only)
                    subaction*(board) board.shared_actions.charge
                else:
                    frm allowed_before = board.forced_attack_target
                    board.forced_attack_target = board[mover].identity
                    board[card_unit].shooting_kind = ShootingKind::normal
                    board.shared_actions.attack_with_reactions = attack_with_reactions(board, card_unit, mover, false, false)
                    subaction*(board) board.shared_actions.attack_with_reactions
                    board.forced_attack_target = allowed_before
    board.current_decision_maker = answering_owner

# ---- when the unit is targeted

# Eagle's Eye: once per battle, the bearer has a 3+ invulnerable save. The
# engine asks when its unit is targeted, and the save lasts for the phase.
fun eagles_eye_available(Board board, UnitID target) -> Bool:
    return custodes_on_table(board, target) and unit_has_custodes_enhancement(board[target], CustodesEnhancement::eagles_eye) and source_usage_available(board, custodes_usage(board[target], CUSTODES_ENHANCEMENT_RULE + CustodesEnhancement::eagles_eye.value, SourceUseScope::army, source_use_limits(0, 0, 0, 1)))

fun custodes_bearer(Unit unit, CustodesEnhancement option) -> Int:
    for member in range(unit.models.size()):
        if unit[member].is_alive() and unit[member].custodes_enhancement == option:
            return member
    return -1

act custodes_attack_targeted(ctx Board board, frm UnitID source, frm UnitID target) -> CustodesAttackTargeted:
    frm targeted_owner = board.current_decision_maker
    if eagles_eye_available(board, target) and custodes_bearer(board[target], CustodesEnhancement::eagles_eye) >= 0:
        board.current_decision_maker = board[target].owned_by_player1
        act use_eagles_eye(Bool eagles_eye)
        if eagles_eye:
            let eye_rule = CUSTODES_ENHANCEMENT_RULE + CustodesEnhancement::eagles_eye.value
            commit_source_usage(board, custodes_usage(board[target], eye_rule, SourceUseScope::army, source_use_limits(0, 0, 0, 1)))
            grant_custodes_model_save(board, board[target], custodes_bearer(board[target], CustodesEnhancement::eagles_eye), eye_rule)
        board.current_decision_maker = targeted_owner
    board.shared_actions.custodes_card_menu = custodes_card_menu(board, target, CustodesMoment::targeted, source)
    subaction*(board) board.shared_actions.custodes_card_menu

# ---- destruction

# Victory Before Death secures an objective that the destroyed unit held and
# that no enemy but Aircraft is near.
fun victory_objective_valid(Board board, Unit unit, Model casualty, Int objective) -> Bool:
    if objective < 0 or objective >= board.objective_count() or board.get_objective_controller(objective) != unit.owner_id():
        return false
    let definition = board.objective_range_definition(objective)
    if !board.model_in_objective_range(casualty, definition):
        return false
    for index in range(board.units.size()):
        ref enemy = board[index]
        if enemy.owned_by_player1 == unit.owned_by_player1 or enemy.off_battlefield or enemy.has_keyword(Keyword::aircraft):
            continue
        for member in range(enemy.models.size()):
            if enemy[member].is_alive() and board.model_in_objective_range(enemy[member], definition):
                return false
    return true

fun victory_before_death_available(Board board, Unit unit, Model casualty) -> Bool:
    if !unit.has_keyword(Keyword::grav_assault) or !board.can_target_strat(unit.owned_by_player1, Stratagem::custodes_victory_before_death, unit):
        return false
    for objective in range(board.objective_count()):
        if victory_objective_valid(board, unit, casualty, objective):
            return true
    return false

act custodes_unit_destroyed(ctx Board board, ctx Model casualty, frm PendingDestruction event) -> CustodesUnitDestroyed:
    if event.bank.value != SourceBank::battlefield.value or !victory_before_death_available(board, board[event.unit], casualty):
        return
    frm victory_owner = board.current_decision_maker
    board.current_decision_maker = board[event.unit].owned_by_player1
    actions:
        act decline_victory_before_death()
        act victory_before_death(ObjectiveIndex objective) {victory_objective_valid(board, board[event.unit], casualty, objective.value)}
            board.commit_stratagem(board[event.unit].owned_by_player1, Stratagem::custodes_victory_before_death, board[event.unit])
            board.grant_secured_objective(objective.value, board[event.unit].owned_by_player1)
    board.current_decision_maker = victory_owner

# ---- Indomitable Guardians, next to the core's Counteroffensive

fun indomitable_guardians_valid(Board board, Bool player, UnitID id) -> Bool:
    return player != board.current_player and board.timing.phase == BattlePhase::fight and custodes_card_payable(board, id, Stratagem::custodes_indomitable_guardians) and board[id].owned_by_player1 == player and fight_unit_eligible(board, id) and unit_in_any_objective_range(board, board[id])

# ---- Unleash the Lions

fun unleash_lions_valid(Board board, UnitID id) -> Bool:
    if !custodes_card_payable(board, id, Stratagem::custodes_unleash_the_lions):
        return false
    let models = board[id].models.size()
    return models >= 2 and live_attachment_strength(board[id]) == models and board.units.size() + models - 1 < MAX_UNIT_COUNT

# The rules of a component of an attached unit become those of the unit that
# its last model forms.
fun stand_as_component(Unit unit, EntityIdentity origin):
    for index in range(unit.attached_units.size()):
        ref component = unit.attached_units[index]
        if component.identity == origin:
            unit.name = component.name
            unit.unit_abilities = component.abilities
            unit.roster_datasheet = component.datasheet
            unit.attachment_role = component.role
            unit.psyker_level = component.psyker_level
            break
    unit.attached_units.clear()

# Every model but one leaves to form a unit of its own. A character stays
# when the unit is attached, else the first model does.
fun unleash_lions(Board board, UnitID id):
    let stays = 0
    if !board[id].attached_units.empty():
        while !board[id][stays].has_keyword(Keyword::character):
            stays = stays + 1
    let kept = board[id][stays].identity
    while board[id].models.size() > 1:
        let leaves = board[id].models.size() - 1
        if board[id][leaves].identity == kept:
            leaves = leaves - 1
        let lion : Unit
        lion = board[id]
        let model = lion[leaves]
        # Lasting effects stay with the unit that keeps its place.
        strip_temporary_model_grants(model)
        lion.models.clear()
        lion.destroyed_models.value.clear()
        lion.identity = 0
        stand_as_component(lion, model.original_unit)
        lion.models.append(model)
        lion.history.stratagem_targeted_by_player[0] = false
        lion.history.stratagem_targeted_by_player[1] = false
        board.identify_unit(lion)
        lion[0].original_unit = lion.identity
        lion.capture_starting_strength()
        copy_battle_uses(board, board[id].identity, lion.identity)
        board.units.append(lion)
        board[id].models.erase(leaves)
    stand_as_component(board[id], board[id][0].original_unit)
    board[id][0].original_unit = board[id].identity
    board[id].destroyed_models.value.clear()
    board[id].capture_starting_strength()

# "Once per battle" abilities that were used stay used in the new units.
fun copy_battle_uses(Board board, EntityIdentity origin, EntityIdentity copy):
    let count = board.source_uses.size()
    for index in range(count):
        if board.source_uses[index].subject == origin and board.source_uses[index].scope.value == SourceUseScope::unit.value:
            let record = board.source_uses[index]
            record.subject = copy
            board.source_uses.append(record)

# ---- Gilded Champion

# Unit rules of characters that are used once per battle.
fun champion_ability_rule(Int index) -> Int:
    return [CUSTODES_SWEEPING_RULE, CUSTODES_SURGE_RULE, CUSTODES_SHUNTER_RULE, CUSTODES_HERO_RULE][index]

fun champion_use(Board board, Unit unit, Int rule) -> Int:
    for index in range(board.source_uses.size()):
        ref record = board.source_uses[index]
        if record.rule.value == rule and record.owner == unit.owned_by_player1 and record.subject == unit.identity and record.phase_stamp.value == board.phase_serial.value and record.battle_uses.value > 0:
            return index
    return -1

fun gilded_champion_valid(Board board, UnitID id) -> Bool:
    if !custodes_card_payable(board, id, Stratagem::custodes_gilded_champion) or !custodes_unused_this_battle(board, board[id], 300 + Stratagem::custodes_gilded_champion.value):
        return false
    for index in range(4):
        if champion_use(board, board[id], champion_ability_rule(index)) >= 0:
            return true
    return false

# The ability is given back; its use in this phase still stands.
fun give_back_champion_ability(Board board, UnitID id):
    spend_custodes_battle_use(board, board[id], 300 + Stratagem::custodes_gilded_champion.value)
    for index in range(4):
        let used = champion_use(board, board[id], champion_ability_rule(index))
        if used >= 0:
            board.source_uses[used].battle_uses = board.source_uses[used].battle_uses - 1
            return
