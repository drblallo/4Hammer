import factions.orks.movement
import factions.orks.psychic
import factions.orks.queries
import factions.orks.recovery
import factions.orks.transports
import factions.custodes.detachments
import factions.custodes.movement
import factions.custodes.stratagems

# Calculation/event-specific contracts for any army implementation. Queries
# are pure; appenders mutate only their initialized output. Actions borrow
# original contexts, finish accepted work atomically and restore controller
# ownership. Core owns common mechanics, sequencing and frame lifetime.
# See README.md and doc/army-api.md; named rule citations belong in adapters.

# Return permission for required_disembark_mode to offer Assault rather than
# Rapid after the carrier's qualifying Normal/Ingress move. The passenger may
# decline Assault; core applies that mode's exit/charge rules. False grants no
# mode exception and does not prohibit ordinary disembarkation.
fun faction_assault_disembark(Board board, Unit carrier_unit) -> Bool:
    return orks_assault_disembark(board, carrier_unit) or custodes_assault_disembark(carrier_unit)

# Whether the passengers of this carrier can leave it after its advance, set
# up within 3" and without charging in this turn. Pure; the core checks the
# phase, the placement and that they did not embark in this phase.
fun faction_shock_disembark(Unit carrier_unit) -> Bool:
    return custodes_shock_disembark(carrier_unit)

# Return an absolute Scouts allowance in inches, or a negative value to use
# core's printed-distance calculation. Nonnegative values replace that result;
# zero gives no Scouts movement. Check conditions/duplicate-value compatibility
# of the override here; core still validates placement and prebattle timing.
fun faction_scouts_override(Unit unit) -> Int:
    return orks_scouts_override(unit)

# Called by record_move after a movement kind is committed, never merely for
# staging/legality discovery. Record mode-specific restrictions/grants on this
# battlefield source with their required lifetimes. Preserve common history
# already recorded by core; unsupported kinds are a no-op.
fun on_move_committed(Board board, UnitID id, MovementKind kind):
    orks_record_move_effects(board, id, kind)

# Report additional permission to select this special movement kind for unit.
# Return false for unsupported/inapplicable kinds. Core still checks ordinary
# battlefield eligibility and geometry; returning true must not roll distance,
# consume use or commit any movement effects.
fun faction_special_move_available(Board board, Unit unit, MovementKind kind) -> Bool:
    return orks_special_move_available(board, unit, kind)

# Adjust traversal policy after core initializes the movement-kind defaults
# and before common Walker/flight processing. Mutate policy only, for the given
# unit/kind; later core processing may override it. Do not grant a keyword,
# change positions or waive endpoint validation as a side effect.
fun faction_prepare_movement_policy(Unit unit, MovementKind kind, MovementGeometryPolicy policy):
    orks_prepare_movement_policy(unit, kind, policy)
    custodes_finish_movement_policy(unit, kind, policy)

# Apply final kind-specific traversal overrides after common movement policy
# and the prepare hook. Mutate only policy; no applicable override is a no-op.
# This changes path traversal/cost, not final overlap, board boundaries,
# engagement or coherency checks enforced by placement.
fun faction_finish_movement_policy(MovementKind kind, MovementGeometryPolicy policy):
    orks_finish_movement_policy(kind, policy)

# Record extension consequences of selecting kind on the battlefield source:
# capture action/shooting/charge waivers in selection history and install any
# selection-triggered grants. Called before placement, including fallback
# reaction handling; it must not record a completed move or change positions.
fun on_move_permissions_selected(Board board, UnitID source, MovementKind kind):
    capture_orks_selected_move(board, source, kind)

# Return whether additional live engagement conditions force unit's selected
# Fall Back to use Desperate Escape. Core queries this both for ordinary-retreat
# eligibility and after fallback reactions; it rechecks at that later boundary.
# Default false; core rolls hazards and applies resulting damage separately.
fun faction_forces_escape(Board board, Unit unit) -> Bool:
    return orks_forces_escape(board, unit) or custodes_forces_escape(board, unit)

# Return the nonnegative penalty subtracted from each ordinary Desperate
# Escape die, or zero. Core counts results <= 2 after this penalty as failures;
# it also applies this penalty to the extra batch. Do not return a roll count,
# change the unit's characteristics or resolve wounds here.
# Return the nonnegative number of additional Desperate Escape D6 rolls,
# or zero. Core rolls this separate batch, applies the escape penalty and its
# extra Battle-shock penalty, then resolves failed-roll mortal wounds normally.
# This query returns neither automatic failures nor a damage amount.
# Resolve optional source abilities when this battlefield unit is selected
# for Movement, before paid move-selection choices and mode selection. Check
# their own usage/targets and finish each nested effect. Return completed if
# none apply; finishing the menu must not consume ordinary movement by itself.
act on_unit_selected_to_move(ctx Board board, frm UnitID source) -> UnitMovementSelection:
    board.shared_actions.orks_movement_abilities = orks_movement_abilities(board, source)
    subaction*(board) board.shared_actions.orks_movement_abilities
    subaction*(board) custodes_selection = custodes_movement_selection(board, source)

# Resolve remaining extension effects after core has completed a successful
# charge and drained the ordered core/faction charge-effect menu. source is the
# charger, not necessarily any effect's recipient. Complete all nested choices/
# tests before returning; simultaneous menu effects belong in charge_choice.
fun after_charge_effects(Board board, UnitID source) -> OrksWagonChargeEnd:
    return orks_wagon_charge_end(board, source)

# Called after source has been placed in its battlefield slot by reserve
# arrival. Record immediate arrival-triggered grants using its actual location,
# not stale reserve coordinates. Do not perform placement again or waive arrival
# eligibility; no applicable trigger is a no-op.
fun on_reserve_arrival(Board board, UnitID source):
    orks_flyboss_ingress(board, source)

# Return whether this reserve unit passes the arrival-round gate at the
# current timing, including ordinary permitted rounds and any exceptions.
# This is the whole round-policy result, not just an extra permission; core
# separately validates entry capacity, eligibility and placement.
fun faction_ingress_round_allowed(Board board, Unit unit) -> Bool:
    return orks_ingress_round_allowed(board, unit) or custodes_first_round_ingress(board, unit)

# Whether a rule of the other player keeps this unit from arriving where it
# is set up (core p69). Pure; the distances of the core are checked besides.
fun faction_blocks_arrival(Board board, Unit candidate) -> Bool:
    return custodes_blocks_arrival(board, candidate)

# After both armies deploy, resolve permitted prebattle redeploy/withdrawal
# choices with their source limits and bank permissions. Core owns normal
# deployment order. Preserve model identity/history through moves, allocate
# only required new identities, and restore incoming decision ownership.
act faction_prebattle_redeploy(ctx Board board) -> PrebattleRedeploy:
    subaction*(board) orks_redeploy = orks_kaptin_redeploy(board)
    subaction*(board) custodes_redeploy = castellans_mark_redeploy(board)

# Resolve extension battle-formation choices before shared attachments and
# deployment. Splits/transfers must preserve model/equipment/use provenance and
# assign valid identities/component metadata to resulting units. Finish without
# inputs if unavailable; leave ordinary Leader selection to the next core step.
fun faction_prebattle_formations(Board board) -> OrksKommandoFormations:
    return orks_kommando_formations(board)

# Resolve extension choices after actor's Advance/Fall-Back kind is selected,
# before placement and selection-history capture. Record accepted permissions
# with their source lifetime; they waive only their specified gates. No applicable
# choice returns completed. This does not execute or complete the selected move.
act on_move_kind_selected(ctx Board board, frm UnitID actor, frm MovementKind kind) -> MoveKindSelection:
    subaction*(board) orks_choice = orks_move_mode(board, actor, kind)
    if kind == MovementKind::ordered_retreat or kind == MovementKind::desperate_escape:
        board.shared_actions.custodes_card_menu = custodes_card_menu(board, actor, CustodesMoment::fall_back_selected, actor)
        subaction*(board) board.shared_actions.custodes_card_menu

# Resolve reactions to mover selecting Fall Back before the final forced-
# escape check and hazard rolls. mover is the falling-back battlefield unit;
# reaction payer/recipient can belong to its opponent. Commit accepted costs/
# effects and restore decision ownership; do not roll the core escape batch.
fun before_fall_back(Board board, UnitID mover) -> OrksFallbackSelection:
    return orks_fallback_selection(board, mover)

# Validate pending[event] for player, including bounds, unresolved state,
# source generation/ownership/use and any required target existence. Return
# false when unavailable without changing the queue. This must match the
# resolver's accepted choices; a selectable event must have a completion path.
fun faction_movement_event_available(Board board, PendingSourceEvents pending, SourceEventID event, Bool player) -> Bool:
    return orks_move_source_valid(board, pending, event, player)

# Report whether player has any selectable movement-source event using the
# same predicate as faction_movement_event_available. mandatory_only counts
# only nonoptional entries and controls core's finish gate. Include unhandled
# events supported by common commit; return false for an empty/exhausted queue.
fun faction_movement_events_remaining(Board board, PendingSourceEvents pending, Bool player, Bool mandatory_only) -> Bool:
    return orks_move_sources_remaining(board, pending, player, mandatory_only)

# Refresh/register cargo-dependent source metadata after completed embark
# transfers, using actual carrier/model/passenger identities across banks.
# Repeated calls must preserve source usage and avoid duplicate registrations.
# Core owns transport permissions, capacity and the bank transfer itself.
fun register_faction_cargo_passives(Board board):
    register_orks_cargo_passives(board)

# Append additional control for this exact scored marker and live carrier.
# Core calls only for an in-range friendly model in an unshocked unit; cargo
# contributes only where its rule permits. Pure; no distances from cargo and
# no objective/mission mutation (core pp52/64; appendix01.02.04).
fun append_objective_control_effects(Board board, Objective objective, Model carrier, Bool player, ObjectiveControlEffects effects):
    effects.additional_control = effects.additional_control.value + orks_bunka_passenger_control(board, objective, carrier, player) + custodes_objective_bonus(board, carrier, player)

# Resolve passenger options before disembark placement/decline. passenger
# indexes embarked_units; carrier is the already resolved CarrierLocation.
# Record accepted costs/grants at this boundary even if later exit is declined;
# keep that bank slot valid until core transfers it. Do not place passengers
# or complete a Movement activation on core's behalf.
fun before_disembark(Board board, UnitID passenger, CarrierLocation carrier) -> OrksDisembarkSelection:
    grant_combat_deployment(board, passenger, carrier)
    return orks_disembark_selection(board, passenger, carrier)

# During phase-retained cleanup, resolve extension casualty returns for reserve
# and embarked banks in core sequencing order, current player then opponent.
# Reuse common return/placement/damage procedures and restore decision ownership.
# Battlefield return windows are separate; preserve original model/weapon usage.
fun on_retained_casualty_returns(Board board) -> OrksBankReturns:
    return resolve_orks_bank_returns(board)

# Resolve one accepted pending movement event for player against the original
# queue. Caller validated faction_movement_event_available; construction may
# index it immediately. Finish required targets/rolls/effects, commit required
# usage once, and mark the entry resolved while preserving other entries.
# Return decision ownership to player; core owns controller-group order.
fun faction_resolve_movement_source(Board board, PendingSourceEvents pending, SourceEventID event, Bool player) -> OrksMovementSource:
    return orks_resolve_movement_source(board, pending, event, player)

# Peer menu beside ordinary move modes. Construction must leave Board
# unchanged; set started and kind on the first accepted input, and end there:
# the mode's dice and choices belong to resolve_special_move.
fun choose_special_move(Board board, UnitID id) -> OrksSpecialMoveChoice:
    return orks_special_move_choice(board, id)

# The dice and choices of the special move that was picked. Core reads extra when
# it is over, then places models through the shared movement procedure. extra must
# use that kind's model_move_budget convention: it may be an addition or an
# absolute allowance.
fun resolve_special_move(OrksSpecialMoveChoice choice) -> ResolveOrksSpecialMove:
    return resolve_orks_special_move()

# Resolve choices needed before the common Advance die/reroll. May record
# temporary selected-move metadata, but must not roll the common die or commit
# placement. Finish without inputs when inapplicable; later policy/roll hooks
# can read this state and finish_faction_move_selection clears temporary state.
fun before_advance_roll(Board board, UnitID id) -> OrksPrepareAdvance:
    return orks_prepare_advance(board, id)

# After the common Advance die and rerolls, resolve permitted replacements
# or adjustments of current_roll.result before core computes move distance.
# Do not add M or separately returned distance bonuses here. Preserve roll
# history/ownership and leave the result unchanged when no exception is chosen.
fun after_advance_roll(Board board, UnitID id) -> OrksModifyAdvanceRoll:
    return orks_modify_advance_roll(board, id)

# Clear temporary extension selection state after the movement attempt,
# including failed/cancelled placement. Preserve captured selection history and
# effects whose explicit duration continues. Do not undo paid choices, move
# models again or erase common completion/history flags.
fun on_move_attempt_finished(Board board, UnitID id):
    orks_finish_move_selection(board, id)

# After a completed nonstationary move, resolve extension follow-up reactions
# before core's optional embarkation. Complete each nested action using shared
# procedures, preserving caller context and valid identities through bank/death
# changes. Do not re-enter an already active shared Move/Attack frame.
act on_move_finished(ctx Board board, frm UnitID id) -> MoveFinished:
    subaction*(board) orks_answers = orks_after_move(board, id)
    if has_live_model(board[id]):
        subaction*(board) custodes_answers = custodes_after_move(board, id)

# Peer menu beside core Movement-phase activations. Construct without Board
# mutation, even when no input is enabled. Set started on acceptance and end:
# what the ability asks next belongs to resolve_movement_phase_choice.
# Resolve bank selectors against the actual source; do not finish the core phase.
fun during_movement_phase(Board board) -> OrksMovementPhaseChoice:
    return orks_movement_phase_choice(board)

# Finish the ability picked in during_movement_phase before core reopens the menu.
fun resolve_movement_phase_choice(Board board, OrksMovementPhaseChoice choice) -> ResolveOrksMovementPhase:
    return resolve_orks_movement_phase(board, choice)

# Adjust charge path traversal policy using the original unit rather than
# staged positions. Mutate only policy and preserve higher-priority common
# permissions where required. Core retains total distance, target engagement,
# final overlap/coherency and board-boundary validation.
fun faction_charge_traversal(Unit original, MovementGeometryPolicy policy):
    orks_charge_traversal(original, policy)

# Report whether destroyed_models[archive] has an unresolved extension return
# that requires its unit's original slot. archive is an archived-model selector.
# replacement_slot uses true to prevent recycling that UNIT's retired battlefield
# slot. No roll or revival occurs here; false adds no reservation.
fun faction_casualty_has_pending_return(Board board, Unit unit, ModelID archive) -> Bool:
    return orks_surly_casualty_valid(board, unit, archive) or ancient_casualty_valid(board, unit, archive) or superior_casualty_valid(board, unit, archive)

# Reset extension-owned per-unit transient/usage state on a NEW replacement
# working copy, whose unit identity is already fresh. Core owns common history,
# model restoration and subsequent component/model identity remapping. Do not
# use this reset for ordinary revival or mutate the original roster unit.
fun prepare_faction_replacement_unit(Unit unit):
    prepare_orks_replacement_unit(unit)

# Prepare extension metadata on a NEW replacement model after core assigns
# its fresh identity/original component. replacement is the new containing-unit
# identity. Remap persistent option provenance and clear transient effects
# without overwriting core identities; ordinary returned casualties skip this.
fun prepare_faction_replacement_model(Model model, EntityIdentity replacement):
    prepare_orks_replacement_model(model, replacement)

# Waive only Desperate Escape hazards for this actual Fall Back; never grants
# shooting at an engaged target or waives a separate forced-escape rule.
# Core still applies Battle-shock and ordinary move legality (core p33).
# Append unit-local charge terms; no Board/range query is possible in this
# overload. Preserve earlier operations; core applies ordering and the12 cap.
# Pure and repeatable (core p37; supplied appendix02.02.01).
fun append_charge_roll_effects(Unit unit, ChargeRollEffects effects):
    append_orks_charge_roll_effects(unit, effects)

# Board-aware charge calculation includes applicable live external sources.
# Core supplies an initialized accumulator; no dice/CP/use/state changes.
# A reroll permission does not bypass the one-reroll rule (core pp16/37).
fun append_charge_roll_effects(Board board, Unit unit, ChargeRollEffects effects):
    append_orks_charge_roll_effects(board, unit, effects)
    append_custodes_charge_effects(board, unit, effects)
    effects.reroll = effects.reroll or custodes_rerolls_moves(unit)

# Advance has its own roll boundary and output. Contributions are evaluated
# before rerolls and refreshed after accepted roll-stage effects; core applies
# their arithmetic after rerolls (core p32; appendix02.02.01).
fun append_advance_roll_effects(Board board, Unit unit, AdvanceRollEffects effects):
    append_orks_advance_roll_effects(board, unit, effects)
    append_custodes_advance_effects(unit, effects)
    effects.reroll = effects.reroll or custodes_rerolls_moves(unit)

# Calculate only waivers associated with this selected movement kind. Core
# captures them in history at selection; later source changes cannot rewrite
# that event. No grants, costs or movement are committed here (pp32-33/36/58).
fun append_selected_move_permissions(Board board, Unit unit, MovementKind kind, SelectedMovePermissions permissions):
    append_orks_selected_move_permissions(board, unit, kind, permissions)
    append_custodes_move_permissions(board, unit, kind, permissions)

# Additional choices after movement selection but before choosing its kind.
# Construction/legality polling changes nothing. Accepted costs/grants finish
# before mode selection; ordinary move eligibility remains core (pp32-33).
fun before_move_kind_selection(Board board, UnitID actor) -> OrksMoveSelection:
    return orks_move_selection(board, actor, false)

# Before the charge declaration/roll, not after a successful charge. Complete
# accepted selection choices; declaration and move legality remain core (p37).
fun before_charge_declaration(Board board, UnitID actor) -> OrksMoveSelection:
    return orks_move_selection(board, actor, true)

# Configure ordinary/additional Desperate Escape batches independently.
# Waiving hazards changes no shooting, charge or move gate. Appenders preserve
# existing terms; do not roll, inflict damage or spend uses (core p33).
fun append_escape_roll_effects(Board board, Unit unit, EscapeRollEffects effects):
    append_orks_escape_roll_effects(board, unit, effects)
    append_custodes_escape_roll_effects(board, unit, effects)

# How many inches the models of this unit can move when it piles in, or
# consolidates: 3 unless a rule says otherwise (core p38/42). Pure.
fun faction_melee_move_limit(Board board, Unit unit, Bool consolidate) -> Int:
    return custodes_melee_move_limit(board, unit, consolidate)

# Whether the unit can choose a consolidation mode that its position does not
# impose: `objective` asks about that mode, otherwise about any. Pure.
fun faction_free_consolidation(Unit unit, Bool objective) -> Bool:
    return custodes_free_consolidation(unit, objective)

# Choices of the player of a unit when it declares a charge, before the roll;
# when it is selected to pile in or consolidate, before the kind of move is
# known; and when it has arrived from reserves in its own Movement phase.
# Each finishes at once when there is nothing to choose.
fun on_charge_declared(Board board, UnitID source) -> CustodesCardMenu:
    return custodes_card_menu(board, source, CustodesMoment::charge_declared, source)

fun before_melee_move(Board board, UnitID source, Bool consolidate) -> CustodesCardMenu:
    if consolidate:
        return custodes_card_menu(board, source, CustodesMoment::consolidation_selected, source)
    return custodes_card_menu(board, source, CustodesMoment::pile_in_selected, source)

fun on_ingress_finished(Board board, EntityIdentity arrived) -> CustodesCardMenu:
    let slot : UnitID
    let found = board.find_unit(arrived)
    if found >= 0:
        slot = found
    return custodes_card_menu(board, slot, CustodesMoment::arrived, slot)
