namespace GubiMod.Roles;

internal static class AssassinRole
{
    internal static bool IsAssassin(PlayerControl? player)
    {
        return AssassinRoleManager.IsAssassin(player);
    }
}
