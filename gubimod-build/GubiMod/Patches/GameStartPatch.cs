using GubiMod.Roles;
using HarmonyLib;

namespace GubiMod.Patches;

[HarmonyPatch(typeof(global::RoleManager), nameof(global::RoleManager.SelectRoles))]
internal static class GameStartPatch
{
    private static void Postfix()
    {
        AssassinRoleManager.AssignAfterVanillaRoles();
    }
}
