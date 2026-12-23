import board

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

    fun equal(CustodesTimingRule other) -> Bool:
        return self.value == other.value

    fun not_equal(CustodesTimingRule other) -> Bool:
        return self.value != other.value
