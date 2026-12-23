# What a battle remembers about the missions of the Warhammer Event Companion.
# primary_missions.rl and missions.rl have their rules.
# https://wahapedia.ru/wh40k11ed/the-rules/warhammer-event-companion/
import state_types

const MAX_OBJECTIVES = 6
using ObjectiveIndex = BInt<0, MAX_OBJECTIVES>

const MAX_TERRAIN_AREAS = 16
using TerrainAreaIndex = BInt<0, MAX_TERRAIN_AREAS>

# What an army came for. Its detachments allow some of them.
enum ForceDisposition:
    take_and_hold
    purge_the_foe
    disruption
    reconnaissance
    priority_assets

    fun equal(ForceDisposition other) -> Bool:
        return self.value == other.value

# In the order of the dispositions: five for each, one for each disposition
# of the opponent.
enum PrimaryMission:
    battlefield_dominance
    immovable_object
    determined_acquisition
    purge_and_secure
    inescapable_dominion
    unstoppable_force
    meatgrinder
    punishment
    consecrate
    destroyers_wrath
    death_trap
    delaying_action
    outmanoeuvre
    smoke_and_mirrors
    locate_and_deny
    reconnaissance_sweep
    triangulation
    surveil_the_foe
    gather_intel
    search_and_scour
    secure_asset
    vital_link
    extract_relic
    vanguard_operation
    sabotage

    fun equal(PrimaryMission other) -> Bool:
        return self.value == other.value

    fun not_equal(PrimaryMission other) -> Bool:
        return self.value != other.value

# The primary mission of an army depends on the dispositions of both.
fun primary_mission_of(ForceDisposition own, ForceDisposition other) -> PrimaryMission:
    let out : PrimaryMission
    out.value = own.value * 5 + other.value
    return out

const MAX_SECONDARIES = 18

enum SecondaryMission:
    no_prisoners
    overwhelming_force
    plunder
    display_of_might
    outflank
    beacon
    cleanse
    a_grievous_blow
    defend_stronghold
    engage_on_all_fronts
    secure_no_mans_land
    forward_position
    centre_ground
    assassination
    a_tempting_target
    behind_enemy_lines
    bring_it_down
    burden_of_trust

    fun equal(SecondaryMission other) -> Bool:
        return self.value == other.value

    # The four cards that a player can fix for the battle.
    fun can_be_fixed() -> Bool:
        return self == SecondaryMission::a_grievous_blow or self == SecondaryMission::engage_on_all_fronts or self == SecondaryMission::assassination or self == SecondaryMission::bring_it_down

using LossCount = LinearlyDistributedInt<0, 65>

# What a player lost in this turn, which the cards of the opponent count.
cls TurnLosses:
    LossCount units
    LossCount units_from_objectives
    LossCount large_units
    LossCount characters
    # characters with a W of 4 or more
    LossCount tough_characters
    # models with a W of 10 or more
    LossCount big_models
    LossCount units_from_central_objectives
    LossCount units_from_areas
    # units that an enemy within range of an objective destroyed
    LossCount units_to_objective_holders
    LossCount condemned_units
    LossCount surveilled_units
    # the terrain areas where the destroyed units started the turn
    Bool[MAX_TERRAIN_AREAS] areas

# The missions of one player.
cls MissionHand:
    Bool tactical
    Bool[MAX_SECONDARIES] active
    # Tactical cards that left the deck, also those that are active.
    Bool[MAX_SECONDARIES] drawn
    LinearlyDistributedInt<0, 46> points
    LinearlyDistributedInt<0, 16> round_points
    # Victory points of each fixed card.
    LinearlyDistributedInt<0, 21>[MAX_SECONDARIES] fixed_points
    Bool has_swapped
    # 0 without a beacon unit.
    EntityIdentity beacon
    # The objective of A Tempting Target, plus one.
    LinearlyDistributedInt<0, 7> tempting
    # Burden of Trust: the unit that guards each objective.
    EntityIdentity[MAX_OBJECTIVES] guards
    TurnLosses losses
    Bool lost_a_character

# The primary mission of one player. An operation marker is at an objective or
# in a terrain area, and what it stands for depends on the mission.
cls PrimaryHand:
    ForceDisposition disposition
    PrimaryMission mission
    LinearlyDistributedInt<0, 46> points
    LinearlyDistributedInt<0, 16> round_points
    # Vital Link places one in each of the five turns, maybe at one objective.
    LinearlyDistributedInt<0, 6>[MAX_OBJECTIVES] objective_markers
    # Indexed by the first part of the area.
    Bool[MAX_TERRAIN_AREAS] area_markers
    Bool[MAX_OBJECTIVES] held_at_start
    # What its own army lost in the turn before this one.
    LossCount lost_last_turn

cls MissionState:
    # Only a whole game has missions, and not a table that a test or an
    # example sets up.
    Bool enabled
    # A card is about to be drawn, by chance and not by a player.
    Bool drawing
    MissionHand[2] hands
    PrimaryHand[2] primary
    # What the pending choice is about, for the interface: the card that can
    # be replaced, and the objective that gets a guard.
    SecondaryMission offered
    LinearlyDistributedInt<0, 7> guarded
    # The actions of this turn.
    Bool plundered
    EntityIdentity[MAX_OBJECTIVES] cleansing
    Bool[MAX_OBJECTIVES] cleansed
    # The actions of the primary mission in this turn: the unit at each
    # objective, or the one of Vanguard Operation and its area.
    EntityIdentity[MAX_OBJECTIVES] operating
    EntityIdentity vanguard
    TerrainAreaIndex vanguard_area
    # Those that completed, and of them the ones that Sabotage pays more for.
    LinearlyDistributedInt<0, 7> operations
    LinearlyDistributedInt<0, 7> deep_operations
    Bool[MAX_TERRAIN_AREAS] trapped_now
