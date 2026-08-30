@{
    Name = ""
    Mascot = "SD Detective"
    SillyMode = $true
    CardIdFile = ".bambu-sd-cleaner.id"
    RequireRemovableDrive = $true
    CleanupRules = @(
        @{
            Name = "Timelapse recordings"
            RelativePath = "timelapse"
            Extensions = @(".avi", ".mp4")
        }
        @{
            Name = "Camera recordings"
            RelativePath = "ipcam"
            Extensions = @(".avi", ".mp4")
        }
    )
}
