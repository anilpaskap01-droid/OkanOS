using GubiMod.Options;
using HarmonyLib;

namespace GubiMod.Patches;

[HarmonyPatch(typeof(GameOptionsMenu), nameof(GameOptionsMenu.Initialize))]
internal static class GameOptionsMenuInitializePatch
{
    private static void Postfix(GameOptionsMenu __instance) => LobbyOptionsController.Build(__instance);
}

[HarmonyPatch(typeof(ToggleOption), nameof(ToggleOption.Start))]
internal static class GubiToggleStartPatch
{
    private static bool Prefix(ToggleOption __instance) => !LobbyOptionsController.IsCustom(__instance);
}

[HarmonyPatch(typeof(ToggleOption), nameof(ToggleOption.Initialize))]
internal static class GubiToggleInitializePatch
{
    private static bool Prefix(ToggleOption __instance) => !LobbyOptionsController.IsCustom(__instance);
}

[HarmonyPatch(typeof(ToggleOption), nameof(ToggleOption.FixedUpdate))]
internal static class GubiToggleFixedUpdatePatch
{
    private static bool Prefix(ToggleOption __instance)
    {
        if (!LobbyOptionsController.IsCustom(__instance)) return true;
        LobbyOptionsController.Refresh(__instance);
        return false;
    }
}

[HarmonyPatch(typeof(ToggleOption), nameof(ToggleOption.Toggle))]
internal static class GubiToggleClickPatch
{
    private static bool Prefix(ToggleOption __instance)
    {
        if (!LobbyOptionsController.IsCustom(__instance)) return true;
        LobbyOptionsController.Toggle(__instance);
        return false;
    }
}

[HarmonyPatch(typeof(NumberOption), nameof(NumberOption.Start))]
internal static class GubiNumberStartPatch
{
    private static bool Prefix(NumberOption __instance) => !LobbyOptionsController.IsCustom(__instance);
}

[HarmonyPatch(typeof(NumberOption), nameof(NumberOption.Initialize))]
internal static class GubiNumberInitializePatch
{
    private static bool Prefix(NumberOption __instance) => !LobbyOptionsController.IsCustom(__instance);
}

[HarmonyPatch(typeof(NumberOption), nameof(NumberOption.FixedUpdate))]
internal static class GubiNumberFixedUpdatePatch
{
    private static bool Prefix(NumberOption __instance)
    {
        if (!LobbyOptionsController.IsCustom(__instance)) return true;
        LobbyOptionsController.Refresh(__instance);
        return false;
    }
}

[HarmonyPatch(typeof(NumberOption), nameof(NumberOption.Increase))]
internal static class GubiNumberIncreasePatch
{
    private static bool Prefix(NumberOption __instance)
    {
        if (!LobbyOptionsController.IsCustom(__instance)) return true;
        LobbyOptionsController.ChangeNumber(__instance, 1);
        return false;
    }
}

[HarmonyPatch(typeof(NumberOption), nameof(NumberOption.Decrease))]
internal static class GubiNumberDecreasePatch
{
    private static bool Prefix(NumberOption __instance)
    {
        if (!LobbyOptionsController.IsCustom(__instance)) return true;
        LobbyOptionsController.ChangeNumber(__instance, -1);
        return false;
    }
}
