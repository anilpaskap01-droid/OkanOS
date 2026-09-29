using HarmonyLib;

namespace GubiMod.Patches;

[HarmonyPatch(typeof(VersionShower), nameof(VersionShower.Start))]
internal static class VersionShowerPatch
{
    private const string LoadedText = "GUBI MOD LOADED";

    private static void Postfix(VersionShower __instance)
    {
        if (__instance?.text == null || __instance.text.text.Contains(LoadedText))
        {
            return;
        }

        __instance.text.text += "\n<color=#00FF7F>GUBI MOD LOADED</color>";
    }
}
