using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Text.RegularExpressions;
using TestHarness;
using Vintagestory.API.Config;

namespace AutomaticClayFormer.Tests;

/// <summary>What only C# can do beside server.lua: look through the server's whole log, from its start to the last test, once all tests are over.</summary>
static class DoctorTests
{
    /// <summary>server.lua writes this before each time it breaks the server's settings file, which makes the mod log one error.</summary>
    const string OnPurpose = "SELFTEST note: the server's settings file is broken on purpose";
    const string Deliberate = "Could not read ModConfig/AutomaticClayFormerServer.json";
    static readonly Regex Error = new(@"\[(Server )?(Error|Fatal)\].*(automaticclayformer|Automatic Clay Former)");

    public static void NoOtherError(Ctx c) => c.Check("the mod logged no error since the server started, but for the broken settings file", () =>
    {
        int lines = 0, allowed = 0;
        var wrong = new List<string>();
        foreach (string file in Directory.GetFiles(GamePaths.Logs, "server-main*").OrderBy(File.GetLastWriteTimeUtc))
        {
            // (the server has it open for writing)
            using var reader = new StreamReader(new FileStream(file, FileMode.Open, FileAccess.Read, FileShare.ReadWrite));
            while (reader.ReadLine() is { } line)
            {
                lines++;
                if (line.Contains(OnPurpose)) allowed++;
                else if (Error.IsMatch(line) && !(line.Contains(Deliberate) && allowed-- > 0)) wrong.Add(line);
            }
        }
        if (lines == 0) return "there is no log to look through in " + GamePaths.Logs;
        return wrong.Count == 0 ? null : $"{wrong.Count}: " + string.Join(" | ", wrong.Take(5));
    });
}
