using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Globalization;
using System.Linq;
using Newtonsoft.Json.Linq;
using TestHarness;
using Vintagestory.API.Common;
using Vintagestory.GameContent;

namespace AutomaticClayFormer.Tests;

/// <summary>
/// The planner works every clay forming recipe of the running game, and a batch of random shapes, on a simulated clay form. <see cref="RecipeCheck.Simulate"/> looks at each click: it fixes what
/// the planner promised, breaks no correct voxel and never empties the form (the game would delete it). Recipes that can't be finished are in planner.lua.
/// In C#, not Lua: a shape that makes the planner throw has to be named and the others still worked, and Lua can't catch an error of C#.
/// </summary>
public static class PlannerTests
{
    /// <summary>The game had 31 recipe files when this was written, and makes more recipes than that out of them.</summary>
    const int FewestRecipes = 31;
    const int RandomShapes = 500;

    sealed class Worked
    {
        public string Name;
        public int Clicks, Switches, Clay, Estimate;
        /// <summary>Why it didn't finish; null when it did.</summary>
        public string Error;
    }

    [QuickTest]
    static void PlannerFinishesEveryRecipe(Ctx c)
    {
        List<(string name, bool[,,] voxels)> recipes = Recipes(c);
        int loaded = c.Sapi.GetClayformingRecipes().Count;
        c.Check("planner: the game has clay forming recipes", () => loaded >= FewestRecipes ? null : $"{loaded}, and at least {FewestRecipes} are expected");
        int files = Files(c).Count;
        c.Check("planner: the recipe files are there, to find the switched off ones", () => files >= FewestRecipes ? null : $"{files}, and at least {FewestRecipes} are expected");
        c.Note($"{loaded} clay forming recipes are loaded, and worked beside them: {string.Join(", ", recipes.Skip(loaded).Select(r => $"{r.name}, {(r.voxels == null ? 0 : RecipeCheck.CountVoxels(r.voxels))} voxels"))}");
        Judge(c, "planner: every recipe", "with any tool", recipes, -1);
    }

    /// <summary>On a server without the mod only the selected tool is used: with the 1x1 tool every recipe must still finish.</summary>
    [QuickTest]
    static void PlannerFinishesEveryRecipeWithOneTool(Ctx c) => Judge(c, "planner: every recipe", "with only the 1x1 tool", Recipes(c), FormingPlanner.ToolOne);

    [QuickTest]
    static void PlannerFinishesRandomShapes(Ctx c)
    {
        var random = new Random(20261020);
        var shapes = new List<(string, bool[,,])>();
        for (int i = 0; i < RandomShapes; i++) shapes.Add(("random#" + i, RandomRecipe(random)));
        Judge(c, $"planner: each of {RandomShapes} random shapes", "with any tool", shapes, -1);
    }

    /// <summary>
    /// What the game has loaded, and the ones its files switch off ("enabled": false, as the sling bullet mold in 1.22.8): those it leaves out when it loads, and a player or a mod may switch them on.
    /// Variants out of one file have the same name, so each also has its number and what it makes.
    /// </summary>
    static List<(string name, bool[,,] voxels)> Recipes(Ctx c) => c.Sapi.GetClayformingRecipes()
        .Select((r, i) => ($"#{i} {r?.Name} ({r?.Output?.ResolvedItemstack?.Collectible?.Code})", r?.Voxels)).Concat(SwitchedOff(c)).ToList();

    static List<IAsset> Files(Ctx c) => c.Sapi.Assets.GetMany("recipes/clayforming/").OrderBy(a => a.Location.ToString(), StringComparer.Ordinal).ToList();

    static IEnumerable<(string name, bool[,,] voxels)> SwitchedOff(Ctx c)
    {
        foreach (IAsset file in Files(c))
        {
            JToken root = JToken.Parse(file.ToText());
            foreach (JToken one in root is JArray several ? several : new JArray(root))
            {
                var recipe = one.ToObject<ClayFormingRecipe>();
                if (recipe.Enabled) continue;
                // (the game's own way from the pattern to the voxels)
                Reach.Call(recipe, Reach.Pieces("GenVoxels"), Array.Empty<object>(), (v, _) => v);
                yield return ($"switched off: {file.Location}", recipe.Voxels);
            }
        }
    }

    /// <summary>Works them all, then one check that they finish and one for the clay. Each names what failed.</summary>
    static void Judge(Ctx c, string what, string how, List<(string name, bool[,,] voxels)> shapes, int onlyTool)
    {
        var clock = Stopwatch.StartNew();
        List<Worked> all = shapes.Select(s => Work(s.name, s.voxels, onlyTool)).ToList();
        List<Worked> done = all.Where(w => w.Error == null).ToList();

        c.Check($"{what} finishes {how}", () => Failures(all, all.Where(w => w.Error != null).Select(w => w.Name + ": " + w.Error)));
        // The game charges a clay when the pool is empty, so at most one more than its estimate is used
        c.Check($"{what} takes no more clay than the game's estimate + 1 {how}", () => done.Count == 0 && all.Count > 0 ? "none finished, so there is nothing to compare"
            : Failures(all, done.Where(w => w.Clay > w.Estimate + 1).Select(w => $"{w.Name}: used {w.Clay} clay, the game estimates {w.Estimate}")));

        c.Note(string.Format(CultureInfo.InvariantCulture, "{0} {1}: {2} of {3} finished. Clicks: {4} together, avg {5:0.0}, max {6}. Tool switches: {7}. Clay: {8} matched the estimate, {9} used less, {10} used more. {11} ms",
            what, how, done.Count, all.Count, done.Sum(w => w.Clicks), done.Count > 0 ? done.Average(w => w.Clicks) : 0, done.Count > 0 ? done.Max(w => w.Clicks) : 0, done.Sum(w => w.Switches),
            done.Count(w => w.Clay == w.Estimate), done.Count(w => w.Clay < w.Estimate), done.Count(w => w.Clay > w.Estimate), clock.ElapsedMilliseconds));
    }

    static string Failures(List<Worked> all, IEnumerable<string> failures)
    {
        const int Named = 10;
        if (all.Count == 0) return "there was nothing to work";
        List<string> bad = failures.ToList();
        return bad.Count == 0 ? null : $"{bad.Count} of {all.Count}: " + string.Join("; ", bad.Take(Named)) + (bad.Count > Named ? $"; and {bad.Count - Named} more" : "");
    }

    /// <summary>The same code the server runs for Vintage Doctor.</summary>
    static Worked Work(string name, bool[,,] recipe, int onlyTool)
    {
        var worked = new Worked { Name = name };
        try
        {
            if (recipe == null) { worked.Error = "it has no voxels to work"; return worked; }
            worked.Estimate = RecipeCheck.ClayEstimate(recipe);
            RecipeSimulation s = RecipeCheck.Simulate(recipe, onlyTool);
            (worked.Clicks, worked.Switches, worked.Clay) = (s.Clicks, s.ToolSwitches, s.ClayUsed);
            worked.Error = s.Error ?? (s.Finished ? null : "not finished, and no error said why");
        }
        catch (Exception e) { worked.Error = "crashed: " + Said.Describe(e); }
        return worked;
    }

    /// <summary>Random stacks of discs, rings, rectangles and noise, roughly like clay items.</summary>
    static bool[,,] RandomRecipe(Random random)
    {
        bool[,,] voxels = new bool[16, 16, 16];
        int height = random.Next(1, 13);

        for (int y = 0; y < height; y++)
        {
            int kind = y > 0 ? random.Next(6) : random.Next(5);
            double cx = 7.5 + random.Next(-2, 3);
            double cz = 7.5 + random.Next(-2, 3);
            double radius = 1.5 + random.NextDouble() * 6;
            int halfW = random.Next(1, 8);
            int halfD = random.Next(1, 8);
            bool any = false;

            for (int x = 0; x < 16; x++)
            {
                for (int z = 0; z < 16; z++)
                {
                    double d = Math.Sqrt((x - cx) * (x - cx) + (z - cz) * (z - cz));
                    bool filled;
                    switch (kind)
                    {
                        case 0: filled = d <= radius; break;
                        case 1: filled = d <= radius && d > radius - 1.2; break;
                        case 2: filled = Math.Abs(x - 7.5) <= halfW && Math.Abs(z - 7.5) <= halfD; break;
                        case 3: filled = random.NextDouble() < 0.5 && Math.Abs(x - 7.5) <= halfW && Math.Abs(z - 7.5) <= halfD; break;
                        case 4: filled = (Math.Abs(x - 7.5) <= halfW && Math.Abs(z - 7.5) <= halfD) && !(Math.Abs(x - 7.5) < halfW && Math.Abs(z - 7.5) < halfD); break;
                        default: filled = voxels[x, y - 1, z]; break;
                    }

                    voxels[x, y, z] = filled;
                    any |= filled;
                }
            }

            // The bottom layer of a real recipe is never empty
            if (y == 0 && !any) voxels[8, 0, 8] = true;
        }

        return voxels;
    }
}
