using HarmonyLib;
using MQDFramework;
using MQDFramework.Logging;

//#if (!no-tutorial)
// EXAMPLE MODULE AND PATCH
// ------------------------
// A module groups patches so they load and unload together; the framework removes them again
// when the mod is reloaded or unloaded. When the game ships:
//   1. Decompile the game's assembly (see MQDFramework: "Start on a real game build") to find the
//      class and method to patch.
//   2. Set GameDir in Config.Build.user.props so the build references the game's assemblies.
//   3. Replace ExampleTarget / ExampleMethod below with the real game class and method, and delete
//      the ExampleTarget stub at the bottom.
// This file can be deleted entirely if the mod needs no Harmony patches (also remove
// LoadExampleModule in Plugin.cs).

//#endif
namespace MyMod.Patches
{
    /// <summary>A module that applies the example patch when loaded and removes it when unloaded.</summary>
    public sealed class ExampleModule : HarmonyModule
    {
        /// <summary>The module name used with <c>Modules.LoadModule</c> and <c>UnloadModule</c>.</summary>
        public const string Name = "Example Module";

        /// <summary>Creates the module.</summary>
        /// <param name="log">Log for lifecycle messages.</param>
        public ExampleModule(ILog log)
            : base(log) { }

        /// <inheritdoc />
        public override string ModuleName => Name;

        /// <inheritdoc />
        protected override void ApplyPatches(Harmony harmony)
        {
            harmony.PatchAll(typeof(ExamplePatch));
        }
    }

    /// <summary>Example Harmony patch with a prefix and a postfix.</summary>
    [HarmonyPatch(typeof(ExampleTarget), nameof(ExampleTarget.ExampleMethod))]
    internal static class ExamplePatch
    {
        /// <summary>Runs before the original method. Return <c>false</c> to skip the original.</summary>
        [HarmonyPrefix]
        private static bool Prefix()
        {
            MyModPlugin.Log?.LogDebug("[ExamplePatch] Before ExampleTarget.ExampleMethod");
            return true;
        }

        /// <summary>Runs after the original method.</summary>
        [HarmonyPostfix]
        private static void Postfix()
        {
            MyModPlugin.Log?.LogDebug("[ExamplePatch] After ExampleTarget.ExampleMethod");
        }
    }

    //#if (!no-tutorial)
    // STUB: remove once a real game class is referenced. It only lets the template compile
    // before any game assembly is available.
    //#endif
    internal static class ExampleTarget
    {
        internal static void ExampleMethod() { }
    }
}
