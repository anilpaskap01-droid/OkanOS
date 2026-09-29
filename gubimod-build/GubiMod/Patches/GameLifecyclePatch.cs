using GubiMod.Options;
using GubiMod.Roles;
using HarmonyLib;

namespace GubiMod.Patches;

[HarmonyPatch(typeof(AmongUsClient), nameof(AmongUsClient.OnGameJoined))]
internal static class GameJoinedPatch
{
    private static void Postfix()
    {
        AssassinRoleManager.Reset();
        GubiOptions.ResetLobbySelection();
    }
}

[HarmonyPatch(typeof(AmongUsClient), nameof(AmongUsClient.OnGameEnd))]
internal static class GameEndedPatch
{
    private static void Postfix()
    {
        AssassinRoleManager.Reset();
    }
}

[HarmonyPatch(typeof(AmongUsClient), nameof(AmongUsClient.OnBecomeHost))]
internal static class HostChangedPatch
{
    private static void Postfix()
    {
        AssassinRoleManager.Reset();
        GubiOptions.ResetLobbySelection();
    }
}
