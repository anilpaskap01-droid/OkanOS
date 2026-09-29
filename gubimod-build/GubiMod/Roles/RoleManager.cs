using System;
using System.Collections.Generic;
using AmongUs.GameOptions;
using GubiMod.Options;
using GubiMod.Utils;
using UnityEngine;

namespace GubiMod.Roles;

internal static class AssassinRoleManager
{
    private static readonly HashSet<byte> AssassinPlayerIds = new();

    internal static bool IsAssassin(PlayerControl? player)
    {
        return player != null && AssassinPlayerIds.Contains(player.PlayerId);
    }

    internal static void AssignAfterVanillaRoles()
    {
        Reset();

        try
        {
            if (!GubiOptions.AssassinEnabled ||
                AmongUsClient.Instance == null ||
                !AmongUsClient.Instance.AmHost ||
                PlayerControl.AllPlayerControls == null)
            {
                return;
            }

            var candidates = CollectLivingImpostors();
            PlayerControl? preferred = PrepareSelectedPlayer(candidates);

            if (preferred != null)
            {
                RemoveById(candidates, preferred.PlayerId);
                Shuffle(candidates);
                candidates.Insert(0, preferred);
            }
            else
            {
                Shuffle(candidates);
            }

            int requested = GubiOptions.AssassinCount;
            int eligibleSlots = Math.Min(requested, candidates.Count);
            int assignedCount = 0;

            for (int index = 0; index < eligibleSlots; index++)
            {
                int roll = UnityEngine.Random.Range(1, 101);
                if (roll > GubiOptions.AssassinChance) continue;

                PlayerControl assassin = candidates[index];
                AssassinPlayerIds.Add(assassin.PlayerId);
                assignedCount++;
                GubiLogger.Info($"Assassin assigned: {SafeName(assassin)}");
            }

            if (candidates.Count < requested)
            {
                GubiLogger.Warning($"Yalnızca {candidates.Count} uygun Impostor bulundu; istenen Suikastçı sayısı {requested}.");
            }

            if (assignedCount == 0 && requested > 0)
            {
                GubiLogger.Info($"Assassin assignment roll failed - Chance={GubiOptions.AssassinChance}%");
            }
        }
        catch (Exception exception)
        {
            Reset();
            GubiLogger.Error("Suikastçı ataması başarısız oldu.", exception);
        }
    }

    internal static void Reset()
    {
        AssassinPlayerIds.Clear();
    }

    internal static string SafeName(PlayerControl? player)
    {
        try
        {
            if (player?.Data != null && !string.IsNullOrWhiteSpace(player.Data.PlayerName))
                return player.Data.PlayerName;
        }
        catch
        {
        }

        return player == null ? "Unknown" : $"Player{player.PlayerId}";
    }

    private static List<PlayerControl> CollectLivingImpostors()
    {
        var candidates = new List<PlayerControl>();
        if (PlayerControl.AllPlayerControls == null) return candidates;

        for (int index = 0; index < PlayerControl.AllPlayerControls.Count; index++)
        {
            PlayerControl player = PlayerControl.AllPlayerControls[index];
            if (player == null || player.Data == null || player.Data.Disconnected || player.Data.IsDead)
                continue;

            if (player.Data.Role != null && player.Data.Role.IsImpostor)
                candidates.Add(player);
        }

        return candidates;
    }

    private static PlayerControl? PrepareSelectedPlayer(List<PlayerControl> currentImpostors)
    {
        int selectedId = GubiOptions.SelectedAssassinPlayerId;
        if (selectedId < 0) return null;

        PlayerControl? selected = FindLivePlayer((byte)selectedId);
        if (selected == null)
        {
            GubiLogger.Warning("Seçilen Suikastçı oyuncusu lobide bulunamadı; rastgele seçime dönülüyor.");
            GubiOptions.ResetLobbySelection();
            return null;
        }

        if (selected.Data?.Role != null && selected.Data.Role.IsImpostor)
            return selected;

        if (currentImpostors.Count == 0)
        {
            GubiLogger.Warning("Seçilen oyuncuyu Suikastçı yapmak için takas edilecek Impostor bulunamadı.");
            return null;
        }

        PlayerControl donor = PickRoleSwapDonor(currentImpostors);
        try
        {
            selected.RpcSetRole(RoleTypes.Impostor, true);
            donor.RpcSetRole(RoleTypes.Crewmate, true);

            RemoveById(currentImpostors, donor.PlayerId);
            if (!ContainsById(currentImpostors, selected.PlayerId))
                currentImpostors.Add(selected);

            GubiLogger.Info(
                $"Selected Assassin role swap: {SafeName(selected)} became Impostor, " +
                $"{SafeName(donor)} became Crewmate.");
            return selected;
        }
        catch (Exception exception)
        {
            GubiLogger.Error("Seçilen oyuncunun Impostor rolüne geçirilmesi başarısız oldu.", exception);
            return null;
        }
    }

    private static PlayerControl PickRoleSwapDonor(List<PlayerControl> impostors)
    {
        for (int index = 0; index < impostors.Count; index++)
        {
            PlayerControl candidate = impostors[index];
            try
            {
                string roleClass = candidate.Data?.Role?.GetType().Name ?? string.Empty;
                if (string.Equals(roleClass, "ImpostorRole", StringComparison.OrdinalIgnoreCase))
                    return candidate;
            }
            catch
            {
            }
        }

        return impostors[0];
    }

    private static PlayerControl? FindLivePlayer(byte playerId)
    {
        if (PlayerControl.AllPlayerControls == null) return null;

        for (int index = 0; index < PlayerControl.AllPlayerControls.Count; index++)
        {
            PlayerControl player = PlayerControl.AllPlayerControls[index];
            if (player != null &&
                player.PlayerId == playerId &&
                player.Data != null &&
                !player.Data.Disconnected &&
                !player.Data.IsDead)
            {
                return player;
            }
        }

        return null;
    }

    private static bool ContainsById(List<PlayerControl> players, byte playerId)
    {
        for (int index = 0; index < players.Count; index++)
        {
            if (players[index] != null && players[index].PlayerId == playerId) return true;
        }
        return false;
    }

    private static void RemoveById(List<PlayerControl> players, byte playerId)
    {
        for (int index = players.Count - 1; index >= 0; index--)
        {
            if (players[index] != null && players[index].PlayerId == playerId)
                players.RemoveAt(index);
        }
    }

    private static void Shuffle(List<PlayerControl> players)
    {
        for (int index = players.Count - 1; index > 0; index--)
        {
            int swapIndex = UnityEngine.Random.Range(0, index + 1);
            (players[index], players[swapIndex]) = (players[swapIndex], players[index]);
        }
    }
}
