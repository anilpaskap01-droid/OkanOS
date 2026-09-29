using BepInEx.Configuration;

namespace GubiMod.Options;

internal static class GubiOptions
{
    private static ConfigFile? _config;
    private static ConfigEntry<int>? _assassinCount;
    private static ConfigEntry<int>? _assassinChance;
    private static ConfigEntry<bool>? _assassinLeavesNoBody;
    private static int _selectedAssassinPlayerId = -1;

    internal static bool AssassinEnabled
    {
        get => AssassinCount > 0 && AssassinChance > 0;
        set
        {
            if (!value) AssassinChance = 0;
            else if (AssassinChance == 0) AssassinChance = 100;
        }
    }

    internal static int AssassinCount
    {
        get => ClampCount(_assassinCount?.Value ?? 1);
        set
        {
            if (_assassinCount != null)
            {
                _assassinCount.Value = ClampCount(value);
                Save();
            }
        }
    }

    internal static int AssassinChance
    {
        get => ClampChance(_assassinChance?.Value ?? 100);
        set
        {
            if (_assassinChance != null)
            {
                _assassinChance.Value = ClampChance(value);
                Save();
            }
        }
    }

    internal static bool AssassinLeavesNoBody
    {
        get => true;
        set
        {
            if (_assassinLeavesNoBody != null)
            {
                _assassinLeavesNoBody.Value = true;
                Save();
            }
        }
    }

    internal static int SelectedAssassinPlayerId
    {
        get => _selectedAssassinPlayerId;
        set => _selectedAssassinPlayerId = value < -1 ? -1 : value;
    }

    internal static void ResetLobbySelection()
    {
        _selectedAssassinPlayerId = -1;
    }

    internal static void Initialize(ConfigFile config)
    {
        _config = config;
        _assassinCount = config.Bind(
            "Assassin",
            "Count",
            1,
            new ConfigDescription(
                "Maç başında seçilecek Suikastçı sayısı.",
                new AcceptableValueRange<int>(0, 3)));
        _assassinChance = config.Bind(
            "Assassin",
            "Chance",
            100,
            new ConfigDescription(
                "Her Suikastçı slotunun atanma yüzdesi.",
                new AcceptableValueRange<int>(0, 100)));
        _assassinLeavesNoBody = config.Bind(
            "Assassin",
            "AssassinLeavesNoBody",
            true,
            "v1.1 ve sonrasında Suikastçı öldürmeleri her zaman cesetsizdir; bu değer uyumluluk için tutulur.");

        if (_assassinLeavesNoBody.Value == false)
        {
            _assassinLeavesNoBody.Value = true;
            Save();
        }
    }

    private static int ClampCount(int value)
    {
        if (value < 0) return 0;
        return value > 3 ? 3 : value;
    }

    private static int ClampChance(int value)
    {
        if (value < 0) return 0;
        return value > 100 ? 100 : value;
    }

    private static void Save()
    {
        _config?.Save();
    }
}
