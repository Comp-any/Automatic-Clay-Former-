using TestHarness;

namespace AutomaticClayFormer.Tests;

/// <summary>Tells the harness whose tests these are. The tests themselves are in assets/automaticclayformertests/config/selftest/.</summary>
public sealed class ClayFormerTests : TestMod
{
    public override string Of => "automaticclayformer";
    public override void After(Ctx c) => DoctorTests.NoOtherError(c);
}
