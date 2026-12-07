using System.Runtime.Serialization;
using System.Runtime.Serialization.Json;

namespace Sleepless;

/// <summary>
/// What keepworking changed, saved to disk so the original lid action can be restored
/// even after a crash or restart.
/// </summary>
[DataContract]
internal sealed class AppState
{
    [DataMember(Order = 0)] public bool Enabled { get; set; }
    /// <summary>The power plan whose lid action keepworking changed.</summary>
    [DataMember(Order = 1)] public Guid? Scheme { get; set; }
    [DataMember(Order = 2)] public uint? OriginalAc { get; set; }
    [DataMember(Order = 3)] public uint? OriginalDc { get; set; }
    [DataMember(Order = 4)] public bool FirstRunDone { get; set; }
}

internal static class StateStore
{
    static readonly string LocalAppData = Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData);
    static readonly string Dir = Path.Combine(LocalAppData, "keepworking");
    static readonly string FilePath = Path.Combine(Dir, "state.json");
    /// <summary>Where versions before the rename kept it.</summary>
    static readonly string LegacyDir = Path.Combine(LocalAppData, "Sleepless");
    static readonly DataContractJsonSerializer Serializer = new(typeof(AppState));

    public static AppState Load()
    {
        try
        {
            MigrateLegacy();
            if (File.Exists(FilePath))
            {
                using var stream = File.OpenRead(FilePath);
                return Serializer.ReadObject(stream) as AppState ?? new AppState();
            }
        }
        catch { /* corrupt file: start fresh */ }
        return new AppState();
    }

    /// <summary>
    /// Moves state saved by a copy from before the rename, so the original lid action it
    /// recorded can still be put back.
    /// </summary>
    static void MigrateLegacy()
    {
        var legacyFile = Path.Combine(LegacyDir, "state.json");
        if (File.Exists(FilePath) || !File.Exists(legacyFile)) return;
        Directory.CreateDirectory(Dir);
        File.Move(legacyFile, FilePath);
        try { Directory.Delete(LegacyDir, recursive: true); } catch { /* still in use: leave it */ }
    }

    public static void Save(AppState state)
    {
        Directory.CreateDirectory(Dir);
        var tmp = FilePath + ".tmp";
        using (var stream = File.Create(tmp))
            Serializer.WriteObject(stream, state);
        if (File.Exists(FilePath)) File.Replace(tmp, FilePath, null);
        else File.Move(tmp, FilePath);
    }
}
