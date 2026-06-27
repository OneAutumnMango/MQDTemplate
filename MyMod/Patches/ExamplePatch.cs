using HarmonyLib;

// EXAMPLE PATCH FILE
// ------------------
// This file demonstrates how to patch a game method using Harmony.
// When MQD ships:
//   1. Open Assembly-CSharp.dll in dnSpy or ILSpy to find the class and method to patch.
//   2. Add a reference to Assembly-CSharp.dll (see GUIDE.md in the MQDAPI repo).
//   3. Replace ExampleTarget / ExampleMethod below with the real game class and method.
//   4. Delete the ExampleTarget stub class at the bottom of this file.
//
// This file can be deleted entirely if you do not need Harmony patches.

namespace MyMod.Patches;

/// <summary>
/// Example Harmony patch demonstrating prefix and postfix hooks.
/// </summary>
/// <remarks>
/// Replace <c>ExampleTarget</c> and <c>ExampleMethod</c> with a real game class
/// and method name from <c>Assembly-CSharp.dll</c>.
/// </remarks>
[HarmonyPatch(typeof(ExampleTarget), nameof(ExampleTarget.ExampleMethod))]
internal static class ExamplePatch
{
    /// <summary>
    /// Runs BEFORE the original method.
    /// Return <see langword="false"/> to skip the original method entirely.
    /// Return <see langword="true"/> to allow it to run as normal.
    /// </summary>
    [HarmonyPrefix]
    private static bool Prefix()
    {
        MyModPlugin.Logger.LogDebug("[ExamplePatch] Before ExampleTarget.ExampleMethod");
        return true; // run the original method
    }

    /// <summary>
    /// Runs AFTER the original method (and any prefix that returned true).
    /// Use <c>ref</c> parameters to read or modify the return value.
    /// </summary>
    [HarmonyPostfix]
    private static void Postfix()
    {
        MyModPlugin.Logger.LogDebug("[ExamplePatch] After ExampleTarget.ExampleMethod");
    }
}

// STUB — remove this entire region once you have the real game class referenced.
// It exists only so this template compiles before Assembly-CSharp.dll is available.
// ReSharper disable once CheckNamespace
internal static class ExampleTarget
{
    /// <summary>Stub method — replace with a real game method.</summary>
    internal static void ExampleMethod() { }
}
