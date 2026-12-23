# Source rule codes of the Custodes, in a range of 1-512 that no other rule
# uses: the Orks take 200-238 for their enhancements. https://wahapedia.ru/wh40k11ed/factions/adeptus-custodes/
const CUSTODES_VEXILLA_RULE = 250

const CUSTODES_SEEKERS_RULE = 251

const CUSTODES_CONSERVAI_RULE = 252

const CUSTODES_CALISTUS_RULE = 253

const CUSTODES_SALVUS_RULE = 254

const CUSTODES_DACATARAI_RULE = 256

const CUSTODES_KAPTARIS_RULE = 257

const CUSTODES_RENDAX_RULE = 258

const CUSTODES_MASTER_RULE = 259

const CUSTODES_MARK_RULE = 260

const CUSTODES_SHACKLE_RULE = 261

const CUSTODES_MINE_RULE = 262

const CUSTODES_SWEEPING_RULE = 263

const CUSTODES_PYRITHITE_RULE = 264

const CUSTODES_BEAMS_RULE = 266

const CUSTODES_SUPPRESSED_RULE = 267

const CUSTODES_DETECTED_RULE = 268

const CUSTODES_NO_CHARGE_RULE = 269

const CUSTODES_SURGE_RULE = 270

const CUSTODES_REPULSOR_RULE = 271

const CUSTODES_SHUNTER_RULE = 272

const CUSTODES_REVIVAL_RULE = 273

const CUSTODES_SWIFT_RUIN_RULE = 274

const CUSTODES_HERO_RULE = 275

const CUSTODES_SHACKLE_SAVE_RULE = 276

# Rules of the detachments and of the ka'tahs they favour. Enhancements take
# 430 + their number, stratagems 300 + theirs, as for the Orks.
const CUSTODES_FOE_RULE = 277

const CUSTODES_TREAD_RULE = 278

const CUSTODES_KAPTARIS_SHOCK_RULE = 279

const CUSTODES_MASTERY_RULE = 280

const CUSTODES_RENDAX_WOUNDS_RULE = 281

const CUSTODES_FIRST_RULE = 282

const CUSTODES_FLARE_RULE = 283

const CUSTODES_ENHANCEMENT_RULE = 430

# The enhancements, detachment by detachment. 0 is a model without any.
# https://wahapedia.ru/wh40k11ed/factions/adeptus-custodes/
enum CustodesEnhancement:
    none
    bane_of_abominations
    emperors_light
    castellans_mark
    eagles_eye
    not_a_shell_wasted
    pareldors_caducatrix
    flawless_bladework
    auric_exemplar
    from_the_hall_of_armouries
    radiant_mantle
    edge_of_the_blade
    auriferous_orb
    unstoppable_destroyer
    genalchemic_warding
    sally_forth
    auric_eagle
    arae_shrike
    celeritous_sentries
    shroud_of_the_hidden_blade
    superior_creation
    inspirational_exemplar
    lightning_descent
    leonine_ferocity
    memento_moritoi
    augury_uplink
    anti_gravitic_mobility
    combat_deployment
    oblivion_knight
    huntress_eye

    fun equal(CustodesEnhancement other) -> Bool:
        return self.value == other.value

    fun not_equal(CustodesEnhancement other) -> Bool:
        return self.value != other.value

    # "Upgrade" options need no character and can be taken more than once.
    fun is_upgrade() -> Bool:
        return self == CustodesEnhancement::auric_eagle or self == CustodesEnhancement::celeritous_sentries or self == CustodesEnhancement::memento_moritoi or self == CustodesEnhancement::augury_uplink or self == CustodesEnhancement::anti_gravitic_mobility or self == CustodesEnhancement::combat_deployment

    # The two upgrades of the Moritoi are marked "one per army".
    fun is_once_per_army() -> Bool:
        return self == CustodesEnhancement::memento_moritoi or self == CustodesEnhancement::augury_uplink

# The six ka'tahs, in the order of the army rule "Martial Ka'tah".
enum CustodesKatah:
    conservai
    calistus
    salvus
    dacatarai
    kaptaris
    rendax

    fun equal(CustodesKatah other) -> Bool:
        return self.value == other.value

# Abilities used between the steps of a phase. Their windows are in
# custodes_rule_window.
enum CustodesTimingRule:
    sword_of_the_throne
    conservai
    dacatarai
    kaptaris
    cascade_mine
    shackle_attacks
    shackle_save
    teleport_shunter
    purity_of_execution
    sweeping_advance
    take_wing
    ancient_revival
    swift_ruin
    # Detachments and enhancements.
    dreadful_foe
    gilded_wings
    pareldors_caducatrix
    inspirational_exemplar
    sally_forth
    superior_creation
    huntress_eye
    leonine_ferocity
    celeritous_sentries
    # Stratagems.
    shield_of_honour
    superhuman_focus
    impenetrable_bastion
    gravimetric_grenade
    selfless_service
    unleash_the_lions
    honoured_interred
    gilded_champion

    fun equal(CustodesTimingRule other) -> Bool:
        return self.value == other.value

    fun not_equal(CustodesTimingRule other) -> Bool:
        return self.value != other.value

# When a stratagem of the Custodes can be used on a unit. Those used between
# the steps of a phase are timing rules, above.
enum CustodesMoment:
    move_selected
    fall_back_selected
    advance_ended
    arrived
    charge_declared
    shot_selected
    fight_selected
    pile_in_selected
    consolidation_selected
    targeted

    fun equal(CustodesMoment other) -> Bool:
        return self.value == other.value

# The two abilities that Martial Mastery and Anathema Blademastery offer.
enum CustodesMastery:
    sustained_hits
    lethal_hits

    fun equal(CustodesMastery other) -> Bool:
        return self.value == other.value
