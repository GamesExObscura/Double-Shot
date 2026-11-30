#requires -Version 7.2
param([string]$RuntimeDirectory="$PSScriptRoot/build",[string]$EvidenceDirectory)
$ErrorActionPreference='Stop'
if(!$EvidenceDirectory){$EvidenceDirectory=Join-Path ([IO.Path]::GetTempPath()) ('DoubleShotTests-'+[guid]::NewGuid().ToString('N'))}
[void][IO.Directory]::CreateDirectory($EvidenceDirectory)
$exe=Join-Path $RuntimeDirectory 'Double Shot.exe'
foreach($case in 'self-test','ui-test','pairing-ui-test'){
    $info=[Diagnostics.ProcessStartInfo]::new($exe)
    $info.UseShellExecute=$false;$info.CreateNoWindow=$true;$info.WindowStyle='Hidden';$info.WorkingDirectory=$RuntimeDirectory
    $info.RedirectStandardOutput=$true;$info.RedirectStandardError=$true
    foreach($key in @($info.Environment.Keys)){if($key -like 'DOUBLE_SHOT_*' -or $key -like 'CEMUX_ALLY_*'){$info.Environment.Remove($key)|Out-Null}}
    $info.ArgumentList.Add("--$case")
    if($case -eq 'pairing-ui-test'){$info.ArgumentList.Add((Join-Path $EvidenceDirectory 'pairing-ui'))}
    $run=[Diagnostics.Process]::Start($info);$stdout=$run.StandardOutput.ReadToEndAsync();$stderr=$run.StandardError.ReadToEndAsync()
    if(!$run.WaitForExit(60000)){$run.Kill();throw "$case timed out"}
    $text=$stdout.Result+$stderr.Result;[IO.File]::WriteAllText((Join-Path $EvidenceDirectory "$case.txt"),$text)
    if($run.ExitCode){throw "$case failed; inspect the evidence directory"}
    Write-Output "PASS $case"
}
$audio=Join-Path $RuntimeDirectory 'audio-playout.exe'
if(Test-Path -LiteralPath $audio){
    & $audio *> (Join-Path $EvidenceDirectory 'audio-playout.txt')
    if($LASTEXITCODE){throw 'Audio playout regression failed'}
    Write-Output 'PASS audio-playout'
}
Write-Output 'PASS receiver diagnostics; physical handheld/camera/RF behavior is not established by these tests.'
