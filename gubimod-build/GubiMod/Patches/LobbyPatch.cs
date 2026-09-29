using System;
using GubiMod.Roles;
using GubiMod.Utils;
using HarmonyLib;
using TMPro;
using UnityEngine;
using UObject = UnityEngine.Object;

namespace GubiMod.Patches;

[HarmonyPatch(typeof(GameStartManager), nameof(GameStartManager.Start))]
internal static class LobbyPatch
{
    private static void Postfix(GameStartManager __instance)
    {
        AssassinRoleManager.Reset();

        try
        {
            if (__instance == null || __instance.GameStartText == null)
            {
                return;
            }

            TextMeshPro label = UObject.Instantiate(__instance.GameStartText, __instance.transform);
            label.name = "GubiMod_LobbyLoadedLabel";
            label.text = "<color=#00FF7F>GUBI MOD LOADED</color>";
            label.fontSize = 1.65f;
            label.enableAutoSizing = false;
            label.alignment = TextAlignmentOptions.Center;
            label.sortingOrder = 100;
            label.transform.localScale = Vector3.one;
            label.transform.localPosition = new Vector3(0f, -2.85f, -20f);
            label.gameObject.SetActive(true);
        }
        catch (Exception exception)
        {
            GubiLogger.Error("Lobi yüklenme etiketi oluşturulamadı.", exception);
        }
    }
}
