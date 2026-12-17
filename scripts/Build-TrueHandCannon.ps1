#Requires -Version 5.1
param(
    [string]$GamePath = 'C:\Program Files (x86)\Steam\steamapps\common\Battlefield 1',
    [string]$FrostyDir = '.\FrostyModManager',
    [string]$OutDir = (Join-Path (Split-Path $PSScriptRoot -Parent) 'release'),
    [switch]$KeepProject
)
[Console]::OutputEncoding = [Text.UTF8Encoding]::new($false)
$ErrorActionPreference = 'Stop'

try {
    $sdk = (Resolve-Path -LiteralPath $FrostyDir).Path
    if (!(Test-Path -LiteralPath (Join-Path $sdk 'FrostySdk.dll'))) {
        throw "Missing FrostySdk.dll in $sdk (requires Frosty Mod Manager 1.0.6.3)"
    }
    if (!(Test-Path -LiteralPath (Join-Path $GamePath 'Data'))) {
        throw "Invalid Battlefield 1 GamePath: $GamePath"
    }
    [void][IO.Directory]::CreateDirectory($OutDir)
    $OutDir = (Resolve-Path -LiteralPath $OutDir).Path

    $cfgPath = Join-Path $sdk 'offline-check.json'
    if (!(Test-Path -LiteralPath $cfgPath)) {
        [IO.File]::WriteAllText($cfgPath, '{}')
    }

    Set-Location -LiteralPath $sdk
    [Environment]::CurrentDirectory = $sdk
    foreach ($f in @('ThirdParty/Newtonsoft.Json.dll','FrostyHash.dll','FrostySdk.dll','Profiles/BF1SDK.dll','FrostyCore.dll','FrostyModSupport.dll','FrostyModManager.exe')) {
        [void][Reflection.Assembly]::LoadFrom((Join-Path $sdk $f))
    }
    [void][FrostySdk.ProfilesLibrary]::Initialize([FrostySdk.Profile[]]@())
    [void][FrostySdk.ProfilesLibrary]::Initialize('bf1')
    Add-Type -TypeDefinition 'using System;using System.Reflection;public class BfResolve{public static void Set(Assembly bf){AppDomain.CurrentDomain.AssemblyResolve+=(s,a)=>a.Name.Split((char)44)[0]=="EbxClasses"?bf:null;}}'
    [BfResolve]::Set([Reflection.Assembly]::LoadFrom((Join-Path $sdk 'Profiles/BF1SDK.dll')))
    [FrostySdk.TypeLibrary]::Initialize($true)

    $fs = [FrostySdk.FileSystem]::new($GamePath)
    foreach ($s in [FrostySdk.ProfilesLibrary]::Sources) { $fs.AddSource($s.Path, $s.SubDirs) }
    $fs.Initialize($null)
    $rm = [FrostySdk.Managers.ResourceManager]::new($fs); $rm.Initialize()
    $am = [FrostySdk.Managers.AssetManager]::new($fs, $rm); $am.Initialize($false, $null)
    if ($fs.Head -ne 1386013) { throw "Unexpected Battlefield 1 patch head: $($fs.Head) (expected 1386013)" }

    [Frosty.Core.App]::AssetManager = $am
    [Frosty.Core.App]::FileSystem = $fs
    [Frosty.Core.App]::ResourceManager = $rm
    [Frosty.Core.Config]::Load($cfgPath)
    [Frosty.Core.App]::PluginManager = [Frosty.Core.PluginManager]::new($null, [Frosty.Core.PluginManagerType]::Editor)

    $zhName = [string]::new([char[]]@(0x771F, 0x624B, 0x70AE))

    $proj = [Frosty.Core.FrostyProject]::new()
    $proj.ModSettings.Title = 'True Hand Cannon (Obrez Saint-Chamond 75mm HE)'
    $proj.ModSettings.Version = '1.0.0'
    $proj.ModSettings.Author = 'Afires'
    $proj.ModSettings.Category = 'Weapons'
    $proj.ModSettings.Description = 'Obrez pistol fires Saint-Chamond 75mm High-Velocity HE tank main cannon shells. 1 EBX asset only (762x54mmr_pistol), all-map weaponsbundlecommon safe.'

    Add-Type -TypeDefinition 'public class TypeMatch{public static bool Is(object o,string name){return o!=null&&o.GetType().Name==name;}}'
    function Obj($a, $name) { $a.Objects | Where-Object { [TypeMatch]::Is($_, $name) } }
    function Asset($name) {
        $e = $am.GetEbxEntry([string]$name)
        if (!$e) { throw "Asset missing: $name" }
        $am.GetEbx($e, $false)
    }
    function Save-Asset($a) {
        $name = ([string]$a.RootObject.Name).ToLowerInvariant()
        $am.ModifyEbx($name, $a)
        Write-Output "Edit $name"
    }
    function Add-Internal($a, $o) {
        $o.SetInstanceGuid([FrostySdk.Ebx.AssetClassGuid]::new([int]-1))
        $a.AddObject($o, $false)
        [FrostySdk.Ebx.PointerRef]::new([object]$o)
    }

    # Obrez pistol: replace 7.62x54mmR pistol bullet with Saint-Chamond 75mm High-Velocity HE main cannon shell.
    # Only Obrez references 762x54mmr_pistol, and both TrailEffect (fx_wpn_tracer_tank) and
    # DetonationEffect (sfx_explosion_medium) already live in weaponsbundlecommon.
    $a = Asset 'gameplay/weapons/common/bullets/762x54mmr_pistol'
    $b = Obj $a BulletEntityData
    if ($b.Explosion.Type.ToString() -ne 'Null' -or $b.StartDamage -ne 100) {
        throw 'Unexpected Obrez base round'
    }
    $st = Asset 'xpack1/gameplay/vehicles/common/weapondata/fra_saint-chamond/stchamond_highvelocity_he_shell_firing'
    $sb = (Obj $st FiringFunctionData).Shot.ProjectileData.Internal
    if ($sb.StartDamage -ne 180 -or $sb.Explosion.Internal.BlastDamage -ne 112) {
        throw 'Unexpected Saint-Chamond 75mm shell'
    }

    $b.StartDamage = $sb.StartDamage
    $b.EndDamage = $sb.EndDamage
    $b.DamageFalloffStartDistance = $sb.DamageFalloffStartDistance
    $b.DamageFalloffEndDistance = $sb.DamageFalloffEndDistance
    $b.DamageCurve = $sb.DamageCurve
    $b.ImpactImpulse = $sb.ImpactImpulse
    $b.Gravity = $sb.Gravity
    $b.Drag = $sb.Drag
    $b.TimeToLive = $sb.TimeToLive
    $b.VisualConvergeDistance = $sb.VisualConvergeDistance
    $b.MaterialPair = $sb.MaterialPair
    $b.HitReactionWeaponType = $sb.HitReactionWeaponType
    $b.TrailEffect = $sb.TrailEffect
    $b.TrailEffect1p = $sb.TrailEffect1p
    $b.FlyBySound = $sb.FlyBySound
    $b.FlyBySoundRadius = $sb.FlyBySoundRadius
    $b.TimeToArmExplosion = [single]0

    $exp = $sb.Explosion.Internal
    $exp.ShockwaveWindForce = Add-Internal $a $exp.ShockwaveWindForce.Internal
    $b.Explosion = Add-Internal $a $exp
    Save-Asset $a

    $modPath = Join-Path $OutDir ($zhName + '.fbmod')
    $projPath = if ($KeepProject) { Join-Path $OutDir ($zhName + '.fbproject') } else { Join-Path $env:TEMP ("TrueHandCannon_" + [guid]::NewGuid().ToString('N') + '.fbproject') }
    $proj.Save($projPath, $true)
    $wr = [Frosty.Core.IO.FrostyModWriter]::new([IO.File]::Create($modPath), $null)
    try {
        $wr.WriteProject($proj, $false, [Threading.CancellationToken]::None)
    } finally {
        $wr.Dispose()
        if (!$KeepProject -and (Test-Path -LiteralPath $projPath)) {
            Remove-Item -LiteralPath $projPath -Force -ErrorAction SilentlyContinue
        }
    }

    $hash = (Get-FileHash -LiteralPath $modPath -Algorithm SHA256).Hash
    Write-Output "Exported: $modPath"
    Write-Output "SHA256:   $hash"
} catch {
    $_.Exception.ToString()
    $_.ScriptStackTrace
    exit 1
}
