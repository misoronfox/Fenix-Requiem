param(
	[string]$GodotExe = "C:\Users\Arturo\Desktop\Godot_v4.7.2-stable_win64.exe",
	[int]$TimeoutMs = 10000
)

$tests = Get-ChildItem "tests\*.tscn" | Sort-Object Name
$failed = @()

foreach ($t in $tests) {
	$scn = "res://tests/" + $t.Name
	$p = Start-Process -FilePath $GodotExe -ArgumentList "--headless", "--quit-after", "300", "--path", ".", $scn -RedirectStandardOutput "$env:TEMP\g_out.txt" -RedirectStandardError "$env:TEMP\g_err.txt" -PassThru
	if (-not $p.WaitForExit($TimeoutMs)) {
		$p.Kill()
		$failed += "$($t.Name):TIMEOUT"
		Write-Output "$($t.Name) -> TIMEOUT"
		continue
	}
	$out = (Get-Content "$env:TEMP\g_out.txt" -Raw) -replace "`r?`n", " "
	$err = (Get-Content "$env:TEMP\g_err.txt" -Raw)
	if ($err -match "SCRIPT ERROR|Parse Error" -or -not ($out -match "_OK")) {
		$failed += "$($t.Name):FAIL"
		Write-Output "$($t.Name) -> FAIL"
	} else {
		Write-Output "$($t.Name) -> OK"
	}
}

Write-Output "TOTAL:$($tests.Count) FAILED:$($failed.Count)"
if ($failed.Count -gt 0) {
	exit 1
}
exit 0
