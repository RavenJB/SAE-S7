param([Parameter(Mandatory)] [string] $Lab,
      [Parameter(Mandatory)] [string] $MattSkills,
      [Parameter(Mandatory)] [string] $AdrSkill)
$ErrorActionPreference='Stop'
if(Test-Path -LiteralPath $Lab){throw 'Utiliser un dossier neuf hors du dépôt'}
$paths=Get-ChildItem -LiteralPath "${HOME}\.agents\skills","$HOME\.codex\skills" -Recurse -Filter 'SKILL.md' -Force
$off='skills.config=['+(($paths | ForEach-Object { '{path="'+$_.FullName.Replace('\','/')+'",enabled=false}' }) -join ',')+']'
$opts=@('exec','--ephemeral','--ignore-user-config','--sandbox','read-only','--disable','apps','--disable','memories','--disable','plugins','--enable','skip_host_skill_discovery','-c',$off,'-c','model_reasoning_effort="low"','--json')
node audit/run.mjs $Lab $MattSkills $AdrSkill @opts
if($LASTEXITCODE){exit $LASTEXITCODE}
node audit/blind.mjs $Lab
exit $LASTEXITCODE
