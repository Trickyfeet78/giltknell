param([string]$Godot='godot.exe',[switch]$Verify)
$ErrorActionPreference='Stop'
$Godot=(Get-Command $Godot -CommandType Application -ErrorAction Stop | Select-Object -First 1).Source
$build=Join-Path $PSScriptRoot 'build'
$project=Join-Path $PSScriptRoot 'vesperfall'
$folder=Join-Path $build 'Windows'
$name='Giltknell'
$app=Join-Path $folder 'Giltknell.exe'
New-Item -ItemType Directory -Path $folder -Force | Out-Null
foreach($file in @('PLAY.txt','CREDITS.txt','licenses/Godot-LICENSE.txt','licenses/Godot-COPYRIGHT.txt')){
    Copy-Item -LiteralPath (Join-Path $PSScriptRoot "docs/$file") -Destination $folder -Force
}
function Invoke-GiltknellBuildStep([string]$App,[string]$Folder,[string]$ArgsText,[string]$Report,[string]$Proof=''){
    $log=Join-Path $build ($Report+'.log')
    Set-Content -LiteralPath $log -Value ""
    $process=Start-Process -FilePath $App -WorkingDirectory $Folder -WindowStyle Hidden -ArgumentList ('--log-file "'+$log+'" '+$ArgsText) -PassThru -Wait
    if($process.ExitCode -ne 0 -or !(Test-Path -LiteralPath $log) -or (Select-String -LiteralPath $log -Pattern 'ERROR:|^FAIL |instances leaked') -or ($Proof -and !(Select-String -LiteralPath $log -Pattern $Proof))) {
        Get-Content -LiteralPath $log -Tail 15
        throw "Check failed. See $log"
    }
    Write-Output "$Report passed"
}
Invoke-GiltknellBuildStep $Godot $project '--headless --import' "$name-import"
if($Verify){Invoke-GiltknellBuildStep $Godot $project '--headless --fixed-fps 30 --audio-driver Dummy -- --verify' "$name-route" 'RESULT 0 failed'}
Invoke-GiltknellBuildStep $Godot $project ('--headless --export-release "Windows Desktop" "'+$app+'"') "$name-export"
Invoke-GiltknellBuildStep $app $folder '--resolution 1280x720 --audio-driver Dummy --fixed-fps 60 --quit-after 500 -- --smoke' "$name-test" 'SMOKE 0'
Invoke-GiltknellBuildStep $app $folder '--headless --fixed-fps 30 --audio-driver Dummy -- --arts' "$name-moves" 'MOVES RESULT 0'
$files=@(($name+'.exe'), ($name+'.pck'),'PLAY.txt','CREDITS.txt','Godot-LICENSE.txt','Godot-COPYRIGHT.txt')
$paths=$files|ForEach-Object {Join-Path $folder $_}
$zip=Join-Path $build ($name+'-Windows.zip')
Compress-Archive -LiteralPath $paths -DestinationPath $zip -CompressionLevel Fastest -Force
Get-Item -LiteralPath $zip | Select-Object Name,Length
