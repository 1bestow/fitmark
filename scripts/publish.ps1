# 一键发布：建仓库（若不存在）→ 推送到 GitHub。
#
#   $env:GH_TOKEN = "github_pat_xxx"
#   powershell -ExecutionPolicy Bypass -File scripts/publish.ps1
#
# token 只用一次；推完即可撤销。fine-grained token 需要：
#   Account permissions → Administration: Read and write（建仓库）
#   Repository access → All repositories，Contents: Read and write（推送）
# 已经手动建好仓库时，脚本会自动跳过创建，直接 push。
param(
    [string]$Token = $env:GH_TOKEN,
    [string]$Name = "fitmark"
)

$ErrorActionPreference = "Stop"
if (-not $Token) { throw "缺少 token：先设置 `$env:GH_TOKEN，或传 -Token" }

# 仓库目录 = 本脚本的上两级
$repo = Split-Path -Parent $PSScriptRoot
Push-Location $repo
try {
    $env:GH_TOKEN = $Token
    $env:GH_NAME = $Name
    node (Join-Path $PSScriptRoot "create-repo.mjs")
    if ($LASTEXITCODE -ne 0) { throw "建仓库失败，见上面的提示" }

    if (-not (git remote | Select-String -Pattern "^origin$")) {
        git remote add origin "git@github.com:1bestow/$Name.git"
    }
    git push -u origin main
    if ($LASTEXITCODE -ne 0) { throw "推送失败：确认 SSH 密钥已加到 GitHub（ssh -T git@github.com）" }
    git remote -v
    Write-Host "发布完成。记得去 GitHub 撤销这个 token。" -ForegroundColor Green
}
finally {
    Pop-Location
}
