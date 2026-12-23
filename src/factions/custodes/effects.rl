import board
import rule_effects
import source_effects
import factions.custodes.types

# A lasting effect of a Custodes ability on one unit (appendix 01.02.02).
# Each rule of a player keeps one source, moved to the unit that uses it, so
# that an army of many units does not fill the table of sources.
fun grant_custodes_payload(Board board, EntityIdentity source, Bool owner, EntityIdentity target, Int rule, SourceGrant payload, SourceDuration duration):
    let found = -1
    for index in range(board.source_instances.size()):
        if board.source_instances[index].rule.value == rule and board.source_instances[index].owner == owner:
            found = index
    if found < 0:
        let instance : SourceInstance
        instance.rule = rule
        instance.label.value = SourceLabel::custodes_ability
        instance.source_unit = source
        instance.owner = owner
        instance.recipient = SourceTarget::target_unit
        instance.duration = duration
        instance.offboard_allowed = true
        instance.allow_retained_source = true
        instance.grant = payload
        let handle = register_source_instance(board, instance)
        found = handle.value
    else:
        board.source_instances[found].source_unit = source
        board.source_instances[found].grant = payload
        board.source_instances[found].duration = duration
    commit_source_effect_to_unit(board, board.source_instances[found], found, target)

# The same for an effect that is only present or absent.
fun grant_custodes_effect(Board board, Unit source, Unit target, Int rule, RuleEffectKind kind, Int amount, SourceDuration duration):
    let grant : RuleEffectGrant
    grant.kind = kind
    grant.amount = amount
    let payload : SourceGrant
    payload = grant
    grant_custodes_payload(board, living_component(source), source.owned_by_player1, target.identity, rule, payload, duration)

# Whether an effect is on a unit, for the core's questions that only pass the
# unit. Expired effects leave their models, so presence is enough.
fun unit_shows_effect(Unit unit, RuleEffectKind kind) -> Bool:
    for index in range(unit.models.size()):
        for effect in range(unit[index].rule_effects.size()):
            if unit[index].rule_effects[effect].kind.value == kind.value:
                return true
    return false

# "Once per battle", "once per phase" and so on, of one unit or of the army.
fun custodes_usage(Unit unit, Int rule, SourceUseScope scope, SourceUseLimits limits) -> SourceInstance:
    return make_source_usage(unit.owned_by_player1, rule, unit.identity, invalid_custodes_model(), scope, limits)

# These uses belong to units, never to a model.
fun invalid_custodes_model() -> EntityIdentity:
    let none : EntityIdentity
    return none

# Gilded Champion gives such a use back, but not for the same phase.
fun custodes_unused_this_battle(Board board, Unit unit, Int rule) -> Bool:
    return source_usage_available(board, custodes_usage(unit, rule, SourceUseScope::unit, source_use_limits(1, 0, 0, 1)))

fun spend_custodes_battle_use(Board board, Unit unit, Int rule):
    commit_source_usage(board, custodes_usage(unit, rule, SourceUseScope::unit, source_use_limits(1, 0, 0, 1)))

fun custodes_unused_this_phase(Board board, Unit unit, Int rule) -> Bool:
    return source_usage_available(board, custodes_usage(unit, rule, SourceUseScope::unit, source_use_limits(1, 0, 0, 0)))

fun spend_custodes_phase_use(Board board, Unit unit, Int rule):
    commit_source_usage(board, custodes_usage(unit, rule, SourceUseScope::unit, source_use_limits(1, 0, 0, 0)))

# Abilities that the site says exclude MONSTER/VEHICLE units.
fun monster_or_vehicle(Unit unit) -> Bool:
    return unit.has_keyword(Keyword::monster) or unit.has_keyword(Keyword::vehicle)

# A unit of the player that is on the battlefield with models left.
fun custodes_on_table(Board board, UnitID id) -> Bool:
    return id.get() < board.units.size() and !board[id].off_battlefield and has_live_model(board[id])

# A 3+ invulnerable save for one model of a unit, until the end of the phase.
fun grant_custodes_model_save(Board board, Unit unit, Int member, Int rule):
    let instance : SourceInstance
    instance.rule = rule
    instance.label.value = SourceLabel::custodes_ability
    instance.source_unit = unit.identity
    instance.source_model = unit[member].identity
    instance.owner = unit.owned_by_player1
    instance.recipient = SourceTarget::source_model
    instance.duration = SourceDuration::phase
    instance.offboard_allowed = true
    instance.allow_retained_source = true
    let grant : RuleEffectGrant
    grant.kind = RuleEffectKind::invulnerable_save
    grant.amount = 3
    instance.grant = grant
    let handle = register_source_instance(board, instance)
    commit_source_effect_to_unit(board, board.source_instances[handle.value], handle.value, unit.identity)
