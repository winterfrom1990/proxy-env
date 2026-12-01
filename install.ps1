# proxy-env skill 安装脚本（Windows PowerShell）
# 用法：在仓库根目录执行  .\install.ps1
# 效果：把 proxy-env/ 复制到 $DSH_HOME\skills\（默认 C:\Users\<你>\.dsh\skills\）

$ErrorActionPreference = "Stop"
$src = Join-Path $PSScriptRoot "proxy-env"

if (-not (Test-Path (Join-Path $src "SKILL.md"))) {
    Write-Error "找不到 $src\SKILL.md —— 请在仓库根目录运行本脚本"
}

$dshHome = $env:DSH_HOME
if (-not $dshHome) { $dshHome = Join-Path $env:USERPROFILE ".dsh" }
$dst = Join-Path $dshHome "skills\proxy-env"

if (Test-Path $dst) {
    Write-Host "已存在 $dst ，先备份为 $dst.bak" -ForegroundColor Yellow
    Copy-Item -Recurse -Force $dst "$dst.bak"
    Remove-Item -Recurse -Force $dst
}

Copy-Item -Recurse $src $dst
Write-Host "已安装到 $dst" -ForegroundColor Green
Write-Host "DSH 会自动发现新技能（热加载），下一次模型步骤即可在会话目录中看到 proxy-env。" -ForegroundColor Green
