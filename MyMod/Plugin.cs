using System;
using BepInEx;
using BepInEx.Logging;
using MQDFramework;
using MQDFramework.Helpers;
using MQDFramework.Reload;
using MQDFramework.UI;

namespace MyMod
{
    //#if (!no-tutorial)
    // Inside the namespace so the formatter's using-sort does not depend on the mod's name.
    //#endif
    using MyMod.Patches;

    /// <summary>
    /// BepInEx plugin entry point for MyMod. It derives from <see cref="ReloadableMod"/>, so BepInEx
    /// ScriptEngine can reload it while the game runs: everything created through the base class
    /// (modules, Harmony patches, owned objects, overlay entry) is cleaned up on destroy.
    /// </summary>
    /// <remarks>
    /// Placeholders to replace before publishing: <see cref="PluginGuid"/>, <see cref="PluginName"/>, the class name
    /// <c>MyModPlugin</c>, the description passed to <c>RegisterMod</c> and <see cref="ExpectedGameVersion"/>.
    /// </remarks>
    [BepInPlugin(PluginGuid, PluginName, PluginVersion)]
    [BepInDependency("com.mqdframework.core", "0.4.0")]
    public class MyModPlugin : ReloadableMod
    {
        /// <summary>BepInEx plugin GUID. Must be globally unique (reverse-domain format). Keep it the same between builds.</summary>
        public const string PluginGuid = "com.author.mymod";

        /// <summary>Display name, also the name of the overlay section.</summary>
        public const string PluginName = "MyMod";

        /// <summary>Plugin version (SemVer). Increment before each release.</summary>
        public const string PluginVersion = "1.0.0";

        /// <summary>
        /// The game build this mod was made for (the value <c>Application.version</c> has in that build).
        /// Leave empty until the game's version string is known; a non-empty value makes the mod log a
        /// warning on a different build. Copy the value from the <c>Game version &lt;x&gt;</c> line in
        /// <c>BepInEx/LogOutput.log</c>: it can differ from the version the game displays (for example a game
        /// can log 1.0.0.42 while its menu shows 2.4.7).
        /// </summary>
        private const string ExpectedGameVersion = "";

        /// <summary>The mod's log source; set in <c>Awake</c> and cleared on cleanup.</summary>
        internal static ManualLogSource? Log { get; private set; }

        private void Awake()
        {
            Log = Logger;
            Logger.LogInfo($"{PluginName} v{PluginVersion} loading.");

            CheckGameVersion();

            //#if (!no-tutorial)
            // Registers the mod with the framework and adds an overlay section (toggle key: F6 by default).
            //#endif
            RegisterMod(PluginName, "A short description of your mod.", DrawUI);
            //#if (!no-tutorial)

            // Example: claims a content id so two mods cannot use the same one. A reload releases it again. It returns false
            // and logs the reason when another mod already owns the id. Use one call per id your mod adds, and delete this one.
            RegisterContent("item:" + PluginGuid + ".example");
            //#endif

            LoadExampleModule();
            Logger.LogInfo($"{PluginName} v{PluginVersion} ready.");
        }

        /// <summary>Runs before the framework cleans up on a reload or shutdown. Unsubscribe events and stop coroutines here.</summary>
        protected override void OnBeforeCleanup()
        {
            Log = null;
        }

        private void DrawUI()
        {
            UIComponents.Label(PluginName + " v" + PluginVersion);
            if (UIComponents.Button("Log a message"))
            {
                Logger.LogInfo("Button clicked.");
            }
        }

        private void CheckGameVersion()
        {
            if (!string.IsNullOrEmpty(ExpectedGameVersion))
            {
                //#if (!no-tutorial)
                // Logs one warning per mod on a mismatch; never blocks the mod.
                //#endif
                GameVersion.Check(PluginName, ExpectedGameVersion);
            }
        }

        private void LoadExampleModule()
        {
            Modules.RegisterModule(new ExampleModule(new BepInExLogAdapter(Logger)));
            try
            {
                Modules.LoadModule(ExampleModule.Name);
            }
            catch (Exception ex)
            {
                //#if (!no-tutorial)
                // A module's own load failure propagates; never let it escape Awake.
                //#endif
                Logger.LogError($"Could not load {ExampleModule.Name}: {ex}");
            }
        }
    }
}
