# Sends 10 chat requests to the deployment configured in chatbot\.env.
# Usage: .\test-10-requests.ps1
# Capacity 1 = 1 request per minute, so requests are spaced 61 seconds apart.
$envFile = Join-Path $PSScriptRoot "chatbot\.env"
$cfg = @{}
Get-Content $envFile | Where-Object { $_ -match "^\s*[^#].*=" } | ForEach-Object { $k, $v = $_ -split "=", 2; $cfg[$k.Trim()] = $v.Trim() }
$uri = "$($cfg.FOUNDRY_ENDPOINT.TrimEnd('/'))/openai/deployments/$($cfg.FOUNDRY_DEPLOYMENT)/chat/completions?api-version=$($cfg.FOUNDRY_API_VERSION)"

$ok = 0
for ($i = 1; $i -le 10; $i++) {
    $body = @{ messages = @(@{ role = "user"; content = "Request $i : give me one fun fact in under 20 words." }); max_completion_tokens = 500 } | ConvertTo-Json -Depth 5
    try {
        $sw = [Diagnostics.Stopwatch]::StartNew()
        $r = Invoke-RestMethod -Method Post -Uri $uri -Headers @{ "api-key" = $cfg.FOUNDRY_API_KEY } -ContentType "application/json" -Body $body
        "[{0,2}] {1,5} ms  tokens={2}  {3}" -f $i, $sw.ElapsedMilliseconds, $r.usage.total_tokens, $r.choices[0].message.content
        $ok++
    } catch {
        "[{0,2}] FAILED ({1}): {2}" -f $i, $_.Exception.Response.StatusCode.value__, $_.ErrorDetails.Message
    }
    if ($i -lt 10) { Start-Sleep -Seconds 61 }
}
"`n$ok / 10 succeeded"
