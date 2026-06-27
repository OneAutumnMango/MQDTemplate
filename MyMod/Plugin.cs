using BepInEx;
using BepInEx.Logging;
using HarmonyLib;
using MQDAPI;
using MQDAPI.ModRegistry;

// PLACEHOLDER: rename this namespace to match your mod (e.g. "CoolItemsMod").
namespace MyMod;

/// <summary>
/// BepInEx plugin entry point for MyMod.
/// </summary>
/// <remarks>
/// Placeholders that must be replaced before publishing:
/// <list type="bullet">
///   <item><see cref="PluginGUID"/> — must be globally unique (reverse-domain format).</item>
///   <item><see cref="PluginName"/> — human-readable display name.</item>
///   <item>Class name <c>MyModPlugin</c> — rename to match your mod.</item>
///   <item><c>Author</c> field in <see cref="Awake"/> — your name or team name.</item>
///   <item><c>Description</c> field in <see cref="Awake"/> — one-line mod summary.</item>
/// </list>
/// </remarks>
[BepInPlugin(PluginGUID, PluginName, PluginVersion)]
[BepInDependency(MQDAPIPlugin.PluginGUID, BepInDependency.DependencyFlags.HardDependency)]
public class MyModPlugin : BaseUnityPlugin
{
    // PLACEHOLDER: change to a unique reverse-domain GUID — e.g. "com.yourname.yourmod".
    // This must be unique across every BepInEx mod ever published for MQD.
    /// <summary>BepInEx plugin GUID. Must be globally unique.</summary>
    public const string PluginGUID    = "com.author.mymod";

    // PLACEHOLDER: change to your mod's display name.
    /// <summary>Human-readable plugin name shown in logs and the MQDAPI mod list.</summary>
    public const string PluginName    = "MyMod";

    /// <summary>Plugin version string (SemVer). Increment before each release.</summary>
    public const string PluginVersion = "1.0.0";

    /// <summary>
    /// Shared logger for this mod. Access as <c>MyModPlugin.Logger</c> from any class.
    /// </summary>
    internal static new ManualLogSource Logger { get; private set; } = null!;

    /// <summary>Singleton plugin instance. Set during <see cref="Awake"/>.</summary>
    internal static MyModPlugin Instance { get; private set; } = null!;

    private void Awake()
    {
        Instance = this;
        Logger   = base.Logger;

        Logger.LogInfo($"{PluginName} v{PluginVersion} loading.");

        // Step 1 — version guard.
        // Ensures the installed MQDAPI.Core satisfies the version this mod requires.
        // Update "0.1.0" to the minimum MQDAPI version your mod actually uses.
        if (!MQDAPICore.SupportsVersion("0.1.0"))
        {
            Logger.LogError(
                $"{PluginName} requires MQDAPI v0.1.0 or later. " +
                $"Please update MQDAPI.Core and restart the game.");
            return;
        }

        // Step 2 — register with the central MQDAPI mod registry.
        // This makes your mod appear in the shared in-game mod list UI.
        ModRegistry.Register(new MQDModInfo(
            Guid:        PluginGUID,
            Name:        PluginName,
            Version:     PluginVersion,
            Author:      "YourName",                          // PLACEHOLDER
            Description: "A short description of your mod."  // PLACEHOLDER
        ));

        Logger.LogInfo($"{PluginName} v{PluginVersion} ready.");

        // Step 3 — apply Harmony patches defined in the Patches/ folder.
        // ExamplePatch.cs demonstrates prefix/postfix hooks on a stub target.
        // Replace ExampleTarget with real game classes once Assembly-CSharp.dll is available.
        new Harmony(PluginGUID).PatchAll();

        // Other initialisation examples:
        //   Config.Bind("Section", "Key", defaultValue, "Description");
    }

    private void OnDestroy()
    {
        Logger.LogInfo($"{PluginName} unloaded.");

        // TODO: tear down any hooks, patches, or event subscriptions here.
    }
}
