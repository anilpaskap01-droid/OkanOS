using GubiMod.Options;
using HarmonyLib;

namespace GubiMod.Patches;

[HarmonyPatch(typeof(RolesSettingsMenu), nameof(RolesSettingsMenu.SetQuotaTab))]
internal static class AssassinRoleQuotaTabPatch
{
    private static void Postfix(RolesSettingsMenu __instance) => AssassinRoleOptionsController.Build(__instance);
}

[HarmonyPatch(typeof(RoleOptionSetting), nameof(RoleOptionSetting.UpdateValuesAndText))]
internal static class AssassinRoleValuesPatch
{
    private static bool Prefix(RoleOptionSetting __instance)
    {
        if (!AssassinRoleOptionsController.IsCustom(__instance)) return true;
        AssassinRoleOptionsController.Refresh(__instance);
        return false;
    }
}

[HarmonyPatch(typeof(RoleOptionSetting), nameof(RoleOptionSetting.IncreaseCount))]
internal static class AssassinRoleIncreaseCountPatch
{
    private static bool Prefix(RoleOptionSetting __instance)
    {
        if (!AssassinRoleOptionsController.IsCustom(__instance)) return true;
        AssassinRoleOptionsController.ChangeCount(__instance, 1);
        return false;
    }
}

[HarmonyPatch(typeof(RoleOptionSetting), nameof(RoleOptionSetting.DecreaseCount))]
internal static class AssassinRoleDecreaseCountPatch
{
    private static bool Prefix(RoleOptionSetting __instance)
    {
        if (!AssassinRoleOptionsController.IsCustom(__instance)) return true;
        AssassinRoleOptionsController.ChangeCount(__instance, -1);
        return false;
    }
}

[HarmonyPatch(typeof(RoleOptionSetting), nameof(RoleOptionSetting.IncreaseChance))]
internal static class AssassinRoleIncreaseChancePatch
{
    private static bool Prefix(RoleOptionSetting __instance)
    {
        if (!AssassinRoleOptionsController.IsCustom(__instance)) return true;
        AssassinRoleOptionsController.ChangeChance(__instance, 1);
        return false;
    }
}

[HarmonyPatch(typeof(RoleOptionSetting), nameof(RoleOptionSetting.DecreaseChance))]
internal static class AssassinRoleDecreaseChancePatch
{
    private static bool Prefix(RoleOptionSetting __instance)
    {
        if (!AssassinRoleOptionsController.IsCustom(__instance)) return true;
        AssassinRoleOptionsController.ChangeChance(__instance, -1);
        return false;
    }
}

[HarmonyPatch(typeof(RoleOptionSetting), nameof(RoleOptionSetting.AdjustCountButtonsActiveState))]
internal static class AssassinRoleCountButtonsPatch
{
    private static bool Prefix(RoleOptionSetting __instance)
    {
        if (!AssassinRoleOptionsController.IsCustom(__instance)) return true;
        AssassinRoleOptionsController.Refresh(__instance);
        return false;
    }
}

[HarmonyPatch(typeof(RoleOptionSetting), nameof(RoleOptionSetting.AdjustChanceButtonsActiveState))]
internal static class AssassinRoleChanceButtonsPatch
{
    private static bool Prefix(RoleOptionSetting __instance)
    {
        if (!AssassinRoleOptionsController.IsCustom(__instance)) return true;
        AssassinRoleOptionsController.Refresh(__instance);
        return false;
    }
}
