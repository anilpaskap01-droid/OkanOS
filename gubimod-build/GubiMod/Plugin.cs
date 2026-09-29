using System.Reflection;
using BepInEx;
using BepInEx.Unity.IL2CPP;
using GubiMod.Options;
using GubiMod.Utils;
using HarmonyLib;

namespace GubiMod;

[BepInPlugin(PluginId, PluginName, PluginVersion)]
[BepInProcess("Among Us.exe")]
public sealed class GubiModPlugin : BasePlugin
{
    public const string PluginId = "com.gubi.gubimod";
    public const string PluginName = "Gubi Mod";
    public const string PluginVersion = "1.1.0";

    private Harmony? _harmony;

    public override void Load()
    {
        GubiLogger.Initialize(Log);
        GubiOptions.Initialize(Config);

        Log.LogInfo("[GUBI] Mod loaded successfully");

        _harmony = new Harmony(PluginId);
        _harmony.PatchAll(Assembly.GetExecutingAssembly());
    }
}
