using GubiMod.Networking;
using GubiMod.Roles;
using GubiMod.Utils;
using HarmonyLib;

namespace GubiMod.Patches;

[HarmonyPatch(typeof(PlayerControl), nameof(PlayerControl.RpcMurderPlayer))]
internal static class KillPatch
{
    private static bool Prefix(PlayerControl __instance, PlayerControl target, bool didSucceed)
    {
        if (BodylessKillHandler.NormalKillFallbackActive ||
            !didSucceed ||
            __instance == null ||
            target == null ||
            AmongUsClient.Instance == null ||
            !AmongUsClient.Instance.AmHost ||
            !AssassinRole.IsAssassin(__instance))
        {
            return true;
        }

        GubiLogger.Info(
            $"Assassin {AssassinRoleManager.SafeName(__instance)} killed " +
            $"{AssassinRoleManager.SafeName(target)} - Bodyless=True");

        BodylessKillHandler.Execute(__instance, target);
        return false;
    }
}
