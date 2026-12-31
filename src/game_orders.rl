# The orders a player can give now, and where each is given: on a unit or a
# model of the table, on a unit in reserve, or with a button that says what it
# does. The interface in game_ui.rl shows them.
#
# Every legal decision of the game is one of these orders, except those that
# take a place on the table, which are marks on it. A decision this file does
# not know is a button named after it, so the rules can add decisions without
# changing the interface. A better name for it goes into order_text, and what
# its unit or model is into bank_of and unit_of_model.

import full_game

# what the number of a unit counts
enum Bank:
    battlefield
    reserves
    embarked

fun same(Bank a, Bank b) -> Bool:
    return a.value == b.value

# The type of the action is a parameter, since the fields of a class cannot
# name those that the compiler makes from the game.
cls<Action> OrderOf:
    # what a click on it makes
    Action action
    String text
    # the name of its action
    String kind
    # a unit of the table or in reserve, or -1 for a button
    Int unit
    # one of its models, or -1 for any
    Int model
    Bool in_reserve
    # whether it ends or refuses something, which goes after the others
    Bool ends
    # its place among the actions of append_orders, legal or not
    Int number

using Order = OrderOf<AnyGameAction>

# ---- texts

# "Captain storm bolter" for captain_storm_bolter
fun readable(String name) -> String:
    let out = ""s
    let i = 0
    while i < name.size():
        let c = name.get(i)
        if c == '_':
            c = ' '
        else if i == 0 and c >= 'a' and c <= 'z':
            c = c - byte(32)
        out.append(c)
        i = i + 1
    return out

# "Captain Octavius" for captain_octavius
fun titled(String name) -> String:
    let out = readable(name)
    for i in range(out.size() - 1):
        let c = out.get(i + 1)
        if out.get(i) == ' ' and c >= 'a' and c <= 'z':
            out.get(i + 1) = c - byte(32)
    return out

# "End move" for GameEndMove
fun order_name(String type_name) -> String:
    let out = ""s
    let i = 4
    while i < type_name.size():
        let c = type_name.get(i)
        if c >= 'A' and c <= 'Z' and i != 4:
            out.append(' ')
            c = c + byte(32)
        out.append(c)
        i = i + 1
    return out

fun starts_with(String text, String start) -> Bool:
    if text.size() < start.size():
        return false
    for i in range(start.size()):
        if text.get(i) != start.get(i):
            return false
    return true

fun without(String text, String start) -> String:
    if !starts_with(text, start):
        return text
    let out = ""s
    let i = start.size()
    while i < text.size():
        out.append(text.get(i))
        i = i + 1
    return out

fun unit_text(Unit unit) -> String:
    return titled(unit.name.value)

# ---- weapons

fun stat_text(Stat stat) -> String:
    if stat is Dice:
        return "D"s + to_string(stat.value)
    if stat is FixedStat:
        return to_string(stat.value)
    if stat is CompoundDice:
        let out = "D6"s
        if stat.d3:
            out = "D3"s
        if stat.count.value > 1:
            out = to_string(stat.count.value) + out
        if stat.constant.value > 0:
            out = out + "+"s + to_string(stat.constant.value)
        return out
    return ""s

# a weapon as a line of a table
cls WeaponLine:
    String name
    String reach
    String attacks
    String skill
    String strength
    String piercing
    String damage

fun weapon_line(Weapon weapon) -> WeaponLine:
    let out : WeaponLine
    out.name = readable(to_string(weapon))
    out.reach = to_string(weapon.range()) + "\""s
    if weapon.range() == 0:
        out.reach = "melee"s
    out.attacks = stat_text(weapon.attacks())
    out.skill = to_string(weapon.skill()) + "+"s
    if weapon.skill() == 0:
        out.skill = "auto"s
    out.strength = to_string(weapon.strenght())
    out.piercing = to_string(weapon.penetration())
    out.damage = stat_text(weapon.damage())
    return out

fun weapon_text(Weapon weapon) -> String:
    let line = weapon_line(weapon)
    return line.name + ": "s + line.reach + ", A"s + line.attacks + ", hits "s + line.skill + ", S"s + line.strength + ", AP"s + line.piercing + ", D"s + line.damage

# ---- units and models

# while an attack is resolved the reserves are not shown
fun is_attacking(Game game) -> Bool:
    if game.is_done():
        return false
    let state = game.board.current_state.value
    if state >= CurrentStateDescription::hit_roll.value and state <= CurrentStateDescription::destruction_roll.value:
        return true
    return can game.no_defensive_stratagem() or can game.no_offensive_stratagem()

fun units_of(Game game, Bank bank) -> ref UnitVector:
    if same(bank, Bank::reserves):
        return game.board.reserve_units
    if same(bank, Bank::embarked):
        return game.board.embarked_units
    return game.board.units

fun name_in(Game game, Bank bank, Int unit) -> String:
    ref units = units_of(game, bank)
    if unit < 0 or unit >= units.size():
        return "unit "s + to_string(unit + 1)
    return unit_text(units[unit])

# whether a model has a base on the table
fun is_placed(Game game, Int unit, Int model) -> Bool:
    if unit < 0 or unit >= game.board.units.size():
        return false
    ref owner = game.board.units[unit]
    if owner.off_battlefield or model >= owner.models.size():
        return false
    return owner.models[model].is_alive() and !owner.models[model].off_battlefield

fun is_on_table(Game game, Int unit) -> Bool:
    if unit < 0 or unit >= game.board.units.size():
        return false
    for i in range(game.board.units[unit].models.size()):
        if is_placed(game, unit, i):
            return true
    return false

fun source_bank(SourceBank bank) -> Bank:
    let out : Bank
    out.value = bank.value
    return out

fun<A> bank_of(Game game, A order) -> Bank:
    if order is GameSelectUnit or order is GameSelectReserveUnit or order is GameSelectIngressUnit or order is GameSelectScoutReserve:
        return Bank::reserves
    if order is GameChooseStrategicReserve or order is GameChooseFormationPassenger or order is GameChooseFormationTransport:
        return Bank::reserves
    if order is GameChooseOrksOptionUnit or order is GameChooseWarlordUnit or order is GameRemoveOrksMusterUnit or order is GameAttachUnit:
        return Bank::reserves
    if order is GameRemoveCustodesUnit or order is GameChooseSwiftUnit or order is GameChooseEnhancedUnit:
        return Bank::reserves
    if order is GameChooseEmbarkedBeacon or order is GameSelectDisembarkingUnit or order is GameChooseEmergencyPassenger or order is GameSelectFiringDeckPassenger or order is GameChoosePilinOutPassenger:
        return Bank::embarked
    if order is GameChooseOrksOffboardUnit or order is GameChooseOffboardDreadUnit or order is GameChooseMakariUnit:
        return source_bank(game.board.orks_support_bank)
    if order is GameChooseDestructionUnit:
        return source_bank(game.board.damage_bank)
    return Bank::battlefield

# the unit of the table whose model the order chooses, or -1 when it is a
# model of something else
fun<A> unit_of_model(Game game, A order) -> Int:
    ref board = game.board
    if order is GameSelectMovingModel or order is GameSelectChargingModel or order is GameSelectMeleeModel:
        return board.moving_unit.get()
    if order is GameChooseExplosivesModel or order is GameChooseImpactModel or order is GameChooseEpicCharacter or order is GameChooseEmbarkModel:
        return board.moving_unit.get()
    if order is GameAllocateWound or order is GameAllocateMortal:
        return board.attack_info.target_unit_id.get()
    if order is GameSelectMortalModel or order is GameResolveDestructionModel:
        if same(source_bank(board.damage_bank), Bank::battlefield):
            return board.attack_info.target_unit_id.get()
    if order is GameChooseHealedModel:
        return board.orks_selected_unit.get()
    if order is GameRemoveIncoherentModel:
        return board.attack.target.get()
    if order is GameSelectModel:
        return board.attack.source.get()
    return -1

# whether the order costs something or is one of several about the same unit,
# so that it has to be named
fun<A> needs_name(A order) -> Bool:
    if order is GameUseExplosives or order is GameCounteroffensive or order is GameSmokescreen or order is GameOverwatch:
        return true
    if order is GameUseDreadherderSupport or order is GameUseOrksMovementSupport or order is GameUseOrksDatasheetMovement:
        return true
    if order is GameChooseOrksPackageSource or order is GameChooseOrksAttackReactionUnit or order is GameChooseOrksMoveReactionUnit:
        return true
    if order is GameChooseMobMentalitySource or order is GameChooseSupremeKunninUnit or order is GameRemoveOrksMusterUnit or order is GameRemoveCustodesUnit or order is GameFactionCounteroffensive or order is GameProsecuteUnit:
        return true
    if order is GameAttachUnit or order is GameSelectNeuralDisruptionTarget or order is GamePlunder or order is GameCleanse or order is GameOperate:
        return true
    return false

# ---- what the buttons say

fun yes_no(Bool value, String yes, String no) -> String:
    if value:
        return yes
    return no

# An objective, by whose home it is or by where the interface shows it: the
# length of the table goes from the first player, on the left, to the second.
fun objective_text(Game game, Int objective) -> String:
    let home = game.board.objectives[objective].home.value
    if home == ObjectiveHome::army_0.value:
        return "home of Player 1"s
    if home == ObjectiveHome::army_1.value:
        return "home of Player 2"s
    let at = game.board.objective_position(objective)
    let row = ""s
    if at.x.value < 17:
        row = "upper "s
    else if at.x.value > 27:
        row = "lower "s
    if at.y.value > 35:
        return row + "left objective"s
    if at.y.value < 25:
        return row + "right objective"s
    if row.size() == 0:
        return "central objective"s
    return row + "objective"s

fun secondary_text(SecondaryMission card) -> String:
    if card == SecondaryMission::secure_no_mans_land:
        return "Secure no man's land"s
    return readable(to_string(card))

fun primary_of(Game game, Bool player) -> PrimaryMission:
    return game.board.missions.primary[int(player)].mission

# the primary mission as its card names it
fun primary_text(PrimaryMission mission) -> String:
    if mission == PrimaryMission::destroyers_wrath:
        return "Destroyer's wrath"s
    return readable(to_string(mission))

# the action that units can do for a primary mission
fun operation_text(PrimaryMission mission) -> String:
    if mission == PrimaryMission::death_trap:
        return "Booby trap the terrain"s
    if mission == PrimaryMission::smoke_and_mirrors:
        return "Set up a decoy"s
    if mission == PrimaryMission::locate_and_deny or mission == PrimaryMission::extract_relic:
        return "Sweep with sensors"s
    if mission == PrimaryMission::triangulation:
        return "Triangulate"s
    if mission == PrimaryMission::surveil_the_foe:
        return "Surveil an enemy"s
    if mission == PrimaryMission::gather_intel:
        return "Extract intelligence"s
    if mission == PrimaryMission::secure_asset:
        return "Secure the asset"s
    if mission == PrimaryMission::vital_link:
        return "Maintain control"s
    if mission == PrimaryMission::sabotage:
        return "Sabotage"s
    return primary_text(mission)

fun source_text(Game game, Int event) -> String:
    ref board = game.board
    if event >= board.active_source_events.size():
        return "ability "s + to_string(event + 1)
    let label = board.source_instances[board.active_source_events[event].source.value].label.value
    return source_label_text(label)

fun card_text(Stratagem card) -> String:
    return readable(without(without(to_string(card), "orks_"s), "custodes_"s)) + " ("s + to_string(card.cost()) + " CP)"s

fun group_text(Game game, Int group) -> String:
    ref groups = game.board.active_allocation_groups
    if group >= groups.size():
        return "group "s + to_string(group + 1)
    let out = "the others"s
    if groups[group].character:
        out = "the character"s
    out = out + ", "s + to_string(groups[group].wounds.value) + " wounds, "s + to_string(groups[group].save.value) + "+ save"s
    if groups[group].invulnerable.value != 0:
        out = out + ", "s + to_string(groups[group].invulnerable.value) + "+ invulnerable"s
    return out

fun<A> choice_text(Game game, A order, Bool value) -> String:
    if order is GameChooseSecondaryApproach:
        return yes_no(value, "Tactical: draw cards during the battle"s, "Fixed: choose two cards now"s)
    if order is GameReplaceSecondary:
        return yes_no(value, "Draw another card"s, "Keep it"s)
    if order is GameKeepIt:
        return yes_no(value, "Keep it"s, "Roll again"s)
    if order is GameAdvance:
        return yes_no(value, "Advance"s, "Normal move"s)
    if order is GameInsaneBravery:
        return yes_no(value, "Pass the test (1 CP)"s, "Roll for it"s)
    if order is GameSelectAbility:
        return yes_no(value, "Lethal hits"s, "Sustained hits"s)
    if order is GameUseShadowInTheWarp:
        return yes_no(value, "Unleash the shadow"s, "Not now"s)
    if order is GameTakeToSkies or order is GameChargeTakeToSkies or order is GameChooseReactiveSkies:
        return yes_no(value, "Take to the skies"s, "Stay grounded"s)
    if order is GameWalkerMobile:
        return yes_no(value, "Become mobile for this move"s, "Move as usual"s)
    if order is GameUseLethalHits:
        return yes_no(value, "Wound automatically"s, "Roll to wound"s)
    if order is GameUseAmmoRunts or order is GameUseBossAmmoRunt:
        return yes_no(value, "Use the ammo runt (+1 to hit)"s, "Keep the ammo runt"s)
    if order is GameUseRokkitCharge:
        return yes_no(value, "Rokkit charge (+1 A and S, hazardous)"s, "Fight as usual"s)
    if order is GameUseDatasheetWarpath:
        return yes_no(value, "Use Warpath"s, "Fight without it"s)
    if order is GameUseBeastscent:
        return yes_no(value, "Use Beastscent"s, "Disembark without it"s)
    if order is GameUseShokkAttackEngine:
        return yes_no(value, "Return to the reserves"s, "Stay on the table"s)
    if order is GameUseUnstoppableAdvance or order is GameUseShokkSix:
        return yes_no(value, "Count it as a 6"s, "Keep the die"s)
    if order is GameUseShokkBoosta:
        return yes_no(value, "Use the shokk-boosta"s, "Move without it"s)
    if order is GameUsePulsaRokkit:
        return yes_no(value, "Use the pulsa rokkit"s, "Keep it"s)
    if order is GameUseGrotOrderly:
        return yes_no(value, "Use the grot orderly"s, "Keep it"s)
    if order is GameUseRuntherd:
        return yes_no(value, "Punish a gretchin"s, "Not now"s)
    if order is GameChooseHulkingProtection:
        return yes_no(value, "-1 to wound for every ranged attack (2 CP)"s, "-1 to wound when stronger (1 CP)"s)
    if order is GameChooseButtonDice:
        return yes_no(value, "Roll two dice, with a hazardous test"s, "Roll one die"s)
    if order is GameChooseSupremeFixedFive:
        return yes_no(value, "Move up to 5 inches"s, "Roll a die for the distance"s)
    if order is GameSplitKommandoUnit:
        return yes_no(value, "Split into two units of five"s, "Keep them together"s)
    if order is GameChooseSplitBombSquig:
        return yes_no(value, "Bomb squig with the first five"s, "Bomb squig with the others"s)
    if order is GameTakeCustodesWargear:
        let wargear = s(custodes_extra_label(game.board.custodes_muster_sheet, game.board.custodes_muster_extra.value))
        return yes_no(value, wargear, "Without it"s)
    if order is GameUseSalvus:
        return yes_no(value, "Ka'tah Salvus: ignore what makes the shots worse"s, "No ka'tah"s)
    if order is GameUseEaglesEye:
        return yes_no(value, "Eagle's Eye: 3+ invulnerable save (once per battle)"s, "Keep the Eagle's Eye"s)
    if order is GameUseRendax:
        return yes_no(value, "Ka'tah Rendax: lethal hits on monsters and vehicles"s, "No ka'tah"s)
    if order is GameUseCalistus:
        return yes_no(value, "Ka'tah Calistus: move through all models"s, "No ka'tah"s)
    if order is GameUseNoFoeShallStand:
        return yes_no(value, "No Foe Shall Stand: lethal hits and ignores cover, once in the battle"s, "Keep it"s)
    if order is GameUseDisintegrationBeams:
        return yes_no(value, "Disintegration Beams: devastating wounds, once in the battle"s, "Keep it"s)
    if order is GameUseMobileHunter:
        return yes_no(value, "Move up to D6 inches, without charging later"s, "Stay here"s)
    if order is GameChooseAssaultDisembark:
        return yes_no(value, "Assault disembark: may charge"s, "Rapid disembark: cannot charge"s)
    let name = order_name(s(type_name(A)))
    return yes_no(value, name, "Not "s + readable(name))

# what each rule of the Custodes does, with its name
fun custodes_rule_text(CustodesTimingRule rule) -> String:
    if rule == CustodesTimingRule::sword_of_the_throne:
        return "Sword of the Throne: choose the champion's mark"s
    if rule == CustodesTimingRule::conservai:
        return "Ka'tah Conservai: act even if engaged or shocked"s
    if rule == CustodesTimingRule::dacatarai:
        return "Ka'tah Dacatarai: re-roll 1s to hit in melee"s
    if rule == CustodesTimingRule::kaptaris:
        return "Ka'tah Kaptaris: -1 to be hit in melee"s
    if rule == CustodesTimingRule::cascade_mine:
        return "Neutronium Cascade Mine: mortal wounds within 3 inches"s
    if rule == CustodesTimingRule::shackle_attacks:
        return "Moment Shackle: 3 more attacks for Trajann"s
    if rule == CustodesTimingRule::shackle_save:
        return "Moment Shackle: 3+ invulnerable save for Trajann"s
    if rule == CustodesTimingRule::teleport_shunter:
        return "Teleport-shunter: set the unit up elsewhere"s
    if rule == CustodesTimingRule::purity_of_execution:
        return "Purity of Execution: detect an enemy within 18 inches"s
    if rule == CustodesTimingRule::sweeping_advance:
        return "Sweeping Advance: move after the fight"s
    if rule == CustodesTimingRule::take_wing:
        return "Take Wing: go into reserve"s
    if rule == CustodesTimingRule::ancient_revival:
        return "Unyielding Ancient: roll to stand up again"s
    if rule == CustodesTimingRule::dreadful_foe:
        return "Dreadful Foe: characters wound one enemy better"s
    if rule == CustodesTimingRule::gilded_wings:
        return "Gilded Wings: go into strategic reserves"s
    if rule == CustodesTimingRule::pareldors_caducatrix:
        return "Pareldor's Caducatrix: heal D3+3 wounds"s
    if rule == CustodesTimingRule::inspirational_exemplar:
        return "Inspirational Exemplar: steady a shocked unit"s
    if rule == CustodesTimingRule::sally_forth:
        return "Sally Forth: let a unit that advanced charge"s
    if rule == CustodesTimingRule::superior_creation:
        return "Superior Creation: roll to stand up again"s
    if rule == CustodesTimingRule::huntress_eye:
        return "Huntress' Eye: shock an enemy within 12 inches"s
    if rule == CustodesTimingRule::leonine_ferocity:
        return "Leonine Ferocity: free Rapid Ingress"s
    if rule == CustodesTimingRule::celeritous_sentries:
        return "Celeritous Sentries: cheaper Heroic Intervention"s
    if rule == CustodesTimingRule::shield_of_honour:
        return "Shield of Honour: enemies must fight this unit (1 CP)"s
    if rule == CustodesTimingRule::superhuman_focus:
        return "Superhuman Focus: ready a ka'tah again (1 CP)"s
    if rule == CustodesTimingRule::impenetrable_bastion:
        return "Impenetrable Bastion: secure an objective (1 CP)"s
    if rule == CustodesTimingRule::gravimetric_grenade:
        return "Gravimetric Grenade: -1 to the charge of an enemy (1 CP)"s
    if rule == CustodesTimingRule::selfless_service:
        return "Selfless Service: charge an enemy within 6 inches (1 CP)"s
    if rule == CustodesTimingRule::unleash_the_lions:
        return "Unleash the Lions: split into single models (1 CP)"s
    if rule == CustodesTimingRule::honoured_interred:
        return "Honoured Interred: re-roll 1s to hit within 6 inches (1 CP)"s
    if rule == CustodesTimingRule::gilded_champion:
        return "Gilded Champion: get a used ability back (1 CP)"s
    return "Swift Ruin: free Rapid Ingress"s

# what each stratagem of the Custodes that has its button does
fun custodes_card_text(Stratagem card) -> String:
    let effect = ""s
    if card == Stratagem::custodes_in_auramite_clad:
        effect = "-1 AP of this attacker"s
    if card == Stratagem::custodes_prime_target:
        effect = "re-roll one hit, wound and damage"s
    if card == Stratagem::custodes_unlimited_endurance:
        effect = "shoot and charge after the advance"s
    if card == Stratagem::custodes_swift_as_the_eagle:
        effect = "move D3+3 inches"s
    if card == Stratagem::custodes_manoeuvre_and_fire:
        effect = "shoot and charge after falling back"s
    if card == Stratagem::custodes_tip_of_the_talon:
        effect = "+1 strength within 9 inches"s
    if card == Stratagem::custodes_rapid_reactions:
        effect = "shoot the unit that fell back"s
    if card == Stratagem::custodes_lightning_wrath:
        effect = "pile in up to D3+3 inches"s
    if card == Stratagem::custodes_golden_light:
        effect = "-1 to be hit, no snap shooting"s
    if card == Stratagem::custodes_preternatural_rapidity:
        effect = "charge after the advance"s
    if card == Stratagem::custodes_bearers_of_his_light:
        effect = "ignore hit and wound modifiers"s
    if card == Stratagem::custodes_slayers_of_nightmares:
        effect = "+1 to wound the tougher"s
    if card == Stratagem::custodes_grim_responsibility:
        effect = "lethal hits on characters and monsters"s
    if card == Stratagem::custodes_no_escape:
        effect = "charge the unit that fell back"s
    if card == Stratagem::custodes_inexorable:
        effect = "ignore modifiers to moves and charges"s
    if card == Stratagem::custodes_at_spears_length:
        effect = "shoot after falling back"s
    if card == Stratagem::custodes_emperors_domain:
        effect = "consolidate to an objective"s
    if card == Stratagem::custodes_avenge_the_fallen:
        effect = "2 more attacks in melee"s
    if card == Stratagem::custodes_duty_unto_death:
        effect = "the fallen fight on 3+"s
    if card == Stratagem::custodes_vigil_unending:
        effect = "-1 damage of this attacker"s
    if card == Stratagem::custodes_fury_of_the_emperor:
        effect = "+2 to the charge"s
    if card == Stratagem::custodes_unceasing_onslaught:
        effect = "shoot and charge after the advance"s
    if card == Stratagem::custodes_unstoppable_momentum:
        effect = "become mobile"s
    if card == Stratagem::custodes_advanced_stabilisers:
        effect = "shoot after the advance"s
    if card == Stratagem::custodes_inevitable_annihilation:
        effect = "ignore hit modifiers"s
    if card == Stratagem::custodes_anathema_blademastery:
        effect = "sustained or lethal hits"s
    if card == Stratagem::custodes_purgation_sweep:
        effect = "more attacks for the flamers"s
    return card_text(card) + ": "s + effect

fun<A> enum_order_text(Game game, A order) -> String:
    ref board = game.board
    if order is GameChooseOrksMusterField:
        return orks_active_muster_field_label(board, order.field)
    if order is GameChooseOrksDetachment:
        return "Detachment: "s + readable(to_string(order.detachment))
    if order is GameChooseCustodesDetachment:
        return "Detachment: "s + readable(to_string(order.custodes_detachment))
    if order is GameChooseCustodesEnhancement:
        return yes_no(order.enhancement.is_upgrade(), "Upgrade: "s, "Enhancement: "s) + readable(to_string(order.enhancement))
    if order is GameUseCustodesCard:
        return custodes_card_text(order.custodes_card)
    if order is GameAnswerWithCard:
        return custodes_card_text(order.custodes_card)
    if order is GameUseCustodesRule:
        return custodes_rule_text(order.custodes_rule)
    if order is GameChooseCustodesUnit:
        return s(order.custodes_sheet.label())
    if order is GameChooseOrksMusterUnit:
        return readable(to_string(order.sheet))
    if order is GameChooseFixedSecondary:
        return secondary_text(order.card)
    if order is GameScoreSecondary:
        return secondary_text(order.card) + ": score "s + to_string(secondary_points(board, order.card, board.current_decision_maker))
    if order is GameSwapSecondary:
        return "Replace "s + secondary_text(order.card) + " (1 CP)"s
    if order is GameDiscardSecondary:
        return "Discard "s + secondary_text(order.card)
    if order is GameDrawSecondary:
        return secondary_text(order.drawn_card)
    if order is GameChooseDisposition:
        return readable(to_string(order.disposition))
    if order is GameChooseLayout:
        return "Layout "s + to_string(order.letter)
    if order is GameChooseShootingKind:
        return readable(to_string(order.kind)) + " shooting"s
    if order is GameChooseFightKind:
        return readable(to_string(order.kind)) + " fight"s
    if order is GameConfirmDisembarkMode:
        return readable(to_string(order.chosen_mode)) + " disembark"s
    if order is GameChooseArtilleristMode:
        return ["Lethal hits"s, "Sustained hits 1"s, "Both, but hazardous"s][order.mode.value]
    if order is GameChooseOrksTimingRule:
        return yes_no(order.orks_rule.value == 0, "Call the War Cry, once in the battle"s, "Da Boss: gain 1 CP"s)
    if order is GameChooseOrksOption:
        return yes_no(orks_is_upgrade(order.option), "Upgrade: "s, "Enhancement: "s) + readable(to_string(order.option))
    let out = order_name(s(type_name(A)))
    for field of order:
        if field is Stratagem:
            return card_text(field)
        if field is Enum:
            out = readable(to_string(field))
            if field is SourceBank:
                out = "Units: "s + out
    return out

fun<A> number_text(Game game, A order) -> String:
    ref board = game.board
    if order is GameSelectWeapon:
        return weapon_text(board.get_current_attacking_model().weapons[order.weapon_id.value].profile)
    if order is GameSelectFiringDeckWeapon:
        ref passenger = board.embarked_units[board.selected_passenger_bank.get()]
        return weapon_text(passenger.models[board.selected_passenger_model.get()].weapons[order.deck_weapon.value].profile)
    if order is GameChooseWeaponAbility:
        if order.instance.value < board.pending_weapon_abilities.size():
            ref ability = board.pending_weapon_abilities[order.instance.value]
            let out = readable(to_string(ability.kind))
            if ability.parameter.value > 0:
                out = out + " "s + to_string(ability.parameter.value)
            return out
    if order is GameChooseAttackWeapon:
        return "Attack with "s + readable(pretty_string(board, order))
    if order is GameAssignAttacks:
        return to_string(order.count.value)
    if order is GameChooseSourceEvent:
        return source_text(game, order.event.value)
    if order is GameChooseMovementSource:
        return source_text(game, order.event.value)
    if order is GameChooseWindowSource:
        return source_text(game, order.event.value)
    if order is GameChooseSaveGroup:
        return "Hit first "s + group_text(game, order.group.value)
    if order is GameChoosePrecisionGroup:
        return "Hit "s + group_text(game, order.group.value)
    if order is GameSelectReroll:
        return "Roll a "s + to_string(order.original.value) + " again"s
    if order is GameTurnIntoSix:
        return "Turn a "s + to_string(order.turned.value) + " into a 6, once in the battle"s
    if order is GameChooseCustodesSize:
        if order.models.value == 1:
            return "1 model"s
        return to_string(order.models.value) + " models"s
    if order is GameChooseCustodesWeapon:
        return s(custodes_main_label(board.custodes_muster_sheet, order.weapon_option.value))
    if order is GameChooseOrksMusterValue:
        return orks_active_muster_value_label(board, order.value.value)
    if order is GameUseDutyAndHonour:
        return "Hold the "s + objective_text(game, order.objective.value) + " (1 CP)"s
    if order is GameUsePheromoneTrail:
        return "Mark the "s + objective_text(game, order.phero_objective.value) + " (1 CP)"s
    if order is GameChooseOrksSecuredObjective:
        return "Secure the "s + objective_text(game, order.objective.value)
    if order is GameSecureBastion:
        return "Secure the "s + objective_text(game, order.objective.value)
    if order is GameVictoryBeforeDeath:
        return "Victory Before Death: secure the "s + objective_text(game, order.objective.value) + " (1 CP)"s
    if order is GameChooseTemptingTarget:
        return "The "s + objective_text(game, order.tempting.value)
    if order is GameChooseMeleeObjective:
        return "Consolidate to the "s + objective_text(game, order.objective_id.value)
    for field of order:
        if field is MovementRotation:
            return "Turn to "s + to_string(field.value) + " degrees"s
    return readable(to_string(order))

fun<A> plain_text(Game game, A order) -> String:
    if order is GamePickStrikeForceOctavious:
        return "Strike Force Octavius"s
    if order is GamePickInsidiousInfiltrators:
        return "Insidious Infiltrators"s
    if order is GamePickZarkanDeamonkin:
        return "Zarkan's Daemonkin"s
    if order is GamePickMorgrimButcha:
        return "Morgrim's Butchas"s
    if order is GamePickVengefulBrethren:
        return "Vengeful Brethren"s
    if order is GamePickCustomOrks:
        return "Orks, with your own units"s
    if order is GamePickAdeptusCustodes:
        return "Adeptus Custodes"s
    if order is GamePickCustomCustodes:
        return "Adeptus Custodes, with your own units"s
    if order is GameFinishCustodesRoster:
        return "Finish the army"s
    if order is GameFinishCustodesDetachments:
        return "No more detachments"s
    if order is GameFinishCustodesEnhancements:
        return "No more enhancements"s
    if order is GameCancelCustodesEnhancement:
        return "Choose another enhancement"s
    if order is GameFinishCustodesCards:
        return "Go on"s
    if order is GameFinishCastellansMark:
        return "Move no other unit"s
    if order is GameCastellansStrategicReserves:
        return "Leave it in strategic reserves"s
    if order is GameDeclineRendaxWounds or order is GameDeclinePsychaffVolley or order is GameDeclineVictoryBeforeDeath:
        return "Not now"s
    if order is GameDeclineShunterIngress or order is GameDeclineSwiftIngress:
        return "Keep the unit in reserve"s
    if order is GameDeclineSaturationVolleys:
        return "Suppress nobody"s
    if order is GameDeclineSanctifiedFlames:
        return "Shock nobody"s
    if order is GameFinishCustodesReactions:
        return "No reaction"s
    if order is GameNoDefensiveStratagem or order is GameNoOffensiveStratagem:
        return "No stratagem"s
    if order is GameKeepSecondaries:
        return "Keep the secondary missions"s
    if order is GameFinishScoring:
        return "Score nothing more now"s
    if order is GameLeaveUnguarded:
        return "No unit guards it"s
    if order is GameEndMove:
        return "End the movement phase"s
    if order is GameEndShootingPhase:
        return "End the shooting phase"s
    if order is GameEndCharge:
        return "End the charge phase"s
    if order is GameFinishTimingRules:
        return "Go on"s
    if order is GameKeepBatch:
        return "Keep them"s
    if order is GameAddOrksMusterUnit:
        return "Add the unit"s
    if order is GameCancelOrksMusterUnit:
        return "Choose another unit"s
    if order is GameFinishOrksRoster:
        return "Finish the army"s
    if order is GameFinishCondemning:
        return "Condemn no other unit"s
    if order is GameFinishConsecrating:
        return "Consecrate nothing more now"s
    if order is GameNormalMove:
        return "Normal move"s
    return order_name(s(type_name(A)))

# what giving the order to a unit does, before the name of the unit
fun<A> unit_order_name(A order) -> String:
    if order is GameUseExplosives:
        return "Explosives (1 CP)"s
    if order is GameCounteroffensive:
        return "Counteroffensive (2 CP)"s
    if order is GameSmokescreen:
        return "Smokescreen (1 CP)"s
    if order is GameOverwatch:
        return "Overwatch (1 CP)"s
    if order is GamePlunder:
        return "Plunder the terrain"s
    if order is GameCleanse:
        return "Cleanse the objective"s
    if order is GameChooseEmbarkedBeacon:
        return "Beacon"s
    if order is GameRemoveOrksMusterUnit or order is GameRemoveCustodesUnit:
        return "Remove"s
    if order is GameUseOrksDatasheetMovement or order is GameUseOrksMovementSupport:
        return "Ability"s
    if order is GameUseDreadherderSupport:
        return "Dreadherder"s
    if order is GameChooseMobMentalitySource:
        return "Mob Mentality (1 CP)"s
    if order is GameChooseSupremeKunninUnit:
        return "Supreme Kunnin"s
    return without(without(order_name(s(type_name(A))), "Choose "s), "Select "s)

# ---- all the orders

fun append_order(Game game, Vector<Order> out, Order order, Bool named):
    # when nothing shows its unit, or another kind of order is given by the
    # same click, it is a button
    if !order.in_reserve and order.unit != -1:
        if order.model == -1:
            if !is_on_table(game, order.unit):
                order.unit = -1
        else if !is_placed(game, order.unit, order.model):
            order.unit = -1
    if named or (order.in_reserve and is_attacking(game)):
        order.unit = -1
    if order.unit != -1:
        for i in range(out.size()):
            if out[i].unit == order.unit and out[i].in_reserve == order.in_reserve:
                if out[i].model == order.model or out[i].model == -1 or order.model == -1:
                    order.unit = -1
                    break
    if order.unit == -1:
        order.model = -1
        order.in_reserve = false
    out.append(order)

# The types of both are parameters: whether an AnyGameAction can hold an A is
# only known once A is.
fun<Any, A> hold(Any any, A action):
    any = action

# Whether an action is left without a click on purpose.
fun<A> has_no_click(A action) -> Bool:
    # The shooting unit is chosen first, and then its targets. This one does
    # both, for programs.
    if action is GameSelectTarget:
        return true
    # eight directions are enough, and the action takes any degree
    for field of action:
        if field is MovementRotation:
            if field.value % 45 != 0:
                return true
    return false

# The same for any action, for the click fuzzer of RLC and tests/test_ui.py.
fun needs_no_click(AnyGameAction any) -> Bool:
    for action of any:
        using Kind = type(action)
        if any is Kind:
            return has_no_click(any)
    return false

# Appends the order of an action, if it is legal.
fun<A> append_order(Game game, Vector<Order> out, A action):
    if has_no_click(action):
        return
    if action is ApplicableTo<Game>:
        if !can apply(action, game):
            return
    let order = order_of(game, action)
    hold(order.action, action)
    append_order(game, out, order, needs_name(action))

fun<A> order_of(Game game, A action) -> Order:
    let order : Order
    order.unit = -1
    order.model = -1
    let name = s(type_name(A))
    order.kind = order_name(name)
    order.ends = starts_with(name, "GameEnd"s) or starts_with(name, "GameFinish"s) or starts_with(name, "GameDone"s) or starts_with(name, "GameCancel"s) or starts_with(name, "GameDecline"s) or starts_with(name, "GameSkip"s) or starts_with(name, "GameNo"s) and !starts_with(name, "GameNormal"s)
    if action is GameAttachUnit:
        order.text = "Attach "s + name_in(game, Bank::reserves, action.attach_source.get()) + " to "s + name_in(game, Bank::reserves, action.attach_target.get())
        return order
    if action is GameOperate:
        order.text = operation_text(primary_of(game, game.board.current_player)) + ": "s + name_in(game, Bank::battlefield, action.operator.get())
        return order
    if action is GameSelectNeuralDisruptionTarget:
        order.text = name_in(game, Bank::battlefield, action.source.get()) + " disrupts "s + name_in(game, Bank::battlefield, action.target.get())
        return order
    if action is GameSelectOrksMusterModel:
        order.text = "Equip model "s + to_string(action.model.get() + 1)
        if action.model.get() == game.board.shared_actions.pick_army.roster.entry.member_index.get():
            order.text = order.text + " (chosen)"s
        return order
    order.text = plain_text(game, action)
    for field of action:
        if field is UnitID:
            # of two units the first is the one that acts already
            let bank = bank_of(game, action)
            order.text = unit_order_name(action) + ": "s + name_in(game, bank, field.get())
            order.unit = -1
            if !same(bank, Bank::embarked):
                order.unit = field.get()
                order.in_reserve = same(bank, Bank::reserves)
        else if field is ModelID:
            order.text = unit_order_name(action) + " "s + to_string(field.get() + 1)
            order.unit = unit_of_model(game, action)
            order.model = field.get()
        else if field is Bool:
            order.text = choice_text(game, action, field)
        else if field is Enum:
            order.text = enum_order_text(game, action)
        else:
            order.text = number_text(game, action)
    return order

fun<A> takes_place(A action) -> Bool:
    if action is GameChooseSite:
        return true
    for field of action:
        if field is BoardPosition or field is TerrainAreaIndex:
            return true
    return false

# Whose orders are listed: those of every unit, or only what a click on one unit
# can give. The other actions are then not even asked whether they are legal.
cls OrdersOf:
    Bool of_one_unit
    Int unit
    Bool in_reserve

# Whether actions of this type can be given with a click on a unit or a model.
fun<A> names_a_unit(A action) -> Bool:
    for field of action:
        if field is UnitID or field is ModelID:
            return true
    return false

fun<A> is_listed(Game game, OrdersOf wanted, A action) -> Bool:
    if !wanted.of_one_unit:
        return true
    for field of action:
        if field is UnitID:
            if field.get() == wanted.unit and same(bank_of(game, action), Bank::reserves) == wanted.in_reserve:
                return true
        else if field is ModelID:
            if unit_of_model(game, action) == wanted.unit:
                return true
    return false

fun<Groups> append_orders(Game game, Groups groups, OrdersOf wanted, Vector<Order> out):
    if groups is ResumptionGroups:
        let waits_on = resumption_group(groups, game.resume_index)
        let at = 0
        let number = 0
        for group of groups:
            if at == waits_on:
                for kind of group:
                    if !takes_place(kind) and (!wanted.of_one_unit or names_a_unit(kind)):
                        for action in enumerate(kind):
                            if is_listed(game, wanted, action):
                                let before = out.size()
                                append_order(game, out, action)
                                if out.size() != before:
                                    out.back().number = number
                            number = number + 1
            at = at + 1

# Finds the action with the number of an order.
fun<Groups> find_numbered(Game game, Groups groups, Int wanted, AnyGameAction out):
    if groups is ResumptionGroups:
        let waits_on = resumption_group(groups, game.resume_index)
        let at = 0
        let number = 0
        for group of groups:
            if at == waits_on:
                for kind of group:
                    if !takes_place(kind):
                        for action in enumerate(kind):
                            if number == wanted:
                                hold(out, action)
                                return
                            number = number + 1
            at = at + 1

fun orders_of(Game game, OrdersOf wanted) -> Vector<Order>:
    let out : Vector<Order>
    if get_current_player(game) < 0:
        return out
    let groups : ResumptionGameAction
    append_orders(game, groups, wanted, out)
    return out

# every order that is legal now, of the player who decides
fun orders(Game game) -> Vector<Order>:
    let all : OrdersOf
    return orders_of(game, all)

# the name of the first action that is legal, as "Choose krunch target"
fun decision_name(Game game) -> String:
    let all = orders(game)
    if all.size() == 0:
        return ""s
    return all[0].kind

# ---- the orders that are buttons

cls OrderButton:
    String text
    # that of its order
    Int number

# the orders without a unit, those that end something last
fun button_orders(Game game) -> Vector<Order>:
    let out : Vector<Order>
    let all = orders(game)
    for i in range(all.size()):
        if all[i].unit == -1 and !all[i].ends:
            out.append(all[i])
    for i in range(all.size()):
        if all[i].unit == -1 and all[i].ends:
            out.append(all[i])
    return out

cls OrderButtons:
    Vector<OrderButton> list

fun choices(Game game) -> OrderButtons:
    let out : OrderButtons
    let buttons = button_orders(game)
    for i in range(buttons.size()):
        let choice : OrderButton
        choice.text = buttons[i].text
        choice.number = buttons[i].number
        out.list.append(choice)
    return out

# What a button does. It is called for every button, so it does not make the list
# again.
fun chosen_order(Game game, Int number) -> AnyGameAction {number >= 0}:
    let out : AnyGameAction
    let groups : ResumptionGameAction
    find_numbered(game, groups, number, out)
    return out

# ---- the orders that are clicks on units

fun find_order(Vector<Order> all, Int unit, Int model, Bool in_reserve) -> Int:
    for i in range(all.size()):
        if all[i].unit == unit and all[i].in_reserve == in_reserve and (all[i].model == -1 or all[i].model == model):
            return i
    return -1

# Those of a click on a unit. Every model and unit in reserve asks for its own.
fun orders_of_unit(Game game, Int unit, Bool in_reserve) -> Vector<Order>:
    let wanted : OrdersOf
    wanted.of_one_unit = true
    wanted.unit = unit
    wanted.in_reserve = in_reserve
    return orders_of(game, wanted)

fun order_of_model(Game game, Int unit, Int model) -> AnyGameAction {find_order(orders_of_unit(game, unit, false), unit, model, false) != -1}:
    let all = orders_of_unit(game, unit, false)
    return all[find_order(all, unit, model, false)].action

fun order_of_reserve(Game game, Int unit) -> AnyGameAction {find_order(orders_of_unit(game, unit, true), unit, -1, true) != -1}:
    let all = orders_of_unit(game, unit, true)
    return all[find_order(all, unit, -1, true)].action
