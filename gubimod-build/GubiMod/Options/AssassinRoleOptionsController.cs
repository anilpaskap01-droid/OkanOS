using System;
using System.Collections.Generic;
using GubiMod.Utils;
using UnityEngine;
using UObject = UnityEngine.Object;

namespace GubiMod.Options;

internal static class AssassinRoleOptionsController
{
    private const string RowName = "GubiMod_AssassinRoleOption";
    private const string DisplayName = "Assassin";
    private const int MaxAssassins = 3;
    private const int ChanceStep = 10;
    private static readonly HashSet<int> AssassinRows = new();

    internal static void Build(RolesSettingsMenu menu)
    {
        if (menu == null || menu.roleChances == null) return;

        try
        {
            RoleOptionSetting? existing = FindExistingRow(menu);
            if (existing != null)
            {
                Register(existing);
                EnsureListed(menu, existing);
                Refresh(existing);
                return;
            }

            RoleOptionSetting? lastImpostor = FindLastImpostorRow(menu);
            if (lastImpostor == null)
            {
                GubiLogger.Warning("Impostor Roles listesinde klonlanacak vanilla rol satırı bulunamadı.");
                return;
            }

            Transform parent = lastImpostor.transform.parent;
            float rowHeight = Math.Max(0.55f, Math.Abs(RolesSettingsMenu.Y_OFFSET));
            float insertY = lastImpostor.transform.localPosition.y - rowHeight;
            MakeRoomBelow(parent, menu.roleOptionSettingOrigin?.transform, insertY, rowHeight);

            RoleOptionSetting row = UObject.Instantiate(lastImpostor, parent);
            row.name = RowName;
            Register(row);

            Vector3 position = lastImpostor.transform.localPosition;
            position.y = insertY;
            row.transform.localPosition = position;
            row.gameObject.SetActive(true);

            EnsureListed(menu, row);
            AddControllerSelectables(menu, row);
            ExtendScrollBounds(menu, rowHeight);
            Refresh(row);

            GubiLogger.Info("Assassin role option added to Impostor Roles.");
        }
        catch (Exception exception)
        {
            GubiLogger.Error("Assassin rol ayarı Impostor Roles sekmesine eklenemedi.", exception);
        }
    }

    internal static bool IsCustom(RoleOptionSetting? option)
    {
        if (option == null) return false;
        if (option.name == RowName)
        {
            Register(option);
            return true;
        }
        return AssassinRows.Contains(option.GetInstanceID());
    }

    internal static void ChangeCount(RoleOptionSetting option, int delta)
    {
        if (!IsCustom(option)) return;
        if (CanEdit())
        {
            GubiOptions.AssassinCount = Math.Max(0, Math.Min(MaxAssassins, GubiOptions.AssassinCount + delta));
        }
        Refresh(option);
    }

    internal static void ChangeChance(RoleOptionSetting option, int delta)
    {
        if (!IsCustom(option)) return;
        if (CanEdit())
        {
            GubiOptions.AssassinChance = Math.Max(0, Math.Min(100, GubiOptions.AssassinChance + delta * ChanceStep));
        }
        Refresh(option);
    }

    internal static void Refresh(RoleOptionSetting option)
    {
        if (!IsCustom(option)) return;

        int count = GubiOptions.AssassinCount;
        int chance = GubiOptions.AssassinChance;
        option.roleMaxCount = count;
        option.roleChance = chance;

        if (option.titleText != null) option.titleText.text = DisplayName;
        if (option.countText != null) option.countText.text = count.ToString();
        if (option.chanceText != null) option.chanceText.text = chance.ToString();

        bool canEdit = CanEdit();
        option.CountMinusBtn?.SetInteractable(canEdit && count > 0);
        option.CountPlusBtn?.SetInteractable(canEdit && count < MaxAssassins);
        option.ChanceMinusBtn?.SetInteractable(canEdit && chance > 0);
        option.ChancePlusBtn?.SetInteractable(canEdit && chance < 100);
    }

    private static RoleOptionSetting? FindExistingRow(RolesSettingsMenu menu)
    {
        for (int index = 0; index < menu.roleChances.Count; index++)
        {
            RoleOptionSetting row = menu.roleChances[index];
            if (row != null && row.name == RowName) return row;
        }
        return null;
    }

    private static RoleOptionSetting? FindLastImpostorRow(RolesSettingsMenu menu)
    {
        RoleOptionSetting? last = null;
        for (int index = 0; index < menu.roleChances.Count; index++)
        {
            RoleOptionSetting row = menu.roleChances[index];
            if (row == null || row.name == RowName || row.Role == null || row.Role.TeamType != RoleTeamTypes.Impostor)
                continue;

            if (last == null || row.transform.localPosition.y < last.transform.localPosition.y)
                last = row;
        }
        return last;
    }

    private static void MakeRoomBelow(Transform parent, Transform? origin, float insertY, float rowHeight)
    {
        for (int index = 0; index < parent.childCount; index++)
        {
            Transform child = parent.GetChild(index);
            if (child == null || child == origin || child.name == RowName) continue;

            Vector3 position = child.localPosition;
            if (position.y <= insertY + 0.01f)
            {
                position.y -= rowHeight;
                child.localPosition = position;
            }
        }
    }

    private static void Register(RoleOptionSetting row) => AssassinRows.Add(row.GetInstanceID());

    private static void EnsureListed(RolesSettingsMenu menu, RoleOptionSetting row)
    {
        for (int index = 0; index < menu.roleChances.Count; index++)
        {
            if (menu.roleChances[index] == row ||
                (menu.roleChances[index] != null && menu.roleChances[index].GetInstanceID() == row.GetInstanceID()))
                return;
        }
        menu.roleChances.Add(row);
    }

    private static void AddControllerSelectables(RolesSettingsMenu menu, RoleOptionSetting row)
    {
        if (menu.QuotaTabSelectables == null || row.ControllerSelectable == null) return;

        for (int index = 0; index < row.ControllerSelectable.Count; index++)
        {
            UiElement element = row.ControllerSelectable[index];
            PassiveButton? button = element == null ? null : element.TryCast<PassiveButton>();
            if (button == null) continue;

            bool alreadyAdded = false;
            for (int selectableIndex = 0; selectableIndex < menu.QuotaTabSelectables.Count; selectableIndex++)
            {
                UiElement existingElement = menu.QuotaTabSelectables[selectableIndex];
                PassiveButton? existing = existingElement == null ? null : existingElement.TryCast<PassiveButton>();
                if (existing != null && existing.GetInstanceID() == button.GetInstanceID())
                {
                    alreadyAdded = true;
                    break;
                }
            }

            if (!alreadyAdded) menu.QuotaTabSelectables.Add(button);
        }
    }

    private static void ExtendScrollBounds(RolesSettingsMenu menu, float rowHeight)
    {
        if (menu.roleSettingsTabScroller != null)
        {
            FloatRange bounds = menu.roleSettingsTabScroller.ContentYBounds;
            menu.roleSettingsTabScroller.SetYBoundsMax(bounds.max + rowHeight);
        }

        if (menu.scrollBar != null)
        {
            FloatRange bounds = menu.scrollBar.ContentYBounds;
            menu.scrollBar.SetYBoundsMax(bounds.max + rowHeight);
        }
    }

    private static bool CanEdit()
    {
        try { return AmongUsClient.Instance != null && AmongUsClient.Instance.AmHost; }
        catch { return false; }
    }
}
