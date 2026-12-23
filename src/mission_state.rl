# What a battle remembers about the secondary missions of the Warhammer Event
# Companion. missions.rl has their rules.
# https://wahapedia.ru/wh40k11ed/the-rules/warhammer-event-companion/
import state_types

const MAX_OBJECTIVES = 6
using ObjectiveIndex = BInt<0, MAX_OBJECTIVES>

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

# The secondary missions of one player.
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

cls MissionState:
    # Only a whole game has secondary missions, and not a table that a test or
    # an example sets up.
    Bool enabled
    # A card is about to be drawn, by chance and not by a player.
    Bool drawing
    MissionHand[2] hands
    # What the pending choice is about, for the interface: the card that can
    # be replaced, and the objective that gets a guard.
    SecondaryMission offered
    LinearlyDistributedInt<0, 7> guarded
    # The actions of this turn.
    Bool plundered
    EntityIdentity[MAX_OBJECTIVES] cleansing
    Bool[MAX_OBJECTIVES] cleansed
