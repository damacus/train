param([switch]$InstallRuby4)

$ErrorActionPreference = "Stop"
$ProgressPreference = "SilentlyContinue"

if ($InstallRuby4) {
  echo "--- installing Ruby 4.0 with Devkit"
  $Release = "4.0.10-1"
  $DownloadDir = Join-Path $env:TEMP ("train-ruby-" + [guid]::NewGuid())
  New-Item -ItemType Directory -Path $DownloadDir | Out-Null
  $InstallerName = "rubyinstaller-devkit-${Release}-x64.exe"
  $Installer = Join-Path $DownloadDir $InstallerName
  $RubyDir = Join-Path $DownloadDir "ruby"
  $Url = "https://github.com/oneclick/rubyinstaller2/releases/download/RubyInstaller-$Release/$InstallerName"
  $Sha256 = "52573429f494a911b45d84b269c07a2bb749c2c27fc76554aad53a28edd1b8b2"
  Invoke-WebRequest -UseBasicParsing -Uri $Url -OutFile $Installer
  if ((Get-FileHash -Algorithm SHA256 -Path $Installer).Hash -ne $Sha256) {
    throw "RubyInstaller checksum mismatch"
  }

  $SetupArgs = "/verysilent /suppressmsgboxes /norestart /currentuser /tasks=noassocfiles,nomodpath,noridkinstall /dir=`"$RubyDir`""
  $Setup = Start-Process -FilePath $Installer -ArgumentList $SetupArgs -Wait -PassThru
  if ($Setup.ExitCode -ne 0) { exit $Setup.ExitCode }

  $RubyBin = Join-Path $RubyDir "bin"
  $env:PATH = "$RubyBin;$env:PATH"
  $RubyVersion = ruby -v
  if ($LASTEXITCODE -ne 0 -or $RubyVersion -notmatch '^ruby 4\.0\.') {
    throw "Expected Ruby 4.0, got: $RubyVersion"
  }
  ridk install 1
  if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
}

echo "--- system details"
$Properties = 'Caption', 'CSName', 'Version', 'BuildType', 'OSArchitecture'
Get-CimInstance Win32_OperatingSystem | Select-Object $Properties | Format-Table -AutoSize
ruby -v
bundle --version

echo "--- bundle install"
bundle config set --local path vendor/bundle
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
bundle config set --local without "tools integration"
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
bundle install --jobs=7 --retry=3
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

echo "+++ bundle exec rake"
bundle exec rake

exit $LASTEXITCODE
