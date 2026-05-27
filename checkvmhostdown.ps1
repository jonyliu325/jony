# Ensure Unicode (UTF-8) output in Windows PowerShell so Chinese text prints correctly
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
[Console]::InputEncoding  = [System.Text.Encoding]::UTF8
$OutputEncoding = [System.Text.Encoding]::UTF8

Connect-VIServer ctcvsvc01.global.borgwarner.net

$targetHost = "10.230.129.144"
$start = Get-Date "2026-05-26 02:00:00"
$end   = Get-Date "2026-05-26 02:30:00"

$all = Get-VIEvent -Start $start -Finish $end -MaxSamples 300000

Write-Host "`n===== 1. Exception Events Overview =====" -ForegroundColor Cyan
$all | Where-Object {
	$_.FullFormattedMessage -match "HA|not responding|disconnected|failed|lost|restart|restarted|connection"
} |
Sort-Object CreatedTime |
Select-Object CreatedTime, FullFormattedMessage |
Format-Table -Wrap -AutoSize

Write-Host "`n===== 2. Events Related To Target Host =====" -ForegroundColor Cyan
$hostEvents = $all | Where-Object {
	($_.FullFormattedMessage -like "*$targetHost*") -or
	($_.Host -and $_.Host.Name -eq $targetHost)
} | Sort-Object CreatedTime

$hostEvents | Select-Object CreatedTime, FullFormattedMessage | Format-Table -Wrap -AutoSize

Write-Host "`n===== 3. Host Down / Disconnect Events =====" -ForegroundColor Cyan
$hostDown = $all | Where-Object {
	(
		($_.FullFormattedMessage -like "*$targetHost*") -or
		($_.Host -and $_.Host.Name -eq $targetHost)
	) -and
	(
		$_.FullFormattedMessage -match "not responding|connection lost|host failure|failed|disconnected|lost connectivity|not reachable|cannot reach"
	)
} | Sort-Object CreatedTime

$hostDown | Select-Object CreatedTime, FullFormattedMessage | Format-Table -Wrap -AutoSize

Write-Host "`n===== 4. HA VM Restart Events =====" -ForegroundColor Cyan
$haRestart = $all | Where-Object {
	$_.FullFormattedMessage -match "HA restarted virtual machine|vSphere HA restarted virtual machine|restarted on host"
} | Sort-Object CreatedTime

$haRestart | Select-Object `
	CreatedTime,
	@{N="VM";E={if ($_.Vm) {$_.Vm.Name} else {""}}},
	@{N="RestartedOnHost";E={if ($_.Host) {$_.Host.Name} else {""}}},
	FullFormattedMessage |
Format-Table -Wrap -AutoSize

Write-Host "`n===== 5. HA VM Restart Count =====" -ForegroundColor Yellow
$haRestart.Count

Write-Host "`n===== 6. Distribution By Target Host =====" -ForegroundColor Cyan
$haRestart |
Group-Object { if ($_.Host) { $_.Host.Name } else { "Unknown" } } |
Sort-Object Count -Descending |
Select-Object Name, Count |
Format-Table -AutoSize
