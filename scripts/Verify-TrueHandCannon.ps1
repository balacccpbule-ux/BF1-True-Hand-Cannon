#Requires -Version 5.1
param(
    [string]$ModPath = '',
    [string]$FrostyDir = '.\FrostyModManager',
    [string]$GamePath = ''
)
[Console]::OutputEncoding = [Text.UTF8Encoding]::new($false)
$ErrorActionPreference = 'Stop'

try {
    if ([string]::IsNullOrWhiteSpace($ModPath)) {
        $zhName = [string]::new([char[]]@(0x771F, 0x624B, 0x70AE))
        $ModPath = Join-Path (Join-Path (Split-Path $PSScriptRoot -Parent) 'release') ($zhName + '.fbmod')
    }
    $ModPath = (Resolve-Path -LiteralPath $ModPath).Path
    $sdk = (Resolve-Path -LiteralPath $FrostyDir).Path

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
    Add-Type -TypeDefinition 'public class TypeMatch{public static bool Is(object o,string name){return o!=null&&o.GetType().Name==name;}}'
    function Obj($a, $name) { $a.Objects | Where-Object { [TypeMatch]::Is($_, $name) } }
    function Check($cond, $label) {
        if (!$cond) { throw "FAIL: $label" }
        Write-Output "PASS $label"
    }

    $mod = [Frosty.Core.Mod.FrostyMod]::new($ModPath)
    Check ($mod.NewFormat) 'Frosty NewFormat .fbmod'
    Check ($mod.ModDetails.Title -like '*Obrez*') "ModDetails.Title ($($mod.ModDetails.Title))"
    Check ($mod.ModDetails.Version -eq '1.0.0' -and $mod.ModDetails.Author -eq 'Afires') 'ModDetails Version=1.0.0 Author=Afires'

    $buf = [IO.File]::ReadAllBytes($ModPath)
    $toc = [BitConverter]::ToInt32($buf, 12)
    $num = [BitConverter]::ToInt32($buf, 20)
    Check ($num -eq 1) "Exactly 1 packed EBX resource (got $num)"

    $off = [BitConverter]::ToInt32($buf, $toc) + $toc + 16 * $num
    $len = [BitConverter]::ToInt32($buf, $toc + 8)
    $cas = [FrostySdk.IO.CasReader]::new([IO.MemoryStream]::new($buf[$off..($off + $len - 1)]), $null)
    $raw = $cas.Read(); $cas.Dispose()
    $ebx = [FrostySdk.IO.EbxReader]::CreateReader([IO.MemoryStream]::new($raw), $null, $false)
    $asset = [FrostySdk.IO.EbxReader].GetMethod('ReadAsset').MakeGenericMethod([FrostySdk.IO.EbxAsset]).Invoke($ebx, @())
    $ebx.Dispose()

    $rootName = ([string]$asset.RootObject.Name).ToLowerInvariant()
    Check ($rootName -eq 'gameplay/weapons/common/bullets/762x54mmr_pistol') "Target asset is $rootName"

    $b = Obj $asset BulletEntityData
    Check ($b.StartDamage -eq 180 -and $b.EndDamage -eq 180 -and $b.DamageFalloffStartDistance -eq 100 -and $b.DamageFalloffEndDistance -eq 200) 'Flat 180 direct damage (100-200m falloff)'
    Check ($b.DamageCurve.Type.ToString() -eq 'Null') 'DamageCurve cleared (Null)'
    Check ($b.ImpactImpulse -eq 1500 -and [math]::Abs($b.Gravity + 9.81) -lt 0.001 -and [math]::Abs($b.Drag - 0.005) -lt 0.0001 -and $b.TimeToLive -eq 10 -and $b.VisualConvergeDistance -eq 100) 'Saint-Chamond 75mm ballistics & impulse'
    Check ($b.MaterialPair.Packed -eq 1007779840 -and $b.HitReactionWeaponType.ToString() -eq 'AntHitReactionWeaponType_Explosion' -and $b.TimeToArmExplosion -eq 0) '75mm tank armor/destruction MaterialPair & instant arm'
    Check ($b.TrailEffect.External.FileGuid -eq '4d6b3336-0f86-403f-881b-ff3a0fd7494c' -and $b.TrailEffect1p.Type.ToString() -eq 'Null') 'Tank tracer (fx_wpn_tracer_tank) active in 1P/3P'
    Check ($b.FlyBySound.Type.ToString() -eq 'Null' -and $b.FlyBySoundRadius -eq 5) 'FlyBySound cleared (Null) & radius 5'

    Check ($b.Explosion.Type.ToString() -eq 'Internal') 'Internal VeniceExplosionEntityData attached'
    $exp = $b.Explosion.Internal
    Check ($exp.BlastDamage -eq 112 -and $exp.BlastRadius -eq 5 -and [math]::Abs($exp.InnerBlastRadius - 1.75) -lt 0.001 -and $exp.BlastImpulse -eq 2000) 'Explosion damage 112, radius 1.75m/5m, impulse 2000'
    Check ($exp.ShockwaveRadius -eq 15 -and $exp.ShockwaveImpulse -eq 500 -and [math]::Abs($exp.ShockwaveTime - 0.35) -lt 0.001 -and $exp.CameraShockwaveRadius -eq 3) 'Shockwave 15m / 500 impulse / 0.35s / 3m camera'
    Check ($exp.MaterialPair.Packed -eq 2216787968 -and $exp.DetonationEffect.External.FileGuid -eq '161859f4-8ea1-4a5c-af5b-453beb730086') '75mm explosion MaterialPair & sfx_explosion_medium'
    Check ($exp.ShockwaveWindForce.Type.ToString() -eq 'Internal' -and $exp.ShockwaveWindForce.Internal.Strength -eq 200) 'Nested ShockwaveWindForce registered (Strength=200)'

    if (![string]::IsNullOrWhiteSpace($GamePath)) {
        $fs = [FrostySdk.FileSystem]::new($GamePath)
        foreach ($s in [FrostySdk.ProfilesLibrary]::Sources) { $fs.AddSource($s.Path, $s.SubDirs) }
        $fs.Initialize($null)
        $rm = [FrostySdk.Managers.ResourceManager]::new($fs); $rm.Initialize()
        $am = [FrostySdk.Managers.AssetManager]::new($fs, $rm); $am.Initialize($false, $null)
        $baseBullet = $am.GetEbx($am.GetEbxEntry('gameplay/weapons/common/bullets/762x54mmr_pistol'), $false)
        $baseObrez = $am.GetEbx($am.GetEbxEntry('xpack2/gameplay/weapons/obrez/obrez'), $false)
        $obFire = (Obj $baseObrez SoldierWeaponData).WeaponFiring.Internal.PrimaryFire.Internal
        Check ($asset.FileGuid -eq $baseBullet.FileGuid) "FileGuid matches vanilla 762x54mmr_pistol ($($asset.FileGuid))"
        Check ($obFire.Shot.ProjectileData.External.FileGuid -eq $asset.FileGuid) 'Vanilla Obrez Shot.ProjectileData references this bullet'
    }

    $hash = (Get-FileHash -LiteralPath $ModPath -Algorithm SHA256).Hash
    Write-Output "SHA256: $hash"
    Write-Output 'ALL CHECKS PASSED'
} catch {
    $_.Exception.ToString()
    $_.ScriptStackTrace
    exit 1
}
