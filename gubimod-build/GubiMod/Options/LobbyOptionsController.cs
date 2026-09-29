using System;
using System.Collections.Generic;
using GubiMod.Utils;
using UnityEngine;
using UObject = UnityEngine.Object;

namespace GubiMod.Options;

internal enum GubiOptionKind
{
    AssassinPlayer
}

internal static class LobbyOptionsController
{
    private static readonly HashSet<int> BuiltMenus = new();
    private static readonly Dictionary<int, GubiOptionKind> Numbers = new();

    internal static void Build(GameOptionsMenu menu)
    {
        if (menu == null || menu.settingsContainer == null) return;

        int menuId = menu.GetInstanceID();
        if (!BuiltMenus.Add(menuId))
        {
            RefreshAll();
            return;
        }

        try
        {
            float lowestY = FindLowestOptionY(menu);
            float spacing = Math.Max(0.48f, Math.Abs(GameOptionsMenu.SPACING_Y));
            float headerY = lowestY - spacing * 1.25f;
            float playerY = headerY - spacing;

            CategoryHeaderMasked header = UObject.Instantiate(menu.categoryHeaderOrigin, menu.settingsContainer);
            header.name = "GubiMod_AssassinHeader";
            header.Title.text = "SUİKASTÇI";
            SetY(header.transform, headerY);

            NumberOption? playerSelector = CreateNumber(
                menu,
                "GubiMod_AssassinPlayer",
                "Kim Suikastçı Olsun?",
                GubiOptionKind.AssassinPlayer,
                playerY);

            if (playerSelector != null) menu.Children.Add(playerSelector);

            if (menu.scrollBar != null)
            {
                FloatRange bounds = menu.scrollBar.ContentYBounds;
                menu.scrollBar.SetYBoundsMax(bounds.max + spacing * 2.5f);
            }

            RefreshAll();
        }
        catch (Exception exception)
        {
            GubiLogger.Error("Suikastçı lobi ayarları oluşturulamadı.", exception);
        }
    }

    internal static bool IsCustom(ToggleOption option) => false;

    internal static bool IsCustom(NumberOption option)
    {
        return option != null && Numbers.ContainsKey(option.GetInstanceID());
    }

    internal static void Toggle(ToggleOption option)
    {
    }

    internal static void ChangeNumber(NumberOption option, int delta)
    {
        if (!TryGetNumber(option, out GubiOptionKind kind)) return;

        if (!CanLocalPlayerEdit())
        {
            Refresh(option, kind);
            return;
        }

        if (kind == GubiOptionKind.AssassinPlayer) CycleAssassinPlayer(delta);
        RefreshAll();
    }

    internal static void Refresh(ToggleOption option)
    {
    }

    internal static void Refresh(NumberOption option)
    {
        if (TryGetNumber(option, out GubiOptionKind kind)) Refresh(option, kind);
    }

    private static NumberOption? CreateNumber(
        GameOptionsMenu menu,
        string objectName,
        string title,
        GubiOptionKind kind,
        float y)
    {
        NumberOption? template = FindNumberTemplate(menu);
        if (template == null)
        {
            GubiLogger.Warning("Suikastçı oyuncu seçimi için klonlanacak NumberOption bulunamadı.");
            return null;
        }

        NumberOption option = UObject.Instantiate(template, menu.settingsContainer);
        option.name = objectName;
        if (option.TitleText != null) option.TitleText.text = title;

        SetY(option.transform, y);
        Numbers[option.GetInstanceID()] = kind;
        return option;
    }

    private static NumberOption? FindNumberTemplate(GameOptionsMenu menu)
    {
        if (menu.Children == null) return null;

        for (int index = 0; index < menu.Children.Count; index++)
        {
            OptionBehaviour child = menu.Children[index];
            if (child == null) continue;

            NumberOption? number = child.TryCast<NumberOption>();
            if (number != null) return number;
        }
        return null;
    }

    private static float FindLowestOptionY(GameOptionsMenu menu)
    {
        float lowest = GameOptionsMenu.START_POS_Y;
        if (menu.Children == null) return lowest;

        for (int index = 0; index < menu.Children.Count; index++)
        {
            OptionBehaviour child = menu.Children[index];
            if (child != null) lowest = Math.Min(lowest, child.transform.localPosition.y);
        }

        return lowest;
    }

    private static void SetY(Transform transform, float y)
    {
        Vector3 position = transform.localPosition;
        position.y = y;
        transform.localPosition = position;
        transform.gameObject.SetActive(true);
    }

    private static void RefreshAll()
    {
        foreach (KeyValuePair<int, GubiOptionKind> pair in Numbers)
        {
            NumberOption? option = FindObject<NumberOption>(pair.Key);
            if (option != null) Refresh(option, pair.Value);
        }
    }

    private static T? FindObject<T>(int instanceId) where T : UnityEngine.Object
    {
        UnityEngine.Object? unityObject = UnityEngine.Object.FindObjectFromInstanceID(instanceId);
        return unityObject == null ? null : unityObject.TryCast<T>();
    }

    private static void Refresh(NumberOption option, GubiOptionKind kind)
    {
        string display = kind switch
        {
            GubiOptionKind.AssassinPlayer => GetSelectedAssassinDisplayName(),
            _ => "Rastgele"
        };

        option.Value = 0;
        option.oldValue = 0;
        if (option.ValueText != null) option.ValueText.text = display;

        if (option.TitleText != null)
            option.TitleText.color = CanLocalPlayerEdit() ? Color.white : Color.gray;
    }

    private static void CycleAssassinPlayer(int delta)
    {
        var choices = new List<int> { -1 };

        if (PlayerControl.AllPlayerControls != null)
        {
            for (int index = 0; index < PlayerControl.AllPlayerControls.Count; index++)
            {
                PlayerControl player = PlayerControl.AllPlayerControls[index];
                if (player == null || player.Data == null || player.Data.Disconnected) continue;
                choices.Add(player.PlayerId);
            }
        }

        int current = GubiOptions.SelectedAssassinPlayerId;
        int currentIndex = choices.IndexOf(current);
        if (currentIndex < 0) currentIndex = 0;

        int step = delta >= 0 ? 1 : -1;
        int nextIndex = currentIndex + step;
        if (nextIndex >= choices.Count) nextIndex = 0;
        else if (nextIndex < 0) nextIndex = choices.Count - 1;

        GubiOptions.SelectedAssassinPlayerId = choices[nextIndex];
        GubiLogger.Info($"Assassin player selection: {GetSelectedAssassinDisplayName()}");
    }

    private static string GetSelectedAssassinDisplayName()
    {
        int selectedId = GubiOptions.SelectedAssassinPlayerId;
        if (selectedId < 0) return "Rastgele";

        PlayerControl? player = FindLobbyPlayer((byte)selectedId);
        if (player == null)
        {
            GubiOptions.ResetLobbySelection();
            return "Rastgele";
        }

        try
        {
            if (player.Data != null && !string.IsNullOrWhiteSpace(player.Data.PlayerName))
                return player.Data.PlayerName;
        }
        catch
        {
        }

        return $"Oyuncu {selectedId}";
    }

    private static PlayerControl? FindLobbyPlayer(byte playerId)
    {
        if (PlayerControl.AllPlayerControls == null) return null;

        for (int index = 0; index < PlayerControl.AllPlayerControls.Count; index++)
        {
            PlayerControl player = PlayerControl.AllPlayerControls[index];
            if (player != null && player.PlayerId == playerId && player.Data != null && !player.Data.Disconnected)
                return player;
        }

        return null;
    }

    private static bool TryGetNumber(NumberOption option, out GubiOptionKind kind)
    {
        kind = default;
        return option != null && Numbers.TryGetValue(option.GetInstanceID(), out kind);
    }

    private static bool CanLocalPlayerEdit()
    {
        try { return AmongUsClient.Instance != null && AmongUsClient.Instance.AmHost; }
        catch { return false; }
    }
}
