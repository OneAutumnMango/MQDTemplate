using HarmonyLib;
using MQDFramework;
using MQDFramework.Logging;

namespace AllFlagsTest.Patches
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
            AllFlagsTestPlugin.Log?.LogDebug("[ExamplePatch] Before ExampleTarget.ExampleMethod");
            return true;
        }

        /// <summary>Runs after the original method.</summary>
        [HarmonyPostfix]
        private static void Postfix()
        {
            AllFlagsTestPlugin.Log?.LogDebug("[ExamplePatch] After ExampleTarget.ExampleMethod");
        }
    }

    internal static class ExampleTarget
    {
        internal static void ExampleMethod() { }
    }
}
