import bounded_arg
import string

# Source-backed name catalog only, not profiles/stats or faction grants.
# See doc/factions/orks/orks-named-identities.tsv and the 67-datasheet audit.
# IDs are append-only within a storage schema; stored fields use standard
# LinearlyDistributedInt rather than one-hot catalog enums.
const MAX_DATASHEETCODE = 102
using DatasheetCode = LinearlyDistributedInt<0, MAX_DATASHEETCODE>

enum OrksDatasheet:
    unknown
    bannernob
    battlewagon
    beast_snagga_boyz
    beastboss
    beastboss_on_squigosaur
    big_mek
    big_mek_dakkarig
    big_mek_in_mega_armour
    big_mek_with_shokk_attack_gun
    big_trakk
    big_ed_bossbunka
    bigboss
    blitza_bommer
    boss_snikrot
    boss_zagstruk
    boyz
    breaka_boyz
    burna_boyz
    burna_bommer
    dakkajet
    deff_dread
    deffkilla_wartrike
    deffkoptas
    flash_gitz
    gargantuan_squiggoth
    ghazghkull_thraka
    gorkanaut
    gretchin
    grot_mega_tank
    grot_tanks
    gunwagon
    hunta_rig
    kaptin_badrukk
    kill_rig
    kill_tank
    killa_kans
    kommandos
    lifta_wagon
    lootas
    mad_dok_grotsnik
    meganobz
    mek
    mek_gunz
    mekboy_workshop
    morkanaut
    mozrog_skragbad
    nazdreg
    nobz
    painboss
    painboy
    rukkatrukk_squigbuggies
    runtherd
    squighog_boyz
    stompa
    stormboyz
    tankbustas
    trukk
    warbikers
    warboss
    warboss_in_mega_armour
    warboss_on_warbike
    warbuggies
    wartrakks
    wazbom_blastajet
    wazdakka_gutsmek
    weirdboy
    zodgrod_wortsnagga

    # Source labels are metadata; identities are compact standard bounded codes.
    fun label() -> StringLiteral:
        if self.value == OrksDatasheet::unknown.value:
            return "Unknown"
        if self.value == OrksDatasheet::bannernob.value:
            return "Bannernob"
        if self.value == OrksDatasheet::battlewagon.value:
            return "Battlewagon"
        if self.value == OrksDatasheet::beast_snagga_boyz.value:
            return "Beast Snagga Boyz"
        if self.value == OrksDatasheet::beastboss.value:
            return "Beastboss"
        if self.value == OrksDatasheet::beastboss_on_squigosaur.value:
            return "Beastboss on Squigosaur"
        if self.value == OrksDatasheet::big_mek.value:
            return "Big Mek"
        if self.value == OrksDatasheet::big_mek_dakkarig.value:
            return "Big Mek Dakkarig"
        if self.value == OrksDatasheet::big_mek_in_mega_armour.value:
            return "Big Mek In Mega Armour"
        if self.value == OrksDatasheet::big_mek_with_shokk_attack_gun.value:
            return "Big Mek With Shokk Attack Gun"
        if self.value == OrksDatasheet::big_trakk.value:
            return "Big Trakk"
        if self.value == OrksDatasheet::big_ed_bossbunka.value:
            return "Big’ed Bossbunka"
        if self.value == OrksDatasheet::bigboss.value:
            return "Bigboss"
        if self.value == OrksDatasheet::blitza_bommer.value:
            return "Blitza-bommer"
        if self.value == OrksDatasheet::boss_snikrot.value:
            return "Boss Snikrot"
        if self.value == OrksDatasheet::boss_zagstruk.value:
            return "Boss Zagstruk"
        if self.value == OrksDatasheet::boyz.value:
            return "Boyz"
        if self.value == OrksDatasheet::breaka_boyz.value:
            return "Breaka Boyz"
        if self.value == OrksDatasheet::burna_boyz.value:
            return "Burna Boyz"
        if self.value == OrksDatasheet::burna_bommer.value:
            return "Burna-bommer"
        if self.value == OrksDatasheet::dakkajet.value:
            return "Dakkajet"
        if self.value == OrksDatasheet::deff_dread.value:
            return "Deff Dread"
        if self.value == OrksDatasheet::deffkilla_wartrike.value:
            return "Deffkilla Wartrike"
        if self.value == OrksDatasheet::deffkoptas.value:
            return "Deffkoptas"
        if self.value == OrksDatasheet::flash_gitz.value:
            return "Flash Gitz"
        if self.value == OrksDatasheet::gargantuan_squiggoth.value:
            return "Gargantuan Squiggoth"
        if self.value == OrksDatasheet::ghazghkull_thraka.value:
            return "Ghazghkull Thraka"
        if self.value == OrksDatasheet::gorkanaut.value:
            return "Gorkanaut"
        if self.value == OrksDatasheet::gretchin.value:
            return "Gretchin"
        if self.value == OrksDatasheet::grot_mega_tank.value:
            return "Grot Mega-tank"
        if self.value == OrksDatasheet::grot_tanks.value:
            return "Grot Tanks"
        if self.value == OrksDatasheet::gunwagon.value:
            return "Gunwagon"
        if self.value == OrksDatasheet::hunta_rig.value:
            return "Hunta Rig"
        if self.value == OrksDatasheet::kaptin_badrukk.value:
            return "Kaptin Badrukk"
        if self.value == OrksDatasheet::kill_rig.value:
            return "Kill Rig"
        if self.value == OrksDatasheet::kill_tank.value:
            return "Kill Tank"
        if self.value == OrksDatasheet::killa_kans.value:
            return "Killa Kans"
        if self.value == OrksDatasheet::kommandos.value:
            return "Kommandos"
        if self.value == OrksDatasheet::lifta_wagon.value:
            return "Lifta Wagon"
        if self.value == OrksDatasheet::lootas.value:
            return "Lootas"
        if self.value == OrksDatasheet::mad_dok_grotsnik.value:
            return "Mad Dok Grotsnik"
        if self.value == OrksDatasheet::meganobz.value:
            return "Meganobz"
        if self.value == OrksDatasheet::mek.value:
            return "Mek"
        if self.value == OrksDatasheet::mek_gunz.value:
            return "Mek Gunz"
        if self.value == OrksDatasheet::mekboy_workshop.value:
            return "Mekboy Workshop"
        if self.value == OrksDatasheet::morkanaut.value:
            return "Morkanaut"
        if self.value == OrksDatasheet::mozrog_skragbad.value:
            return "Mozrog Skragbad"
        if self.value == OrksDatasheet::nazdreg.value:
            return "Nazdreg"
        if self.value == OrksDatasheet::nobz.value:
            return "Nobz"
        if self.value == OrksDatasheet::painboss.value:
            return "Painboss"
        if self.value == OrksDatasheet::painboy.value:
            return "Painboy"
        if self.value == OrksDatasheet::rukkatrukk_squigbuggies.value:
            return "Rukkatrukk Squigbuggies"
        if self.value == OrksDatasheet::runtherd.value:
            return "Runtherd"
        if self.value == OrksDatasheet::squighog_boyz.value:
            return "Squighog Boyz"
        if self.value == OrksDatasheet::stompa.value:
            return "Stompa"
        if self.value == OrksDatasheet::stormboyz.value:
            return "Stormboyz"
        if self.value == OrksDatasheet::tankbustas.value:
            return "Tankbustas"
        if self.value == OrksDatasheet::trukk.value:
            return "Trukk"
        if self.value == OrksDatasheet::warbikers.value:
            return "Warbikers"
        if self.value == OrksDatasheet::warboss.value:
            return "Warboss"
        if self.value == OrksDatasheet::warboss_in_mega_armour.value:
            return "Warboss In Mega Armour"
        if self.value == OrksDatasheet::warboss_on_warbike.value:
            return "Warboss on Warbike"
        if self.value == OrksDatasheet::warbuggies.value:
            return "Warbuggies"
        if self.value == OrksDatasheet::wartrakks.value:
            return "Wartrakks"
        if self.value == OrksDatasheet::wazbom_blastajet.value:
            return "Wazbom Blastajet"
        if self.value == OrksDatasheet::wazdakka_gutsmek.value:
            return "Wazdakka Gutsmek"
        if self.value == OrksDatasheet::weirdboy.value:
            return "Weirdboy"
        if self.value == OrksDatasheet::zodgrod_wortsnagga.value:
            return "Zodgrod Wortsnagga"
        return "Invalid"

# The non-Forge-World datasheets of the Adeptus Custodes. Their codes follow
# those of the Orks, so that one bounded code names any datasheet.
# https://wahapedia.ru/wh40k11ed/factions/adeptus-custodes/
enum CustodesDatasheet:
    unknown
    aleya
    allarus_custodians
    anathema_psykana_rhino
    aquilon_terminators_with_solarite_power_gauntlets
    aquilon_terminators_with_solarite_power_talons
    blade_champion
    caladius_annihilator_grav_tank
    caladius_grav_tank
    contemptor_achillus_dreadnought
    contemptor_galatus_dreadnought
    coronus_grav_carrier
    custodian_guard_sodality_with_adrasite_spears
    custodian_guard_sodality_with_pyrithite_spears
    custodian_guard_sodality
    custodian_wardens
    gyrfalcon_jetbike_sodality
    knight_centura
    pallas_grav_attack
    prosecutor_squad
    sagittarum_custodians_sodality
    sentinel_guard_sodality
    shield_captain_in_allarus_terminator_armour
    shield_captain_on_dawneagle_jetbike
    shield_captain
    telemon_heavy_dreadnought
    trajann_valoris
    valerian
    venatari_with_kinetic_destroyers
    venatari_with_verutum_lances
    venerable_contemptor_dreadnought
    venerable_land_raider
    vertus_praetors
    vigilator_squad
    witchseeker_squad

    # The name printed on the datasheet.
    fun label() -> StringLiteral:
        if self.value == CustodesDatasheet::aleya.value:
            return "Aleya"
        if self.value == CustodesDatasheet::allarus_custodians.value:
            return "Allarus Custodians"
        if self.value == CustodesDatasheet::anathema_psykana_rhino.value:
            return "Anathema Psykana Rhino"
        if self.value == CustodesDatasheet::aquilon_terminators_with_solarite_power_gauntlets.value:
            return "Aquilon Terminators with Solarite Power Gauntlets"
        if self.value == CustodesDatasheet::aquilon_terminators_with_solarite_power_talons.value:
            return "Aquilon Terminators with Solarite Power Talons"
        if self.value == CustodesDatasheet::blade_champion.value:
            return "Blade Champion"
        if self.value == CustodesDatasheet::caladius_annihilator_grav_tank.value:
            return "Caladius Annihilator Grav-tank"
        if self.value == CustodesDatasheet::caladius_grav_tank.value:
            return "Caladius Grav-tank"
        if self.value == CustodesDatasheet::contemptor_achillus_dreadnought.value:
            return "Contemptor-Achillus Dreadnought"
        if self.value == CustodesDatasheet::contemptor_galatus_dreadnought.value:
            return "Contemptor-Galatus Dreadnought"
        if self.value == CustodesDatasheet::coronus_grav_carrier.value:
            return "Coronus Grav-Carrier"
        if self.value == CustodesDatasheet::custodian_guard_sodality_with_adrasite_spears.value:
            return "Custodian Guard Sodality with Adrasite Spears"
        if self.value == CustodesDatasheet::custodian_guard_sodality_with_pyrithite_spears.value:
            return "Custodian Guard Sodality with Pyrithite Spears"
        if self.value == CustodesDatasheet::custodian_guard_sodality.value:
            return "Custodian Guard Sodality"
        if self.value == CustodesDatasheet::custodian_wardens.value:
            return "Custodian Wardens"
        if self.value == CustodesDatasheet::gyrfalcon_jetbike_sodality.value:
            return "Gyrfalcon Jetbike Sodality"
        if self.value == CustodesDatasheet::knight_centura.value:
            return "Knight-Centura"
        if self.value == CustodesDatasheet::pallas_grav_attack.value:
            return "Pallas Grav-Attack"
        if self.value == CustodesDatasheet::prosecutor_squad.value:
            return "Prosecutor Squad"
        if self.value == CustodesDatasheet::sagittarum_custodians_sodality.value:
            return "Sagittarum Custodians Sodality"
        if self.value == CustodesDatasheet::sentinel_guard_sodality.value:
            return "Sentinel Guard Sodality"
        if self.value == CustodesDatasheet::shield_captain_in_allarus_terminator_armour.value:
            return "Shield-Captain in Allarus Terminator Armour"
        if self.value == CustodesDatasheet::shield_captain_on_dawneagle_jetbike.value:
            return "Shield-Captain on Dawneagle Jetbike"
        if self.value == CustodesDatasheet::shield_captain.value:
            return "Shield-Captain"
        if self.value == CustodesDatasheet::telemon_heavy_dreadnought.value:
            return "Telemon Heavy Dreadnought"
        if self.value == CustodesDatasheet::trajann_valoris.value:
            return "Trajann Valoris"
        if self.value == CustodesDatasheet::valerian.value:
            return "Valerian"
        if self.value == CustodesDatasheet::venatari_with_kinetic_destroyers.value:
            return "Venatari with Kinetic Destroyers"
        if self.value == CustodesDatasheet::venatari_with_verutum_lances.value:
            return "Venatari with Verutum Lances"
        if self.value == CustodesDatasheet::venerable_contemptor_dreadnought.value:
            return "Venerable Contemptor Dreadnought"
        if self.value == CustodesDatasheet::venerable_land_raider.value:
            return "Venerable Land Raider"
        if self.value == CustodesDatasheet::vertus_praetors.value:
            return "Vertus Praetors"
        if self.value == CustodesDatasheet::vigilator_squad.value:
            return "Vigilator Squad"
        if self.value == CustodesDatasheet::witchseeker_squad.value:
            return "Witchseeker Squad"
        return "Unknown"

    fun equal(CustodesDatasheet other) -> Bool:
        return self.value == other.value

    fun not_equal(CustodesDatasheet other) -> Bool:
        return self.value != other.value

    # The shared code of this datasheet; unknown is 0 for every faction.
    fun code() -> Int:
        if self.value == 0:
            return 0
        return self.value + 67
