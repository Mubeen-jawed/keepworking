using System.Runtime.Serialization;
using System.Runtime.Serialization.Json;

namespace Sleepless;

/// <summary>
/// What Sleepless changed, saved to disk so the original lid action can be restored
/// even after a crash or restart.
/// </summary>
[DataContract]
internal sealed class AppState
{
    [DataMember(Order = 0)] public bool Enabled { get; set; }
    /// <summary>The power plan whose lid action Sleepless changed.</summary>
    [DataMember(Order = 1)] public Guid? Scheme { get; set; }
    [DataMember(Order = 2)] public uint? OriginalAc { get; set; }
    [DataMember(Order = 3)] public uint? OriginalDc { get; set; }
    [DataMember(Order = 4)] public bool FirstRunDone { get; set; }
}

internal static class StateStore
{
    static readonly string Dir = Path.Combine(
        Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), "Sleepless");
    static readonly string FilePath = Path.Combine(Dir, "state.json");
    static readonly DataContractJsonSerializer Serializer = new(typeof(AppState));

    public static AppState Load()
    {
        try
        {
            if (File.Exists(FilePath))
            {
                using var stream = File.OpenRead(FilePath);
                return Serializer.ReadObject(stream) as AppState ?? new AppState();
            }
        }
        catch { /* corrupt file: start fresh */ }
        return new AppState();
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
