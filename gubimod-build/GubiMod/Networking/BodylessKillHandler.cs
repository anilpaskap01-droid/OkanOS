using System;
using AmongUs.GameOptions;
using GubiMod.Roles;
using GubiMod.Utils;
using Hazel;

namespace GubiMod.Networking;

internal static class BodylessKillHandler
{
    internal static bool NormalKillFallbackActive { get; private set; }

    internal static void Execute(PlayerControl killer, PlayerControl target)
    {
        try
        {
            Validate(killer, target);
            SendVanillaExiledRpc(target);
            target.Exiled();
            EnsureDeadState(target);
            StartVanillaKillCooldown(killer);
        }
        catch (Exception exception)
        {
            byte playerId = target == null ? byte.MaxValue : target.PlayerId;
            GubiLogger.Error($"Bodyless kill failed for PlayerId={playerId}", exception);
            GubiLogger.Warning("Bodyless kill failed, falling back to normal kill.");
            FallBackToNormalKill(killer, target);
        }
    }

    private static void Validate(PlayerControl killer, PlayerControl target)
    {
        if (killer == null) throw new ArgumentNullException(nameof(killer));
        if (target == null) throw new ArgumentNullException(nameof(target));
        if (AmongUsClient.Instance == null || !AmongUsClient.Instance.AmHost)
            throw new InvalidOperationException("Cesetsiz öldürme yalnız host tarafından yürütülebilir.");
        if (target.Data == null)
            throw new InvalidOperationException("Hedef oyuncunun NetworkedPlayerInfo verisi yok.");
    }

    private static void SendVanillaExiledRpc(PlayerControl target)
    {
        MessageWriter writer = AmongUsClient.Instance.StartRpcImmediately(
            target.NetId,
            (byte)RpcCalls.Exiled,
            SendOption.Reliable,
            -1);
        AmongUsClient.Instance.FinishRpcImmediately(writer);
    }

    private static void EnsureDeadState(PlayerControl target)
    {
        if (target.Data == null) return;
        if (!target.Data.IsDead) target.Data.IsDead = true;
        target.Data.MarkDirty();
    }

    private static void StartVanillaKillCooldown(PlayerControl killer)
    {
        try
        {
            if (killer.Data?.Role != null)
            {
                killer.Data.Role.SetCooldown();
                return;
            }
        }
        catch (Exception exception)
        {
            GubiLogger.Warning($"Rol cooldown çağrısı başarısız oldu: {exception.Message}");
        }

        float cooldown = GameOptionsManager.Instance.CurrentGameOptions.GetFloat(FloatOptionNames.KillCooldown);
        killer.SetKillTimer(cooldown);
    }

    private static void FallBackToNormalKill(PlayerControl killer, PlayerControl? target)
    {
        try
        {
            if (killer == null || target == null)
                throw new InvalidOperationException("Normal kill fallback için killer/target bulunamadı.");

            NormalKillFallbackActive = true;
            killer.RpcMurderPlayer(target, true);
        }
        catch (Exception exception)
        {
            GubiLogger.Error($"Normal kill fallback failed for PlayerId={target?.PlayerId ?? byte.MaxValue}", exception);
            try
            {
                if (target != null)
                {
                    target.Die(DeathReason.Kill, true);
                    EnsureDeadState(target);
                }
            }
            catch (Exception stateException)
            {
                GubiLogger.Error("Hedefin son ölüm-state failsafe işlemi de başarısız oldu.", stateException);
            }
        }
        finally
        {
            NormalKillFallbackActive = false;
        }
    }
}
