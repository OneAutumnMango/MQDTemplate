// Polyfill: enables C# 9+ record types when targeting netstandard2.1.
// The compiler requires this type to exist for positional record init-only setters.
// Do not remove — MQDModInfo (from MQDAPI.Core) is a sealed record.
namespace System.Runtime.CompilerServices
{
    internal static class IsExternalInit { }
}
