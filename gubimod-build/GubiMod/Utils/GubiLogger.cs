using System;
using BepInEx.Logging;

namespace GubiMod.Utils;

internal static class GubiLogger
{
    private static ManualLogSource? _log;

    internal static void Initialize(ManualLogSource log)
    {
        _log = log;
    }

    internal static void Info(string message)
    {
        _log?.LogInfo($"[GUBI] {message}");
    }

    internal static void Warning(string message)
    {
        _log?.LogWarning($"[GUBI] {message}");
    }

    internal static void Error(string message, Exception? exception = null)
    {
        _log?.LogError($"[GUBI] ERROR: {message}");
        if (exception != null)
        {
            _log?.LogError(exception);
        }
    }
}
