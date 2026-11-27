# Prompt for source project path
$sourceProject = Read-Host "Enter the full path of the source project"

if (-not (Test-Path $sourceProject)) {
    Write-Error "Source project does not exist."
    exit 1
}

# Prompt for new project name
$newName = Read-Host "Enter the new project name"

$parentFolder = Split-Path $sourceProject -Parent
$newProjectPath = Join-Path $parentFolder $newName

if (Test-Path $newProjectPath) {
    Write-Error "Target folder already exists: $newProjectPath"
    exit 1
}

Write-Host "Copying project..."
Copy-Item -Path $sourceProject -Destination $newProjectPath -Recurse

# Remove .git folder
$gitFolder = Join-Path $newProjectPath ".git"
if (Test-Path $gitFolder) {
    Write-Host "Removing existing .git folder..."
    Remove-Item $gitFolder -Recurse -Force
}

# Update project.godot
$projectFile = "$newProjectPath\src\project.godot"

if (Test-Path $projectFile) {
    Write-Host "Updating project name in project.godot..."

    $content = Get-Content $projectFile -Raw

    $content = $content -replace 'config/name="[^"]*"', "config/name=""$newName"""

    Set-Content -Path $projectFile -Value $content -Encoding UTF8
}
else {
    Write-Warning "project.godot not found."
}

# Move into project directory
Set-Location $newProjectPath

# Initialize git
Write-Host "Initializing git repository..."
git init

git add .
git commit -m "Initial commit"

# Create GitHub repo
Write-Host "Creating GitHub repository..."
gh repo create $newName `
    --public `
    --source . `
    --remote origin `
    --push

Write-Host ""
Write-Host "Project cloned and published successfully."
Write-Host "Location: $newProjectPath"

# Paths to executables
$godotExe = "D:\apps\godot472\Godot_v4.7.2-stable_win64.exe"
$riderExe = "C:\Program Files\JetBrains\JetBrains Rider 2025.2.3\bin\rider.exe"

$godotProjectFile = Join-Path (Join-Path $newProjectPath "src") "project.godot"

# Open Godot project
if (Test-Path $godotExe) {
    Write-Host "Opening project in Godot..."
    Start-Process -FilePath $godotExe -ArgumentList "`"$godotProjectFile`""
}
else {
    Write-Warning "Godot executable not found at: $godotExe"
}

# Open Rider solution/project
if (Test-Path $riderExe) {
    Write-Host "Opening project in Rider..."
    Start-Process -FilePath $riderExe -ArgumentList "`"$newProjectPath`""
}
else {
    Write-Warning "Rider executable not found at: $riderExe"
}