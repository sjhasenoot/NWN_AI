#include "NW_I0_GENERIC"
#include "our_constants"

// Called every time that the AI needs to take a combat decision. The default is
// a call to the NWN DetermineCombatRound.
void T3_DetermineCombatRound( object oIntruder = OBJECT_INVALID, int nAI_Difficulty = 10 )
{
    DetermineCombatRound( oIntruder, nAI_Difficulty );
}



//current ogre preventing strategy (assigned inside of heartbeat to fighter right)
//right now this makes the ogre prevention guy just stand there, miserrably
void T3_OgrePrevention(){
    string sColor = MyColor( OBJECT_SELF );
    string sMyCirlce = "WP_CIRCLE_" + sColor;
    // SpeakString(IntToString(GetTimer(sMyCirlce)), TALKVOLUME_SHOUT);
    SetLocalString(OBJECT_SELF, "TARGET", sMyCirlce);
}


void T3_UpdateHeatmapPoint(string sLocation, string sDataTarget) {
    object oLocation = GetObjectByTag(sLocation);

    // Get number of players on altar (+2)
    int iNEnemies_onAltar = CheckEnemyGroupingOnTarget(oLocation,2.0); // What should the distance be?
    int iNAllies_onAltar = CheckFriendlyFireOnTarget(oLocation,2.0);
    float fEnemyScore = IntToFloat(iNEnemies_onAltar) * 2.0;
    float fAllyScore = IntToFloat(iNAllies_onAltar) * 2.0;

    // // Get number of players near altar (+1)
    int iNEnemies_nearAltar = CheckEnemyGroupingOnTarget(oLocation,10.0) - iNEnemies_onAltar; // What should the distance be?
    int iNAllies_nearAltar = CheckFriendlyFireOnTarget(oLocation,10.0) - iNAllies_onAltar;
    fEnemyScore = fEnemyScore + IntToFloat(iNEnemies_nearAltar);
    fAllyScore = fAllyScore + IntToFloat(iNAllies_nearAltar);

    // Get number of players in vague vicinity of altar (+.5)
    int iNEnemies_vagueVicinity = CheckEnemyGroupingOnTarget(oLocation,20.0) - iNEnemies_onAltar - iNEnemies_nearAltar; // What should the distance be?
    int iNAllies_vagueVicinity = CheckFriendlyFireOnTarget(oLocation,20.0) - iNAllies_onAltar - iNAllies_nearAltar;
    fEnemyScore = fEnemyScore + IntToFloat(iNEnemies_vagueVicinity) * 0.5;
    fAllyScore = fAllyScore + iNAllies_vagueVicinity * 0.5;

    SetLocalFloat(GetObjectByTag(sDataTarget), sLocation + "_ENEMY", fEnemyScore);
    SetLocalFloat(GetObjectByTag(sDataTarget), sLocation + "_ALLY", fAllyScore);
    SetLocalFloat(GetObjectByTag(sDataTarget), sLocation + "_COMBINED", fAllyScore - fEnemyScore);
    // SpeakString(sLocation+" (Heatmap): "+FloatToString(GetLocalFloat(GetObjectByTag(sDataTarget), sLocation + "_ENEMY")), TALKVOLUME_SHOUT);
}


float T3_GetTargetValue(object oData, string sWaypoint,
                        float fBias, float fDistanceRate, float fMaxDistancePenalty)
{
    float fScore = GetLocalFloat(oData, sWaypoint + "_COMBINED");

    // Bias toward zero; clamp if the bias crosses zero.
    if (fScore > 0.0) {
        fScore += 5.0; // Adds a base score so that biases can have a bigger effect on decisionmaking (didn't work as a parameter for some reason but can be changed)
        fScore -= fBias;
        if (fScore < 0.0) fScore = 0.0;
    } else if (fScore < 0.0) {
        fScore -= 5.0; // See comment above
        fScore += fBias;
        if (fScore > 0.0) fScore = 0.0;
    }

    // Square the transformed score; cap the distance penalty.
    float fValue = fScore * fScore;
    float fDistancePenalty = GetDistanceBetween(
        OBJECT_SELF, GetObjectByTag(sWaypoint)
    ) * fDistanceRate;

    if (fDistancePenalty > fMaxDistancePenalty)
        fDistancePenalty = fMaxDistancePenalty;

    return fValue + fDistancePenalty;
}


// Decides what target to send a character to, depending on the heatmap values and provided weights
string T3_GetTarget(
    float fWPBias_CircleRed = 0.0,
    float fWPBias_Altar_Red_1 = 0.0,
    float fWPBias_Altar_Red_2 = 0.0,
    float fWPBias_Doubler = 0.0,
    float fWPBias_Altar_Blue_1 = 0.0,
    float fWPBias_Altar_Blue_2 = 0.0,
    float fWPBias_CircleBlue = 0.0,
    float fDistanceRate = 0.1,
    float fMaxDistancePenalty = 5.0
)
{
    object oData = GetObjectByTag("WP_" + MyColor() + "_4");

    string sBestTarget = "";
    float fBestValue = 1000000.0; // This is a cost value, we want this to be as low as possible
    float fValue;

    fValue = T3_GetTargetValue(
        oData, "WP_CIRCLE_RED",
        fWPBias_CircleRed, fDistanceRate, fMaxDistancePenalty
    );
    if (fValue < fBestValue) {
        fBestValue = fValue;
        sBestTarget = "WP_CIRCLE_RED";
    }

    fValue = T3_GetTargetValue(
        oData, "WP_ALTAR_RED_1",
        fWPBias_Altar_Red_1, fDistanceRate, fMaxDistancePenalty
    );
    if (fValue < fBestValue) {
        fBestValue = fValue;
        sBestTarget = "WP_ALTAR_RED_1";
    }

    fValue = T3_GetTargetValue(
        oData, "WP_ALTAR_RED_2",
        fWPBias_Altar_Red_2, fDistanceRate, fMaxDistancePenalty
    );
    if (fValue < fBestValue) {
        fBestValue = fValue;
        sBestTarget = "WP_ALTAR_RED_2";
    }

    fValue = T3_GetTargetValue(
        oData, "WP_DOUBLER",
        fWPBias_Doubler, fDistanceRate, fMaxDistancePenalty
    );
    if (fValue < fBestValue) {
        fBestValue = fValue;
        sBestTarget = "WP_DOUBLER";
    }

    fValue = T3_GetTargetValue(
        oData, "WP_ALTAR_BLUE_1",
        fWPBias_Altar_Blue_1, fDistanceRate, fMaxDistancePenalty
    );
    if (fValue < fBestValue) {
        fBestValue = fValue;
        sBestTarget = "WP_ALTAR_BLUE_1";
    }

    fValue = T3_GetTargetValue(
        oData, "WP_ALTAR_BLUE_2",
        fWPBias_Altar_Blue_2, fDistanceRate, fMaxDistancePenalty
    );
    if (fValue < fBestValue) {
        fBestValue = fValue;
        sBestTarget = "WP_ALTAR_BLUE_2";
    }

    fValue = T3_GetTargetValue(
        oData, "WP_CIRCLE_BLUE",
        fWPBias_CircleBlue, fDistanceRate, fMaxDistancePenalty
    );
    if (fValue < fBestValue) {
        fBestValue = fValue;
        sBestTarget = "WP_CIRCLE_BLUE";
    }

    return sBestTarget;
}

void T3_UpdateHeatmap() {
    // For each waypoint
        // Get number of players on altar (+2)
        // Get number of players near altar (+1)
        // Get number of players in vague vicinity of altar (+.5)

    string sDataTarget = "WP_" + MyColor() + "_4";
    string sLocation = "";

    sLocation = "WP_CIRCLE_RED" ;
    T3_UpdateHeatmapPoint(sLocation, sDataTarget);

    sLocation = "WP_ALTAR_RED_1";
    T3_UpdateHeatmapPoint(sLocation, sDataTarget);

    sLocation = "WP_ALTAR_RED_2";
    T3_UpdateHeatmapPoint(sLocation, sDataTarget);

    sLocation = "WP_DOUBLER";
    T3_UpdateHeatmapPoint(sLocation, sDataTarget);

    sLocation = "WP_ALTAR_BLUE_2";
    T3_UpdateHeatmapPoint(sLocation, sDataTarget);

    sLocation = "WP_ALTAR_BLUE_1";
    T3_UpdateHeatmapPoint(sLocation, sDataTarget);

    sLocation = "WP_CIRCLE_BLUE";
    T3_UpdateHeatmapPoint(sLocation, sDataTarget);
}

void T3_DisplayHeatmapValue (string sWpName, int iXLocationMod = 0, int iYLocationMod = 0,  int nFadeOut = 0x00000000) {
    object oData = GetObjectByTag("WP_" + MyColor() + "_4");

    int iScoreColor;
    int iLocAddition = 20;

    float iScoreAlly = GetLocalFloat(oData, sWpName+"_ALLY"); // Fetch Ally control score of node
    float iScoreEnemy = GetLocalFloat(oData, sWpName+"_ENEMY"); // Fetch Ally control score of node
    float iScoreCombined = GetLocalFloat(oData, sWpName+"_COMBINED");

    if (iScoreCombined > 5.0) {
        iScoreColor = GetLocalInt(oData, "COLOR_"+MyColor());
    } else if (iScoreCombined > 0.0) {
        iScoreColor = GetLocalInt(oData, "COLOR_DARK_"+MyColor());
    } else if (iScoreCombined == 0.0 & iScoreAlly != 0.0) {
        iScoreColor = GetLocalInt(oData, "COLOR_PURPLE");
    }  else if (iScoreCombined == 0.0) {
        iScoreColor = GetLocalInt(oData, "COLOR_WHITE");
    } else if (iScoreCombined < -5.0) {
        iScoreColor = GetLocalInt(oData, "COLOR_"+OpponentColor());
    } else if (iScoreCombined < 0.0) {
        iScoreColor = GetLocalInt(oData, "COLOR_DARK_"+OpponentColor());
    } else {
        iScoreColor = GetLocalInt(oData, "COLOR_WHITE");
    }

    PostString(GetFirstPC(), FloatToString(iScoreCombined, 2, 1), 65 + iXLocationMod + (MyColor() == "RED") * iLocAddition , 0 + iYLocationMod, SCREEN_ANCHOR_CENTER , 60.0, iScoreColor, nFadeOut);

}

void T3_DisplayHeatmap() {
    return; // Disabled for submission!
    // With help from: https://nwnlexicon.com/PostString
    object oData = GetObjectByTag("WP_" + MyColor() + "_4");
    int nFadeOut = 0x00000000;

    // Custom location for different items in heatmap display
    int iLocAddition = 20;
    int iLineWidth = 3;

    PostString(GetFirstPC(), MyColor(), 65 + (MyColor() == "RED") * iLocAddition , 0, SCREEN_ANCHOR_CENTER , 60.0, GetLocalInt(oData, "COLOR_" + MyColor()), nFadeOut);

    // WP_CIRCLE_RED
    T3_DisplayHeatmapValue("WP_CIRCLE_RED", 0, iLineWidth * 1);

    // WP_ALTAR_RED_1
    T3_DisplayHeatmapValue("WP_ALTAR_RED_1", -5, iLineWidth * 2);

    // WP_ALTAR_RED_2
    T3_DisplayHeatmapValue("WP_ALTAR_RED_2", 5, iLineWidth * 2);

    // WP_DOUBLER
    T3_DisplayHeatmapValue("WP_DOUBLER", 0, iLineWidth * 3 );

    // WP_ALTAR_BLUE_2
    T3_DisplayHeatmapValue("WP_ALTAR_BLUE_2", -5, iLineWidth * 4);

    // WP_ALTAR_BLUE_1
    T3_DisplayHeatmapValue("WP_ALTAR_BLUE_1", 5, iLineWidth * 4 );

    // WP_CIRCLE_BLUE
    T3_DisplayHeatmapValue("WP_CIRCLE_BLUE", 0, iLineWidth * 5);
}

// Called every heartbeat (i.e., every six seconds).
void T3_HeartBeat()
{
    if (IsMaster()) {
        T3_UpdateHeatmap();
        T3_DisplayHeatmap();
    }


    //tells a specific NPC to prevent ogre from spawning and also to use raged weapon when standing on the spawner
    if(IsFighterRight(OBJECT_SELF)){
        T3_OgrePrevention();
        ActionEquipMostDamagingRanged(OBJECT_SELF);
    }

    // i don't actually know if this does anything, but in THEORY this makes the clerric heal their party members. the question is if the other npcs are considered a "party member" by the game and I don't know how to check for that
    if(IsCleric(OBJECT_SELF)){
        TalentHeal();
    }

    if (GetIsInCombat())
        return;

    string sTarget = GetLocalString( OBJECT_SELF, "TARGET" );

    if (sTarget == "")
        return;

    object oTarget = GetObjectByTag( sTarget );
    if (!GetIsObjectValid( oTarget ))
        return;

    // If there is a member of my own team close to the target and closer than me,
    // and no enemy is closer and this other member is not in combat and
    // has the same target, then choose a new target.
    float fToTarget = GetDistanceToObject( oTarget );
    int i = 1;
    int bNewTarget = FALSE;
    object oCreature = GetNearestObjectToLocation( OBJECT_TYPE_CREATURE, GetLocation( oTarget ), i );
    while (GetIsObjectValid( oCreature ))
    {
        if (GetLocation( oCreature ) == GetLocation( OBJECT_SELF ))
            break;
        if (GetDistanceBetween( oCreature, oTarget ) > fToTarget)
            break;
        if (GetDistanceBetween( oCreature, oTarget ) > 5.0)
            break;
        if (!SameTeam( oCreature ))
            break;
        if (GetIsInCombat( oCreature ))
            break;
        if (GetLocalString( oCreature, "TARGET" ) == sTarget)
        {
            bNewTarget = TRUE;
            break;
        }
        ++i;
        oCreature = GetNearestObjectToLocation( OBJECT_TYPE_CREATURE, GetLocation( oTarget ), i );
    }

    if (bNewTarget)
    {
        float fIsBlue = IntToFloat(MyColor()=="BLUE");
        float fIsRed = IntToFloat(MyColor()=="RED");

        sTarget = T3_GetTarget(
        fIsBlue * -50.0 - 1.0,
        fIsRed * 3.0 + 1.5 * IntToFloat(ClaimerOf(ALTAR_RED_1) == "") + 0.5,
    fIsRed * 3.0 + 1.50 * IntToFloat(ClaimerOf(ALTAR_RED_2) == "") + 0.5,
        3.0 + 2.0 * IntToFloat(ClaimerOf(DOUBLER) == ""),
        fIsBlue * 3.0 + 1.50 * IntToFloat(ClaimerOf(ALTAR_BLUE_1) == "") + 0.5,
        fIsBlue * 3.0 + 1.50 * IntToFloat(ClaimerOf(ALTAR_BLUE_2) == "") + 0.5,
        fIsRed * -50.0 - 1.0
    );
        SetLocalString( OBJECT_SELF, "TARGET", sTarget );
        oTarget = GetObjectByTag( sTarget );
        if (!GetIsObjectValid( oTarget ))
            return;
        fToTarget = GetDistanceToObject( oTarget );
    }

    if (fToTarget > 1.0)
        ActionMoveToLocation( GetLocation( oTarget ), TRUE );
        //ActionMoveToLocation(GetLocation(GetObjectByTag(WpClosestAltarRight(OBJECT_SELF))), TRUE);
    return;
}

// Called when the NPC is spawned.
void T3_Spawn()
{
    // Default target for first heartbeat
    string sTarget = WpClosestAltarRight(OBJECT_SELF);
    if (IsWizardLeft(OBJECT_SELF))
        sTarget = WpDoubler();
    if (IsWizardRight(OBJECT_SELF))
        sTarget = WpClosestAltarRight(OBJECT_SELF);
    if (IsClericLeft(OBJECT_SELF))
        sTarget = WpClosestAltarLeft(OBJECT_SELF);
    if (IsClericRight(OBJECT_SELF))
        sTarget = WpDoubler();
    if (IsFighterLeft(OBJECT_SELF))
        sTarget = WpClosestAltarLeft(OBJECT_SELF);
    if (IsFighterRight(OBJECT_SELF))
        sTarget = WpDoubler();
    if (IsMaster(OBJECT_SELF))
        sTarget = WpClosestAltarRight(OBJECT_SELF);

    SetLocalString( OBJECT_SELF, "TARGET", sTarget );
    ActionMoveToLocation( GetLocation( GetObjectByTag( GetLocalString(OBJECT_SELF, "TARGET") ) ), TRUE );

    // Set colors (doesn't work in Initialize function for some reason, so it's here.)
    int nColourRed = 0xFF0000FF;
    int nColourBlue = 0x0000FFFF;
    int nColourDarkRed = 0x9B0000FF;
    int nColourGray = 0xFF808080;
    int nColourWhite = 0xFFFFFFFF;
    int nColourDarkBlue = 0x00009BFF;
    int nColourPurple = 0x800080FF;

    SetLocalInt(GetObjectByTag("WP_" + MyColor() + "_4"), "COLOR_RED", nColourRed);
    SetLocalInt(GetObjectByTag("WP_" + MyColor() + "_4"), "COLOR_BLUE", nColourBlue);
    SetLocalInt(GetObjectByTag("WP_" + MyColor() + "_4"), "COLOR_DARK_RED", nColourDarkRed);
    SetLocalInt(GetObjectByTag("WP_" + MyColor() + "_4"), "COLOR_DARK_BLUE", nColourDarkBlue);
    SetLocalInt(GetObjectByTag("WP_" + MyColor() + "_4"), "COLOR_WHITE", nColourWhite);
    SetLocalInt(GetObjectByTag("WP_" + MyColor() + "_4"), "COLOR_PURPLE", nColourPurple);
}


// // Called when the NPC is actively being attacked.
// void T3_In_Battle()
// {
//     if (IsWizard(OBJECT_SELF)){
//         int nIndex;
//         for (nIndex = 1; nIndex <= 3; nIndex++)
//             {
//                 SpeakString("AAAAAAa! I wanna leave!", TALKVOLUME_SHOUT);
//                 TalentFlee(GetLastAttacker(OBJECT_SELF));
//             }
//     }
// }

// This function is called when certain events take place, after the standard
// NWN handling of these events has been performed.
void T3_UserDefined( int Event )
{
    switch (Event)
    {
        // The NPC has just been attacked.
        case EVENT_ATTACKED:
            break;

        // The NPC was damaged.
        case EVENT_DAMAGED:
            break;

        // At the end of one round of combat.
        case EVENT_END_COMBAT_ROUND:
            //T3_In_Battle();
            break;

        // Every heartbeat (i.e., every six seconds).
        case EVENT_HEARTBEAT:
            T3_HeartBeat();
            break;

        // Whenever the NPC perceives a new creature.
        case EVENT_PERCEIVE:
            break;

        // When a spell is cast at the NPC.
        case EVENT_SPELL_CAST_AT:
            break;

        // Whenever the NPC's inventory is disturbed.
        case EVENT_DISTURBED:
            break;

        // Whenever the NPC dies.
        case EVENT_DEATH:
            // SpeakString("Wilhelm scream");
            break;

        // When the NPC has just been spawned.
        case EVENT_SPAWN:
            T3_Spawn();
            break;

        // Called once for each team per 6 seconds.
        // Note: You cannot use SpeakString() in this event as the caller is not an object.
        // Instead, if you want to show a text above a create oPC, use FloatingTextStringOnCreature().
        case EVENT_AREA:
            //object oPC = GetFirstPC();
            //FloatingTextStringOnCreature( "T3 Area Event", oPC, FALSE );
            break;
    }

    return;
}

// Called when the fight starts, just before the initial spawning.
void T3_Initialize( string sColor )
{
    SetTeamName( sColor, "PaninisStopOgre-" + GetStringLowerCase( sColor ) );

}
